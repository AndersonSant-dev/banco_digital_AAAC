"""Ponte entre a interface Python e o backend Assembly.

Este e o unico modulo que:
  - grava dados/entrada.txt
  - executa o MARS sem janela
  - le dados/saida.txt
  - interpreta a resposta do protocolo
  - converte dinheiro entre centavos (int) e texto (R$ 12,34)

As telas nao abrem arquivo nem chamam subprocess: pedem aqui.

Protocolo: docs/protocolo.md
"""

from __future__ import annotations

import os
import shutil
import subprocess
from dataclasses import dataclass
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[1]
SIMULADOR = RAIZ / "Mars4_5.jar"
PASTA_DADOS = RAIZ / "dados"
ARQUIVO_ENTRADA = PASTA_DADOS / "entrada.txt"
ARQUIVO_SAIDA = PASTA_DADOS / "saida.txt"

# Ordem de montagem: principal.asm primeiro (define main e faz os .include).
MODULOS = (
    "principal.asm",
    "arquivo.asm",
    "texto.asm",
    "resposta.asm",
    "conta.asm",
    "extrato.asm",
    "operacoes_conta.asm",
    "operacoes_financeiras.asm",
    "operacoes_emprestimo.asm",
)

SEPARADOR = "|"
TEMPO_LIMITE = 60  # segundos


class ErroDaPonte(Exception):
    """Falha ao falar com o backend.

    codigo 1..7: veio do protocolo, na forma ERRO|codigo|mensagem.
    codigo 0:    falha local (Java ausente, MARS nao montou, arquivo nao gerado).
    """

    def __init__(self, codigo: int, mensagem: str):
        super().__init__(mensagem)
        self.codigo = codigo
        self.mensagem = mensagem

    def __str__(self) -> str:
        return f"[{self.codigo}] {self.mensagem}"


@dataclass(frozen=True)
class Resultado:
    """Resposta OK ja separada em campos. campos[0] e sempre 'OK'."""

    campos: tuple[str, ...]
    bruto: str

    def campo(self, indice: int, padrao: str = "") -> str:
        try:
            return self.campos[indice]
        except IndexError:
            return padrao


@dataclass
class Conta:
    """Conta usada pelas telas. Dinheiro sempre em centavos."""

    numero: int
    nome: str = ""
    saldo: int = 0


# --------------------------------------------------------------------------
# dinheiro
# --------------------------------------------------------------------------


def formatar_dinheiro(centavos: int) -> str:
    """1234 -> 'R$ 12,34'. Negativo fica '-R$ 12,34'."""
    centavos = int(centavos)
    sinal = "-" if centavos < 0 else ""
    reais, resto = divmod(abs(centavos), 100)
    milhares = f"{reais:,}".replace(",", ".")
    return f"{sinal}R$ {milhares},{resto:02d}"


def converter_dinheiro(texto: str) -> int:
    """'R$ 1.234,56' -> 123456.

    Aceita virgula ou ponto como decimal e ponto como milhar.
    '1.234' (tres digitos depois do ponto) e lido como milhar.
    Levanta ValueError quando o texto nao representa um valor.
    """
    if texto is None:
        raise ValueError("valor vazio")

    limpo = str(texto).strip().replace("R$", "").replace("\u00a0", "").replace(" ", "")
    if not limpo:
        raise ValueError("valor vazio")
    if not any(caractere.isdigit() for caractere in limpo):
        raise ValueError("valor invalido")

    sinal = -1 if limpo.startswith("-") else 1
    limpo = limpo.lstrip("+-")
    if any(caractere not in "0123456789.," for caractere in limpo):
        raise ValueError("use apenas numeros, ponto e virgula")

    if "," in limpo and "." in limpo:
        # o ultimo separador e o decimal; o outro e milhar
        if limpo.rfind(",") > limpo.rfind("."):
            inteiro, decimal = limpo.rsplit(",", 1)
            inteiro = inteiro.replace(".", "")
        else:
            inteiro, decimal = limpo.rsplit(".", 1)
            inteiro = inteiro.replace(",", "")
        if "." in inteiro or "," in inteiro:
            raise ValueError("valor invalido")
    elif "," in limpo:
        inteiro, decimal = limpo.rsplit(",", 1)
        if "," in inteiro:
            raise ValueError("valor invalido")
        inteiro = inteiro.replace(".", "")
        if "." in inteiro:
            raise ValueError("valor invalido")
    elif "." in limpo:
        partes = limpo.split(".")
        milhar = len(partes) > 1 and all(len(parte) == 3 for parte in partes[1:])
        if milhar:
            inteiro, decimal = "".join(partes), ""
        else:
            inteiro, decimal = limpo.rsplit(".", 1)
            if "." in inteiro:
                raise ValueError("valor invalido")
    else:
        inteiro, decimal = limpo, ""

    inteiro = inteiro or "0"
    if not inteiro.isdigit():
        raise ValueError("valor invalido")
    if decimal and not decimal.isdigit():
        raise ValueError("valor invalido")
    if len(decimal) > 2:
        raise ValueError("use no maximo duas casas decimais")

    decimal = (decimal + "00")[:2]
    total = int(inteiro) * 100 + int(decimal)
    return sinal * total


def para_inteiro(texto: object, padrao: int = 0) -> int:
    """Converte texto do protocolo em int sem explodir."""
    try:
        return int(str(texto).strip())
    except (TypeError, ValueError):
        return padrao


# --------------------------------------------------------------------------
# protocolo
# --------------------------------------------------------------------------


def montar_comando(*campos: object) -> str:
    """Junta campos com '|', recusando o que quebraria a linha."""
    partes = [str(campo).strip() for campo in campos]
    for parte in partes:
        if SEPARADOR in parte:
            raise ErroDaPonte(0, f"o caractere {SEPARADOR} e reservado e nao pode ser digitado")
        if "\n" in parte or "\r" in parte:
            raise ErroDaPonte(0, "quebra de linha nao pode ser digitada")
    return SEPARADOR.join(partes)


def interpretar_resposta(texto: str) -> Resultado:
    """OK|... -> Resultado. ERRO|codigo|mensagem -> ErroDaPonte."""
    bruto = (texto or "").strip()
    if not bruto:
        raise ErroDaPonte(0, "o backend respondeu vazio")

    campos = tuple(bruto.split(SEPARADOR))
    tipo = campos[0]

    if tipo == "ERRO":
        codigo = para_inteiro(campos[1] if len(campos) > 1 else "0", 0)
        mensagem = SEPARADOR.join(campos[2:]) or "erro sem mensagem"
        raise ErroDaPonte(codigo, mensagem)

    if tipo != "OK":
        raise ErroDaPonte(0, f"resposta fora do protocolo: {bruto}")

    return Resultado(campos=campos, bruto=bruto)


def verificar_ambiente() -> tuple[bool, str]:
    """Diz se Java e MARS estao disponiveis, para a tela avisar cedo."""
    if shutil.which("java") is None:
        return False, "Java nao encontrado no PATH"
    if not SIMULADOR.is_file():
        return False, "Mars4_5.jar nao encontrado na raiz do projeto"
    return True, "Java e MARS prontos"


# --------------------------------------------------------------------------
# execucao
# --------------------------------------------------------------------------


def chamar_banco(comando: str) -> str:
    """Grava o comando, roda o MARS e devolve o texto cru de saida.txt."""
    comando = str(comando or "").strip()
    if not comando:
        raise ErroDaPonte(6, "comando vazio")

    java = shutil.which("java")
    if java is None:
        raise ErroDaPonte(0, "Java nao encontrado no PATH. Instale o Java 8 ou superior.")
    if not SIMULADOR.is_file():
        raise ErroDaPonte(0, f"simulador nao encontrado: {SIMULADOR}")

    PASTA_DADOS.mkdir(parents=True, exist_ok=True)
    with open(ARQUIVO_ENTRADA, "w", encoding="utf-8", newline="\n") as arquivo:
        arquivo.write(comando + "\n")

    try:
        ARQUIVO_SAIDA.unlink()
    except FileNotFoundError:
        pass

    argumentos = [java, "-jar", str(SIMULADOR), "nc"]
    argumentos += [str(RAIZ / "backend" / modulo) for modulo in MODULOS]

    opcoes = {}
    if os.name == "nt":
        opcoes["creationflags"] = getattr(subprocess, "CREATE_NO_WINDOW", 0)

    try:
        processo = subprocess.run(
            argumentos,
            cwd=str(RAIZ),
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=TEMPO_LIMITE,
            **opcoes,
        )
    except subprocess.TimeoutExpired:
        raise ErroDaPonte(0, f"o MARS demorou mais de {TEMPO_LIMITE}s e foi interrompido")
    except OSError as erro:
        raise ErroDaPonte(0, f"nao foi possivel executar o Java: {erro}")

    if not ARQUIVO_SAIDA.is_file():
        saida_mars = (processo.stdout or "").strip() or (processo.stderr or "").strip()
        detalhe = saida_mars[:400] or "sem mensagem"
        raise ErroDaPonte(0, f"o backend nao gerou saida.txt. MARS: {detalhe}")

    return ARQUIVO_SAIDA.read_text(encoding="utf-8", errors="replace")


def executar_operacao(comando: str) -> Resultado:
    """Caminho usado pelas telas: executa e ja interpreta a resposta."""
    return interpretar_resposta(chamar_banco(comando))
