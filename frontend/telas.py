"""Telas da interface.

Regra: tela nao chama subprocess nem abre arquivo. Toda conversa com o
backend passa por frontend.ponte, chamada pelo Aplicativo.

Cada tela herda de Tela e implementa construir() e, se precisar,
ao_entrar() / ao_sair().
"""

import tkinter as tk
from tkinter import ttk

import frontend.ponte as ponte
import frontend.tema as tema


def botao(pai, texto, acao, estilo="Secundario.TButton"):
    return ttk.Button(pai, text=texto, command=acao, style=estilo, cursor="hand2")


MENSAGENS_DE_ERRO = {
    1: "Conta não encontrada",
    2: "Senha inválida",
    3: "Saldo insuficiente",
    4: "Valor inválido",
    5: "Comando desconhecido",
    6: "Campo vazio",
    7: "Operação não permitida",
}


def erro_texto(erro: ponte.ErroDaPonte) -> str:
    """Mensagem acentuada para a tela; mantém o código para depurar.

    O backend continua em ASCII (regra do projeto para .asm). Esta tabela
    converte o código do protocolo na frase exibida ao usuário.
    """
    base = MENSAGENS_DE_ERRO.get(erro.codigo)
    if base is None:
        return erro.mensagem
    return f"{base} (código {erro.codigo})"


class Tela(ttk.Frame):
    """Base de todas as telas."""

    def __init__(self, mestre, aplicativo):
        super().__init__(mestre, style="TFrame", padding=24)
        self.aplicativo = aplicativo
        self.campos = {}
        self.entradas = []
        self.construir()
        self.mensagem = ttk.Label(
            self, text="", style="Mensagem.TLabel", wraplength=480, justify="left"
        )
        self.mensagem.pack(fill="x", pady=(14, 0))

    def construir(self):
        """Monte os widgets aqui. Chamado uma vez, antes de ao_entrar()."""

    def ao_entrar(self):
        """Chamado quando a tela passa a ser a visivel."""

    def ao_sair(self):
        """Chamado quando outra tela assume."""

    def mostrar_mensagem(self, texto: str, tipo: str = "info"):
        cores = {
            "erro": tema.ERRO,
            "ok": tema.SUCESSO,
            "aviso": tema.AVISO,
            "info": tema.TEXTO_SUAVE,
        }
        self.mensagem.configure(text=texto, foreground=cores.get(tipo, tema.TEXTO_SUAVE))

    def chamar_banco(self, comando: str) -> ponte.Resultado:
        return self.aplicativo.chamar_banco(comando)


class TelaDeFormulario(Tela):
    """Tela com marca, titulo e um cartao central para campos."""

    def __init__(self, mestre, aplicativo, titulo: str, subtitulo: str = ""):
        self.titulo_tela = titulo
        self.subtitulo_tela = subtitulo
        super().__init__(mestre, aplicativo)

    def construir(self):
        ttk.Label(self, text="BANCO DIGITAL AAAC", style="Marca.TLabel").pack(anchor="w")
        ttk.Label(self, text=self.titulo_tela, style="Titulo.TLabel").pack(anchor="w", pady=(12, 0))
        if self.subtitulo_tela:
            ttk.Label(self, text=self.subtitulo_tela, style="Subtitulo.TLabel").pack(
                anchor="w", pady=(4, 0)
            )

        self.cartao = ttk.Frame(self, style="Cartao.TFrame", padding=20)
        self.cartao.pack(fill="x", pady=(18, 0))

        self.rodape = ttk.Frame(self, style="TFrame")
        self.rodape.pack(fill="x", pady=(14, 0))

    def campo(self, chave: str, rotulo: str, segredo: bool = False) -> tk.StringVar:
        caixa = ttk.Frame(self.cartao, style="Cartao.TFrame")
        caixa.pack(fill="x", pady=(0, 12))
        ttk.Label(caixa, text=rotulo, style="Cartao.TLabel").pack(anchor="w")

        variavel = tk.StringVar()
        entrada = ttk.Entry(caixa, textvariable=variavel, show="*" if segredo else "")
        entrada.pack(fill="x", pady=(4, 0))

        self.campos[chave] = variavel
        self.entradas.append(entrada)
        return variavel

    def valor(self, chave: str) -> str:
        return self.campos[chave].get().strip()

    def focar(self):
        if self.entradas:
            self.entradas[0].focus_set()

    def limpar_campos(self):
        for variavel in self.campos.values():
            variavel.set("")


class TelaDeLogin(TelaDeFormulario):
    def __init__(self, mestre, aplicativo):
        super().__init__(
            mestre,
            aplicativo,
            "Entrar",
            "Informe o nome e a senha da sua conta.",
        )

    def construir(self):
        super().construir()
        self.campo("nome", "Nome")
        self.campo("senha", "Senha", segredo=True)

        botao(self.cartao, "Entrar", self.entrar, "Primario.TButton").pack(fill="x", pady=(6, 0))
        botao(
            self.rodape, "Criar conta", self.ir_para_cadastro, "Secundario.TButton"
        ).pack(fill="x")

        atalhos = ttk.Frame(self.rodape, style="TFrame")
        atalhos.pack(fill="x", pady=(8, 0))
        botao(atalhos, "Testar backend", self.testar_backend, "Link.TButton").pack(side="left")
        botao(atalhos, "Prévia da conta", self.previa_conta, "Link.TButton").pack(
            side="left", padx=(12, 0)
        )
        botao(atalhos, "Prévia do admin", self.previa_admin, "Link.TButton").pack(
            side="left", padx=(12, 0)
        )
        botao(atalhos, "Sair", self.aplicativo.destroy, "Link.TButton").pack(side="right")

    def ao_entrar(self):
        self.mostrar_mensagem("")
        disponivel, texto = ponte.verificar_ambiente()
        if disponivel:
            self.mostrar_mensagem(f"{texto}.", "info")
        else:
            self.mostrar_mensagem(f"{texto}. Veja o README.", "erro")
        self.focar()

    def entrar(self):
        nome = self.valor("nome")
        senha = self.valor("senha")
        if not nome or not senha:
            self.mostrar_mensagem("Preencha nome e senha.", "aviso")
            return

        try:
            resultado = self.chamar_banco(ponte.montar_comando("LOGIN", nome, senha))
        except ponte.ErroDaPonte as erro:
            self.mostrar_mensagem(f"Não foi possível entrar ({erro_texto(erro)})", "erro")
            return

        numero = ponte.para_inteiro(resultado.campo(1), 0)
        conta = ponte.Conta(numero=numero, nome=nome)
        self.aplicativo.mostrar(TelaPrincipal, conta=conta)

    def testar_backend(self):
        try:
            resultado = self.chamar_banco("INFO")
        except ponte.ErroDaPonte as erro:
            self.mostrar_mensagem(f"Backend não respondeu ({erro_texto(erro)})", "erro")
            return
        self.mostrar_mensagem(f"Backend respondeu: {resultado.bruto}", "ok")

    def ir_para_cadastro(self):
        self.aplicativo.mostrar(TelaDeCadastro)

    def previa_conta(self):
        conta = ponte.Conta(numero=1, nome="Ana Souza", saldo=125050)
        self.aplicativo.mostrar(TelaPrincipal, conta=conta, previa=True)

    def previa_admin(self):
        self.aplicativo.mostrar(TelaDeAdministrador, previa=True)


class TelaDeCadastro(TelaDeFormulario):
    def __init__(self, mestre, aplicativo):
        super().__init__(
            mestre,
            aplicativo,
            "Criar conta",
            "Nome, CPF e senha. A senha pode ser numérica ou texto.",
        )

    def construir(self):
        super().construir()
        self.campo("nome", "Nome")
        self.campo("cpf", "CPF (somente números)")
        self.campo("senha", "Senha", segredo=True)

        botao(self.cartao, "Cadastrar", self.cadastrar, "Primario.TButton").pack(
            fill="x", pady=(6, 0)
        )
        botao(
            self.rodape, "Voltar ao login", self.ir_para_login, "Secundario.TButton"
        ).pack(fill="x")

    def ao_entrar(self):
        self.mostrar_mensagem("")
        self.focar()

    def cadastrar(self):
        nome = self.valor("nome")
        cpf = "".join(caractere for caractere in self.valor("cpf") if caractere.isdigit())
        senha = self.valor("senha")

        if not nome or not senha or not cpf:
            self.mostrar_mensagem("Preencha nome, CPF e senha.", "aviso")
            return
        if len(cpf) != 11:
            self.mostrar_mensagem("O CPF deve ter 11 dígitos.", "aviso")
            return

        try:
            resultado = self.chamar_banco(ponte.montar_comando("CAD", nome, senha, cpf))
        except ponte.ErroDaPonte as erro:
            self.mostrar_mensagem(f"Não foi possível cadastrar ({erro_texto(erro)})", "erro")
            return

        numero = resultado.campo(1, "?")
        self.limpar_campos()
        self.mostrar_mensagem(f"Conta {numero} criada. Agora faça login.", "ok")

    def ir_para_login(self):
        self.aplicativo.mostrar(TelaDeLogin)


class TelaDeArea(Tela):
    """Tela com cabecalho e area de conteudo. Usada pela conta e pelo admin."""

    def __init__(self, mestre, aplicativo, titulo: str = ""):
        self.titulo_area = titulo
        super().__init__(mestre, aplicativo)

    def construir(self):
        self.cabecalho = ttk.Frame(self, style="Cartao.TFrame", padding=20)
        self.cabecalho.pack(fill="x")
        if self.titulo_area:
            ttk.Label(self.cabecalho, text=self.titulo_area, style="Cartao.TLabel").pack(anchor="w")

        self.conteudo = ttk.Frame(self, style="TFrame")
        self.conteudo.pack(fill="both", expand=True, pady=(16, 0))

    def aviso_de_previa(self):
        faixa = tk.Frame(self.conteudo, bg=tema.AVISO_FUNDO)
        faixa.pack(fill="x", pady=(0, 10))
        ttk.Label(
            faixa,
            text="Prévia com dados fictícios. Este comando ainda não existe no backend.",
            style="Aviso.TLabel",
            wraplength=460,
            justify="left",
        ).pack(padx=10, pady=6)


class TelaPrincipal(TelaDeArea):
    def __init__(self, mestre, aplicativo, conta: ponte.Conta, previa: bool = False):
        self.conta = conta
        self.previa = previa
        super().__init__(mestre, aplicativo)

    def construir(self):
        super().construir()

        self.rotulo_nome = ttk.Label(
            self.cabecalho, text=self.conta.nome, style="CartaoTitulo.TLabel"
        )
        self.rotulo_nome.pack(pady=(8, 0))

        self.rotulo_saldo = ttk.Label(
            self.cabecalho,
            text=ponte.formatar_dinheiro(self.conta.saldo),
            style="Valor.TLabel",
        )
        self.rotulo_saldo.pack(pady=(2, 0))

        ttk.Label(
            self.cabecalho, text=f"Conta {self.conta.numero}", style="Codigo.TLabel"
        ).pack(pady=(2, 0))

        if self.previa:
            self.aviso_de_previa()

        grade = ttk.Frame(self.conteudo, style="TFrame")
        grade.pack(fill="x")
        grade.columnconfigure(0, weight=1)
        grade.columnconfigure(1, weight=1)

        acoes = (
            ("Pix", "Etapa 4"),
            ("Caixinha Turbo", "Etapa 4"),
            ("Cartão", "Etapa 4"),
            ("Recarga", "Etapa 4"),
            ("Empréstimo", "Etapa 5"),
            ("Extrato", "Etapa 5"),
        )
        for indice, (rotulo, etapa) in enumerate(acoes):
            acao = lambda r=rotulo, e=etapa: self.recurso_pendente(r, e)
            botao(grade, rotulo, acao, "Secundario.TButton").grid(
                row=indice // 2, column=indice % 2, sticky="ew", padx=4, pady=4
            )

        barra = ttk.Frame(self.conteudo, style="TFrame")
        barra.pack(fill="x", pady=(14, 0))
        botao(barra, "Atualizar dados", self.atualizar, "Link.TButton").pack(side="left")
        botao(barra, "Sair da conta", self.sair, "Link.TButton").pack(side="right")

    def ao_entrar(self):
        self.mostrar_mensagem("")
        self.atualizar()

    def atualizar(self):
        if self.previa:
            self.mostrar_mensagem("Dados de exemplo; nada foi consultado no backend.", "aviso")
            return

        try:
            resultado = self.chamar_banco(
                ponte.montar_comando("INFO", self.conta.numero)
            )
        except ponte.ErroDaPonte as erro:
            self.mostrar_mensagem(
                f"Não foi possível carregar a conta ({erro_texto(erro)})", "erro"
            )
            return

        nome = resultado.campo(1) or self.conta.nome
        saldo = ponte.para_inteiro(resultado.campo(2), self.conta.saldo)
        self.conta.nome = nome
        self.conta.saldo = saldo
        self.rotulo_nome.configure(text=nome)
        self.rotulo_saldo.configure(text=ponte.formatar_dinheiro(saldo))
        self.mostrar_mensagem("Dados atualizados.", "ok")

    def recurso_pendente(self, rotulo: str, etapa: str):
        self.mostrar_mensagem(
            f"{rotulo} entra na {etapa}. O backend ainda não tem esse comando.", "aviso"
        )

    def sair(self):
        self.aplicativo.mostrar(TelaDeLogin)


class TelaDeAdministrador(TelaDeArea):
    def __init__(self, mestre, aplicativo, previa: bool = False):
        self.previa = previa
        super().__init__(mestre, aplicativo, "Administração")

    def construir(self):
        super().construir()

        if self.previa:
            self.aviso_de_previa()

        self.tabela = ttk.Treeview(
            self.conteudo,
            columns=("numero", "nome", "saldo"),
            show="headings",
            height=9,
        )
        self.tabela.heading("numero", text="Conta")
        self.tabela.heading("nome", text="Nome")
        self.tabela.heading("saldo", text="Saldo")
        self.tabela.column("numero", width=70, anchor="center")
        self.tabela.column("nome", width=230, anchor="w")
        self.tabela.column("saldo", width=130, anchor="e")
        self.tabela.pack(fill="both", expand=True)

        barra = ttk.Frame(self.conteudo, style="TFrame")
        barra.pack(fill="x", pady=(12, 0))
        botao(barra, "Atualizar", self.atualizar, "Primario.TButton").pack(side="left")
        botao(barra, "Voltar ao login", self.voltar, "Secundario.TButton").pack(
            side="left", padx=(8, 0)
        )

    def ao_entrar(self):
        self.mostrar_mensagem("")
        self.atualizar()

    def atualizar(self):
        for item in self.tabela.get_children():
            self.tabela.delete(item)

        if self.previa:
            exemplos = (
                (1, "Ana Souza", 125050),
                (2, "Bruno Lima", 4800),
                (3, "Carla Dias", -2500),
            )
            for numero, nome, saldo in exemplos:
                self.tabela.insert(
                    "", "end", values=(numero, nome, ponte.formatar_dinheiro(saldo))
                )
            self.mostrar_mensagem("Dados de exemplo; nada foi consultado no backend.", "aviso")
            return

        try:
            resultado = self.chamar_banco("LISTAR")
        except ponte.ErroDaPonte as erro:
            self.mostrar_mensagem(f"LISTAR indisponível ({erro_texto(erro)})", "erro")
            return

        dados = resultado.campos[1:]
        for inicio in range(0, len(dados) - 2, 3):
            numero, nome, saldo = dados[inicio : inicio + 3]
            self.tabela.insert(
                "",
                "end",
                values=(numero, nome, ponte.formatar_dinheiro(ponte.para_inteiro(saldo))),
            )
        total = len(dados) // 3
        rotulo = "conta listada" if total == 1 else "contas listadas"
        self.mostrar_mensagem(f"{total} {rotulo}.", "ok")

    def voltar(self):
        self.aplicativo.mostrar(TelaDeLogin)
