"""Todas as telas. Cada tela e um tk.Frame que o App destroi ao trocar de tela.

Regras: nenhum pop-up (erros/avisos viram Label na propria tela) e nenhuma regra
de negocio aqui: o Python so valida o formato e delega o calculo ao banco.asm.
"""
import hashlib
import re
import tkinter as tk
from tkinter import ttk

import ponte
import tema as T
from ponte import fmt_money, parse_money_detalhado

ERROS = {
    "E_CAMPOS": "Preencha todos os campos corretamente.",
    "E_RESERVADO": "Este nome é reservado. Escolha outro.",
    "E_EXISTE": "Já existe uma conta com esse nome.",
    "E_LOGIN": "Nome ou senha incorretos.",
    "E_NAOACC": "Conta não encontrada.",
    "E_VALOR": "Informe um valor maior que zero.",
    "E_SALDO": "Saldo insuficiente.",
    "E_LIMITE": "Limite disponível do cartão insuficiente.",
    "E_SEMFATURA": "Você não tem fatura em aberto.",
    "E_EXCEDE": "O valor é maior do que o devido.",
    "E_TEMDIVIDA": "Você já possui um empréstimo em aberto.",
    "E_SEMDIVIDA": "Você não possui empréstimo em aberto.",
    "E_LIMEMP": "Valor acima do máximo por empréstimo (R$ 5.000,00).",
    "E_ACESSO": "Acesso negado.",
    "E_CHAVE": "Chave Pix não encontrada. Confira a chave digitada.",
    "E_MAXSALDO": "Operação ultrapassa o saldo máximo permitido (R$ 21.474.836,47).",
    "E_OPINV": "Operação inválida.",
}


# ====================================================================== base
class Screen(tk.Frame):
    """Base: cabecalho, titulo, area de mensagem inline e chamada ao MARS."""

    def __init__(self, app, **kw):
        super().__init__(app.container, bg=T.BG)
        self.app = app
        self.msg_label = None
        self.build(**kw)

    def build(self, **kw):
        raise NotImplementedError

    # -- pecas visuais
    def mk_title(self, text):
        T.label(self, text, "title").pack(pady=(28, 10))

    def mk_header(self):
        """Barra com "Sair da conta" + cabecalho centralizado (nome e saldo)."""
        barra = tk.Frame(self, bg=T.BG)
        barra.pack(fill="x", padx=12, pady=(10, 0))
        T.button(barra, "Sair da conta", self.app.logout, kind="secondary",
                 padx=8, pady=4).pack(side="right")
        box = tk.Frame(self, bg=T.BG)
        box.pack(pady=(6, 8))
        T.label(box, "", "h1", textvariable=self.app.nome_var).pack()
        T.label(box, "Saldo disponível", "sub").pack()
        T.label(box, "", "saldo", textvariable=self.app.saldo_var).pack()

    def mk_msg(self):
        self.msg_label = T.label(self, "", "msg", wraplength=420, justify="center")
        self.msg_label.pack(pady=8)

    def field(self, parent, rotulo, show=None, choices=None):
        T.label(parent, rotulo, "sub").pack(anchor="w", pady=(8, 0))
        w = T.combo(parent, choices) if choices else T.entry(parent, show=show)
        w.pack(fill="x", ipady=4)
        return w

    # -- mensagens inline (nunca pop-up)
    def show_msg(self, text, ok=False):
        if self.msg_label is None:
            return
        cor = {True: T.OK, False: T.ERR, None: T.MUTED}[ok]
        self.msg_label.config(text=text, fg=cor)
        self.msg_label.update_idletasks()

    def api(self, op, *fields):
        """Chama o banco.asm. Em erro mostra a mensagem na tela e devolve None."""
        self.show_msg("Processando...", None)
        try:
            res = ponte.run(op, *fields)
        except ponte.BridgeError as e:
            self.show_msg(str(e), False)
            return None
        if not res.ok:
            self.show_msg(ERROS.get(res.code, f"Erro: {res.code}"), False)
            return None
        return res


class FormScreen(Screen):
    """Tela de formulario generica com cabecalho, info, campos, botao e Voltar."""
    heading = ""
    fields = ()              # (chave, rotulo, {opcoes: show/choices})
    submit_text = "Confirmar"  # None = sem botao de envio

    def build(self, **kw):
        self.mk_header()
        self.mk_title(self.heading)
        self.info_label = T.label(self, "", "sub", justify="center", wraplength=420)
        self.info_label.pack(pady=4)
        self.refresh_info()
        form = tk.Frame(self, bg=T.BG)
        form.pack(fill="x", padx=50)
        self.entries = {k: self.field(form, r, **o) for k, r, o in self.fields}
        self.mk_msg()
        if self.submit_text:
            T.button(self, self.submit_text, self.on_submit).pack(fill="x", padx=50, pady=3)
        self.extra_buttons()
        T.button(self, "Voltar", self.voltar, kind="secondary").pack(
            fill="x", padx=50, pady=3)
        for e in self.entries.values():
            e.bind("<Return>", lambda ev: self.on_submit())

    back = None   # tela da area para onde o "Voltar" leva (None = menu principal)

    def voltar(self):
        self.app.show(self.back) if self.back else self.app.show_dashboard()

    # ganchos para as subclasses
    def info_text(self):
        return ""

    def extra_buttons(self):
        pass

    def submit(self, v):
        pass

    # utilitarios
    def refresh_info(self):
        self.info_label.config(text=self.info_text())

    def vals(self):
        return {k: e.get().strip() for k, e in self.entries.items()}

    def on_submit(self):
        self.submit(self.vals())

    def valor(self, texto):
        cents, erro = parse_money_detalhado(texto)
        if cents is None:
            self.show_msg(erro, False)
        return cents

    def done(self, res, msg, update=True):
        if update:
            self.app.update_account(res)
        self.refresh_info()
        for e in self.entries.values():
            if isinstance(e, ttk.Combobox):
                e.set("")
            else:
                e.delete(0, "end")
        self.show_msg(msg, True)


# ================================================================== acesso
class LoginScreen(Screen):
    def build(self, **kw):
        self.mk_title("Banco Digital AAAC")
        T.label(self, "Entre na sua conta", "sub").pack()
        form = tk.Frame(self, bg=T.BG)
        form.pack(fill="x", padx=60, pady=14)
        self.e_nome = self.field(form, "Nome")
        self.e_senha = self.field(form, "Senha", show="*")
        self.mk_msg()
        T.button(self, "Entrar", self.entrar).pack(fill="x", padx=60, pady=3)
        T.button(self, "Criar conta", lambda: self.app.show(CadastroScreen),
                 kind="secondary").pack(fill="x", padx=60, pady=3)
        self.e_nome.bind("<Return>", lambda e: self.entrar())
        self.e_senha.bind("<Return>", lambda e: self.entrar())
        self.e_nome.focus_set()

    def entrar(self):
        nome, senha = self.e_nome.get().strip(), self.e_senha.get()
        if not nome or not senha:
            self.show_msg("Informe nome e senha.", False)
            return
        res = self.api("LOGIN", nome, senha)
        if not res:
            return
        if res.fields and res.fields[0] == "ADMIN":
            self.app.show(AdminScreen)
            return
        info = self.api("INFO", nome)
        if info:
            self.app.login(nome, info)


class CadastroScreen(Screen):
    def build(self, **kw):
        self.mk_title("Criar conta")
        form = tk.Frame(self, bg=T.BG)
        form.pack(fill="x", padx=60, pady=10)
        self.e_nome = self.field(form, "Nome")
        self.e_cpf = self.field(form, "CPF (11 dígitos)")
        self.e_senha = self.field(form, "Senha (mín. 4 caracteres)", show="*")
        self.mk_msg()
        T.button(self, "Cadastrar", self.cadastrar).pack(fill="x", padx=60, pady=3)
        T.button(self, "Voltar ao login", lambda: self.app.show(LoginScreen),
                 kind="secondary").pack(fill="x", padx=60, pady=3)
        self.e_senha.bind("<Return>", lambda e: self.cadastrar())

    def cadastrar(self):
        nome = self.e_nome.get().strip()
        cpf = re.sub(r"\D", "", self.e_cpf.get())
        senha = self.e_senha.get()
        if not nome or len(nome) > 30 or ";" in nome:
            return self.show_msg("Nome inválido (até 30 caracteres, sem ponto e vírgula).", False)
        if len(cpf) != 11:
            return self.show_msg("CPF inválido: informe 11 dígitos.", False)
        if not (4 <= len(senha) <= 20):
            return self.show_msg("A senha deve ter de 4 a 20 caracteres.", False)
        if self.api("CAD", nome, cpf, senha):
            self.app.show(LoginScreen, flash=("Conta criada com sucesso! Faça login.", True))


# ============================================================== dashboard
def _areas():
    """Menu principal: cada botao abre a tela de uma area."""
    return [
        ("Pix", PixAreaScreen),
        ("Cartão de crédito", CartaoAreaScreen),
        ("Empréstimos", EmprestimoAreaScreen),
        ("Depósito (simulação)", DepositoScreen),
        ("Extrato", ExtratoScreen),
    ]


class DashboardScreen(Screen):
    def build(self, **kw):
        self.mk_header()
        T.label(self, "O que você quer fazer?", "sub").pack(pady=(4, 8))
        for texto, destino in _areas():
            T.button(self, texto, lambda d=destino: self.app.show(d)).pack(
                fill="x", padx=60, pady=4)
        self.mk_msg()


class AreaScreen(Screen):
    """Tela de uma area: lista as funcionalidades dela."""
    heading = ""
    itens = ()          # (texto, tela) -- preenchido apos definir as telas

    def build(self, **kw):
        self.mk_header()
        self.mk_title(self.heading)
        for texto, destino in self.itens:
            T.button(self, texto, lambda d=destino: self.app.show(d)).pack(
                fill="x", padx=60, pady=5)
        self.mk_msg()
        T.button(self, "Voltar", self.app.show_dashboard, kind="secondary").pack(
            fill="x", padx=60, pady=(14, 3))


class PixAreaScreen(AreaScreen):
    heading = "Pix"


class CartaoAreaScreen(AreaScreen):
    heading = "Cartão de crédito"


class EmprestimoAreaScreen(AreaScreen):
    heading = "Empréstimos"


# ===================================================================== Pix
class PixChaveScreen(FormScreen):
    heading = "Cadastrar chave Pix"
    fields = (("chave", "Chave (CPF, e-mail, celular ou aleatória)", {}),)

    def info_text(self):
        c = self.app.account.chave
        return f"Chave atual: {c}" if c else "Você ainda não tem chave Pix cadastrada."

    def submit(self, v):
        chave = v["chave"]
        if not chave:
            return self.show_msg("Informe a chave Pix.", False)
        if len(chave) > 100 or ";" in chave:
            return self.show_msg(
                "Chave inválida (máx. 100 caracteres, sem ponto e vírgula).", False)
        res = self.api("CHAVE", self.app.account.nome, chave)
        if res:
            self.done(res, "Chave Pix cadastrada com sucesso!")


class PixQRScreen(FormScreen):
    heading = "Pagar com QR Code"
    fields = (("qr", "Código do QR Code (simulado)", {}),
              ("valor", "Valor (R$)", {}))

    def info_text(self):
        return "Simulação: cole o código lido do QR e informe o valor."

    def submit(self, v):
        if not v["qr"]:
            return self.show_msg("Informe o código do QR Code.", False)
        cents = self.valor(v["valor"])
        if cents:
            res = self.api("QR", self.app.account.nome, cents,
                           f"Pagamento QR Code ({v['qr'][:30]})")
            if res:
                self.done(res, "Pagamento realizado!")


QR_MODULO = 6          # pixels por modulo
QR_QUIET_ZONE = 4      # modulos de margem branca
QR_LADO = (21 + 2 * QR_QUIET_ZONE) * QR_MODULO


def _qr_simulado(dados, tamanho=21):
    """Matriz booleana decorativa (True = modulo escuro). Nao e um QR Code real."""
    grade = [[False] * tamanho for _ in range(tamanho)]
    reservado = [[False] * tamanho for _ in range(tamanho)]

    # Localizadores 7x7 com separador branco de 1 modulo ao redor.
    for top, left in ((0, 0), (0, tamanho - 7), (tamanho - 7, 0)):
        for r in range(top - 1, top + 8):
            for c in range(left - 1, left + 8):
                if not (0 <= r < tamanho and 0 <= c < tamanho):
                    continue
                reservado[r][c] = True
                dr, dc = r - top, c - left
                if 0 <= dr < 7 and 0 <= dc < 7:
                    borda = dr in (0, 6) or dc in (0, 6)
                    centro = 2 <= dr <= 4 and 2 <= dc <= 4
                    grade[r][c] = borda or centro

    # Padroes de temporizacao entre os localizadores.
    for i in range(8, tamanho - 8):
        reservado[6][i] = reservado[i][6] = True
        grade[6][i] = grade[i][6] = i % 2 == 0

    # Modulos restantes: bits deterministicos derivados dos dados.
    blocos = (tamanho * tamanho + 255) // 256
    fluxo = b"".join(hashlib.sha256(f"{dados}#{n}".encode("utf-8")).digest()
                     for n in range(blocos))
    bit = 0
    for r in range(tamanho):
        for c in range(tamanho):
            if reservado[r][c]:
                continue
            grade[r][c] = bool((fluxo[bit >> 3] >> (bit & 7)) & 1)
            bit += 1
    return grade


def _desenhar_qr_simulado(canvas, dados):
    canvas.delete("all")
    base = QR_QUIET_ZONE * QR_MODULO
    for r, linha in enumerate(_qr_simulado(dados)):
        for c, escuro in enumerate(linha):
            if escuro:
                x, y = base + c * QR_MODULO, base + r * QR_MODULO
                canvas.create_rectangle(x, y, x + QR_MODULO, y + QR_MODULO,
                                        fill=T.TEXT, width=0)


class PixGerarQRScreen(FormScreen):
    heading = "Gerar QR Code"
    fields = (("valor", "Valor (R$)", {}),)
    submit_text = "Gerar QR Code (simulação)"

    def info_text(self):
        a = self.app.account
        return f"Titular: {a.nome}\nChave Pix: {a.chave or 'sem chave cadastrada'}"

    def extra_buttons(self):
        quadro = tk.Frame(self, bg=T.BG)
        quadro.pack(pady=(6, 2))
        self.qr_canvas = tk.Canvas(quadro, width=QR_LADO, height=QR_LADO, bg=T.CARD,
                                   highlightthickness=1, highlightbackground=T.SECONDARY)
        self.qr_canvas.pack()
        self.qr_canvas.create_text(QR_LADO // 2, QR_LADO // 2,
                                   text="Informe o valor\npara gerar o QR Code",
                                   font=T.FONTS["sub"], fill=T.MUTED, justify="center")
        T.label(quadro, "Simulação: QR Code não funcional, não realiza pagamento.",
                "sub", wraplength=420, justify="center").pack(pady=(2, 0))

    def submit(self, v):
        cents = self.valor(v["valor"])
        if not cents:
            return
        a = self.app.account
        _desenhar_qr_simulado(self.qr_canvas, f"{a.nome}|{cents}|{a.chave}")
        self.show_msg(f"QR Code simulado gerado para {fmt_money(cents)}.", True)


class PixEnviarScreen(FormScreen):
    heading = "Enviar Pix por chave"
    fields = (("valor", "Valor (R$)", {}),
              ("chave", "Chave Pix do destinatário", {}))

    def info_text(self):
        return "O destinatário precisa ter uma chave Pix cadastrada."

    def submit(self, v):
        cents = self.valor(v["valor"])
        if not cents:
            return
        chave = v["chave"]
        if not chave:
            return self.show_msg("Informe a chave Pix do destinatário.", False)
        if len(chave) > 100 or ";" in chave:
            return self.show_msg(
                "Chave inválida (máx. 100 caracteres, sem ponto e vírgula).", False)
        desc = f"Pix de {self.app.account.nome} para chave {chave}"
        res = self.api("PIX", self.app.account.nome, cents, chave, desc)
        if res:
            self.done(res, f"Pix de {fmt_money(cents)} enviado para {chave}!")


# ================================================================= Cartão
class LimiteScreen(FormScreen):
    heading = "Cartão de crédito"
    fields = (("loja", "Estabelecimento (simular compra)", {}),
              ("valor", "Valor da compra (R$)", {}))
    submit_text = "Simular compra no crédito"

    def info_text(self):
        a = self.app.account
        return (f"Limite total: {fmt_money(a.limite)}\n"
                f"Fatura atual: {fmt_money(a.fatura)}\n"
                f"Disponível: {fmt_money(a.disponivel)}")

    def submit(self, v):
        if not v["loja"]:
            return self.show_msg("Informe o estabelecimento.", False)
        cents = self.valor(v["valor"])
        if cents:
            res = self.api("COMPRA", self.app.account.nome, cents,
                           f"Compra no crédito - {v['loja'][:30]}")
            if res:
                self.done(res, "Compra aprovada!")


class FaturaScreen(FormScreen):
    heading = "Pagar fatura"
    fields = (("valor", "Valor a pagar (R$)", {}),)

    def info_text(self):
        a = self.app.account
        return f"Fatura atual: {fmt_money(a.fatura)}\nSaldo em conta: {fmt_money(a.saldo)}"

    def extra_buttons(self):
        T.button(self, "Pagar fatura inteira", self.pagar_total, kind="secondary").pack(
            fill="x", padx=50, pady=3)

    def pagar(self, cents):
        res = self.api("FATURA", self.app.account.nome, cents, "Pagamento de fatura")
        if res:
            self.done(res, "Fatura paga com sucesso!")

    def submit(self, v):
        cents = self.valor(v["valor"])
        if cents:
            self.pagar(cents)

    def pagar_total(self):
        if self.app.account.fatura <= 0:
            return self.show_msg(ERROS["E_SEMFATURA"], False)
        self.pagar(self.app.account.fatura)


# =============================================================== Empréstimo
class EmpPegarScreen(FormScreen):
    heading = "Pegar empréstimo"
    fields = (("valor", "Valor desejado (R$)", {}),)

    def info_text(self):
        return (f"Juros de {ponte.JUROS_EMPRESTIMO_PCT}% sobre o valor contratado.\n"
                f"Dívida atual: {fmt_money(self.app.account.emprestimo)}")

    def submit(self, v):
        cents = self.valor(v["valor"])
        if cents:
            res = self.api("EMPPEGAR", self.app.account.nome, cents, "Empréstimo contratado")
            if res:
                self.done(res, "Empréstimo liberado! Valor creditado na sua conta.")


class EmpPagarScreen(FormScreen):
    heading = "Pagar empréstimo"
    fields = (("valor", "Valor a pagar (R$)", {}),)

    def info_text(self):
        a = self.app.account
        return (f"Dívida com juros: {fmt_money(a.emprestimo)}\n"
                f"Saldo em conta: {fmt_money(a.saldo)}")

    def extra_buttons(self):
        T.button(self, "Quitar dívida inteira", self.quitar, kind="secondary").pack(
            fill="x", padx=50, pady=3)

    def pagar(self, cents):
        res = self.api("EMPPAGAR", self.app.account.nome, cents, "Pagamento de empréstimo")
        if res:
            self.done(res, "Pagamento registrado!")

    def submit(self, v):
        cents = self.valor(v["valor"])
        if cents:
            self.pagar(cents)

    def quitar(self):
        if self.app.account.emprestimo <= 0:
            return self.show_msg(ERROS["E_SEMDIVIDA"], False)
        self.pagar(self.app.account.emprestimo)


class EmpRenegScreen(FormScreen):
    heading = "Renegociar empréstimo"
    submit_text = "Renegociar dívida"

    def info_text(self):
        a = self.app.account
        novo = a.emprestimo * (100 + ponte.JUROS_RENEG_PCT) // 100
        return (f"Dívida atual: {fmt_money(a.emprestimo)}\n"
                f"Novos juros: {ponte.JUROS_RENEG_PCT}%  ->  nova dívida: {fmt_money(novo)}")

    def submit(self, v):
        res = self.api("EMPRENEG", self.app.account.nome, "", "Renegociação de empréstimo")
        if res:
            self.done(res, "Empréstimo renegociado com os novos juros.")


# ================================================================ Depósito
class DepositoScreen(FormScreen):
    heading = "Simulação de depósito"
    fields = (("valor", "Valor (R$)", {}),)

    def info_text(self):
        return "O valor será creditado na sua própria conta."

    def submit(self, v):
        cents = self.valor(v["valor"])
        if not cents:
            return
        nome = self.app.account.nome
        desc = f"Pix {fmt_money(cents)} Remetente {nome}"
        res = self.api("DEPOSITO", nome, cents, desc)
        if res:
            self.done(res, f"Depósito de {fmt_money(cents)} realizado na sua conta!")


# ================================================================== Extrato
TIPOS = {"+": "Entrada", "-": "Saída", "C": "Crédito", "R": "Renegociação"}


class TabelaScreen(Screen):
    """Base para telas com tabela (Extrato e Admin)."""

    def tabela(self, colunas, largura, altura=14):
        quadro = tk.Frame(self, bg=T.BG)
        quadro.pack(fill="both", expand=True, padx=14, pady=6)
        tree = ttk.Treeview(quadro, columns=[c[0] for c in colunas], show="headings",
                            height=altura)
        for chave, titulo, larg in colunas:
            tree.heading(chave, text=titulo)
            tree.column(chave, width=larg, anchor="w", stretch=False)
        vbar = ttk.Scrollbar(quadro, orient="vertical", command=tree.yview)
        hbar = ttk.Scrollbar(quadro, orient="horizontal", command=tree.xview)
        tree.configure(yscrollcommand=vbar.set, xscrollcommand=hbar.set)
        hbar.pack(side="bottom", fill="x")
        vbar.pack(side="right", fill="y")
        tree.pack(side="left", fill="both", expand=True)
        return tree


class ExtratoScreen(TabelaScreen):
    def build(self, **kw):
        self.mk_header()
        self.mk_title("Extrato")
        tree = self.tabela([("desc", "Descrição", 250), ("tipo", "Tipo", 90),
                            ("valor", "Valor", 110)], 450)
        self.mk_msg()
        T.button(self, "Voltar", self.app.show_dashboard, kind="secondary").pack(
            fill="x", padx=50, pady=6)
        res = self.api("EXTRATO", self.app.account.nome)
        if not res:
            return
        if not res.body:
            return self.show_msg("Nenhuma transação registrada ainda.", None)
        self.show_msg("", None)
        for linha in reversed(res.body):          # mais recentes primeiro
            desc, sinal, valor = linha.rsplit(";", 2)
            prefixo = {"+": "+ ", "-": "- "}.get(sinal, "")
            tree.insert("", "end", values=(desc, TIPOS.get(sinal, sinal),
                                           prefixo + fmt_money(int(valor))))


# =================================================================== Admin
class AdminScreen(TabelaScreen):
    def build(self, **kw):
        self.mk_title("Administrador")
        T.label(self, "Contas cadastradas", "sub").pack()
        tree = self.tabela([("nome", "Nome", 110), ("cpf", "CPF", 100), ("saldo", "Saldo", 90),
                            ("lim", "Limite", 90), ("fat", "Fatura", 90),
                            ("emp", "Empréstimo", 100), ("chave", "Chave Pix", 140)],
                           720, altura=16)
        self.mk_msg()
        T.button(self, "Sair", self.app.logout).pack(fill="x", padx=60, pady=8)
        res = self.api("LISTAR", "ADMIN", "0000")
        if not res:
            return
        if not res.body:
            return self.show_msg("Nenhuma conta cadastrada.", None)
        self.show_msg(f"{len(res.body)} conta(s) cadastrada(s).", None)
        for linha in res.body:
            nome, cpf, saldo, lim, fat, emp, chave = (linha.split(";") + [""] * 7)[:7]
            tree.insert("", "end", values=(
                nome, cpf, fmt_money(int(saldo)), fmt_money(int(lim)),
                fmt_money(int(fat)), fmt_money(int(emp)), "" if chave == "-" else chave))


# ============================================ liga cada area as suas telas
PixAreaScreen.itens = (("Cadastrar chave Pix", PixChaveScreen),
                       ("Enviar Pix por chave", PixEnviarScreen),
                       ("Gerar QR Code (simulação)", PixGerarQRScreen),
                       ("Pagar conta com QR Code", PixQRScreen))
CartaoAreaScreen.itens = (("Ver limite do cartão", LimiteScreen),
                          ("Pagar fatura", FaturaScreen))
EmprestimoAreaScreen.itens = (("Pegar empréstimo", EmpPegarScreen),
                              ("Pagar empréstimo", EmpPagarScreen),
                              ("Renegociar empréstimo", EmpRenegScreen))

for _tela, _area in ((PixChaveScreen, PixAreaScreen), (PixQRScreen, PixAreaScreen),
                     (PixGerarQRScreen, PixAreaScreen),
                     (PixEnviarScreen, PixAreaScreen),
                     (LimiteScreen, CartaoAreaScreen), (FaturaScreen, CartaoAreaScreen),
                     (EmpPegarScreen, EmprestimoAreaScreen),
                     (EmpPagarScreen, EmprestimoAreaScreen),
                     (EmpRenegScreen, EmprestimoAreaScreen)):
    _tela.back = _area
