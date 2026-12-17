"""Ponte entre o Python (GUI) e o Assembly MIPS (regras de negocio).

Fluxo de cada operacao:
    1. escreve   dados/comando.txt   ->  OP;campo1;campo2;...
    2. executa   java -jar Mars.jar backend/banco.asm   (pasta de trabalho = dados/)
    3. le        dados/resposta.txt  ->  OK;...  ou  ERRO;E_CODIGO
"""
import hashlib
import os
import re
import shutil
import subprocess
import tempfile
import threading
import time
from contextlib import contextmanager
from dataclasses import dataclass, field
from pathlib import Path

BASE = Path(__file__).resolve().parent
PROJETO = BASE.parent
DADOS = PROJETO / "dados"       # contas.txt, extrato.txt, comando.txt, resposta.txt
ASM = PROJETO / "backend" / "banco.asm"

# Arquivo de bloqueio compartilhado por todas as janelas do mesmo projeto.
# Fica no diretorio temporario para nao poluir a pasta dados/ nem o OneDrive.
_LOCK_FILE = Path(tempfile.gettempdir()) / (
    "banco_aaac_" + hashlib.md5(str(BASE).encode("utf-8")).hexdigest()[:12] + ".lock")

# Serializa tambem threads da mesma janela (o lock do SO cuida de processos).
_PROCESS_LOCK = threading.Lock()

# Percentuais de juros (sincronizados com banco.asm, usados apenas para exibicao)
JUROS_EMPRESTIMO_PCT = 10
JUROS_RENEG_PCT = 15

# Maior inteiro com sinal representavel em 32 bits (limite do backend MIPS)
MAX_CENTS = 2_147_483_647


class BridgeError(Exception):
    """Falha de infraestrutura (Java/MARS ausente, timeout, resposta vazia...)."""


@dataclass
class Result:
    ok: bool
    fields: list = field(default_factory=list)   # campos da 1a linha apos OK
    code: str = ""                               # codigo de erro (E_...)
    body: list = field(default_factory=list)     # demais linhas (extrato, admin)
    sig: tuple = ()                              # assinatura dos dados lida dentro do lock


@dataclass
class Account:
    nome: str
    saldo: int
    limite: int
    fatura: int
    emprestimo: int
    chave: str

    @classmethod
    def from_fields(cls, nome, f):
        chave = f[4] if len(f) > 4 and f[4] != "-" else ""
        return cls(nome, int(f[0]), int(f[1]), int(f[2]), int(f[3]), chave)

    @property
    def disponivel(self):
        return self.limite - self.fatura


# ---------------------------------------------------------------- dinheiro
def fmt_money(cents: int) -> str:
    reais, cts = divmod(int(cents), 100)
    return f"R$ {reais:,}".replace(",", ".") + f",{cts:02d}"


def parse_money_detalhado(text: str):
    """Valida e converte um valor digitado.

    Aceita '12,50', '12.5', '12', '1.000,00' e '1000.00'.
    Devolve (centavos, None) ou (None, mensagem_de_erro).
    """
    formato = "Valor inválido. Use o formato 12,50."
    raw = (text or "").strip()
    raw = re.sub(r"^[Rr]\$\s*", "", raw).strip()
    if not raw:
        return None, formato

    if "," in raw and "." in raw:
        # Agrupamento pt-BR: 1.000.000,00
        if not re.fullmatch(r"\d{1,3}(\.\d{3})+(,\d{1,2})?", raw):
            return None, formato
        raw = raw.replace(".", "").replace(",", ".")
    elif "," in raw:
        if not re.fullmatch(r"\d+,\d{1,2}", raw):
            return None, formato
        raw = raw.replace(",", ".")
    elif "." in raw:
        # '1.000' e '1.000.000' sao milhares; '12.5' e '12.50' sao decimais.
        if re.fullmatch(r"\d{1,3}(\.\d{3})+", raw):
            raw = raw.replace(".", "")
        elif not re.fullmatch(r"\d+\.\d{1,2}", raw):
            return None, formato

    if not re.fullmatch(r"\d+(\.\d{1,2})?", raw):
        return None, formato

    reais, _, cts = raw.partition(".")
    reais = reais.lstrip("0") or "0"
    cts = (cts or "").ljust(2, "0")

    # Evita inteiro gigante antes de chamar int().
    if len(reais) > 10:
        return None, f"Valor acima do máximo permitido ({fmt_money(MAX_CENTS)})."

    value = int(reais) * 100 + int(cts)
    if value <= 0:
        return None, "Informe um valor maior que zero."
    if value > MAX_CENTS:
        return None, f"Valor acima do máximo permitido ({fmt_money(MAX_CENTS)})."
    return value, None


def parse_money(text: str):
    """'12,50' / '12.5' / '12' -> centavos (int) ou None se invalido/<=0."""
    return parse_money_detalhado(text)[0]


# ------------------------------------------------------------------ MARS
def _find_mars():
    env = os.environ.get("MARS_JAR")
    if env:
        p = Path(env).expanduser()
        if not p.is_absolute():
            p = PROJETO / p
        if p.is_file():
            return p
    for p in sorted(PROJETO.glob("Mars*.jar")) + sorted(PROJETO.glob("mars*.jar")):
        return p
    raise BridgeError("Mars.jar não encontrado. Coloque o Mars4_5.jar na pasta do "
                      "projeto (ou defina a variável MARS_JAR).")


@contextmanager
def _file_lock(timeout=30.0):
    """Serializa o uso de comando.txt/resposta.txt entre varias janelas.

    O bloqueio e feito pelo sistema operacional: se um processo morrer, o
    proprio SO libera o lock (nao fica lock "preso").
    """
    with _PROCESS_LOCK:
        try:
            f = open(_LOCK_FILE, "a+b")
        except OSError as e:
            raise BridgeError(f"Não foi possível abrir o bloqueio de acesso: {e}")

        try:
            # Windows exige pelo menos 1 byte para travar uma regiao do arquivo.
            f.seek(0, os.SEEK_END)
            if f.tell() == 0:
                f.write(b"0")
                f.flush()
            f.seek(0)

            limite = time.monotonic() + timeout
            while True:
                try:
                    if os.name == "nt":
                        import msvcrt
                        msvcrt.locking(f.fileno(), msvcrt.LK_NBLCK, 1)
                    else:
                        import fcntl
                        fcntl.flock(f.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
                    break
                except OSError:
                    if time.monotonic() >= limite:
                        raise BridgeError(
                            "O banco está ocupado em outra janela. Tente novamente.")
                    time.sleep(0.03)

            try:
                yield
            finally:
                try:
                    f.seek(0)
                    if os.name == "nt":
                        import msvcrt
                        msvcrt.locking(f.fileno(), msvcrt.LK_UNLCK, 1)
                    else:
                        import fcntl
                        fcntl.flock(f.fileno(), fcntl.LOCK_UN)
                except OSError:
                    pass
        finally:
            f.close()


def data_signature():
    """Impressao digital barata de contas.txt/extrato.txt.

    Serve para uma janela perceber que outra janela alterou os dados.
    """
    sig = []
    for nome in ("contas.txt", "extrato.txt"):
        try:
            st = (DADOS / nome).stat()
            sig.append((st.st_mtime_ns, st.st_size))
        except OSError:
            sig.append((0, 0))
    return tuple(sig)


def run(op: str, *fields) -> Result:
    java = shutil.which("java")
    if not java:
        raise BridgeError("Java não encontrado no PATH (necessário para o MARS).")
    jar = _find_mars()
    DADOS.mkdir(exist_ok=True)

    clean = [str(f).replace(";", ",").replace("\r", " ").replace("\n", " ") for f in fields]
    with _file_lock():
        (DADOS / "comando.txt").write_text(";".join([op, *clean]) + "\n", encoding="utf-8")
        resp = DADOS / "resposta.txt"
        resp.unlink(missing_ok=True)

        flags = subprocess.CREATE_NO_WINDOW if os.name == "nt" else 0
        try:
            proc = subprocess.run([java, "-jar", str(jar), "nc", "me", "sm", str(ASM)],
                                  cwd=DADOS, capture_output=True, text=True,
                                  timeout=30, creationflags=flags)
        except subprocess.TimeoutExpired:
            raise BridgeError("O MARS demorou demais para responder.")
        except OSError as e:
            raise BridgeError(f"Falha ao executar o MARS: {e}")
        if not resp.exists():
            detalhe = (proc.stderr or proc.stdout or "").strip().splitlines()
            raise BridgeError("O MARS não gerou resposta. " + (detalhe[0] if detalhe else ""))

        lines = resp.read_text(encoding="utf-8").splitlines()
        if not lines:
            raise BridgeError("Resposta vazia do MARS.")
        # Assinatura lida ainda dentro do lock: corresponde exatamente ao
        # estado que o backend acabou de ler/gravar. Mudancas posteriores de
        # outra janela serao detectadas pelo atualizador automatico.
        sig = data_signature()
        head = lines[0].split(";")
        body = [l for l in lines[1:] if l.strip()]
        if head[0] == "OK":
            return Result(True, head[1:], "", body, sig)
        return Result(False, [], head[1] if len(head) > 1 else "E_DESCONHECIDO", body, sig)
