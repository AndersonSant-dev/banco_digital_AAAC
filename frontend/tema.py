"""Cores, fontes e estilos da interface.

Todas as telas importam daqui; nenhuma tela define cor direto. Trocar a
paleta e trocar este arquivo.
"""

import tkinter as tk
from tkinter import ttk

FUNDO = "#eef2f7"
CARTAO = "#ffffff"
PRIMARIA = "#1d4ed8"
PRIMARIA_ESCURA = "#1e40af"
TEXTO = "#0f172a"
TEXTO_SUAVE = "#475569"
BORDA = "#cbd5e1"
ERRO = "#b91c1c"
SUCESSO = "#15803d"
AVISO = "#b45309"
AVISO_FUNDO = "#fef3c7"
DESABILITADO = "#94a3b8"

FONTE = "Segoe UI"
FONTE_MONO = "Consolas"


def fonte(tamanho: int = 11, peso: str = "normal") -> tuple:
    return (FONTE, tamanho, peso)


def fonte_mono(tamanho: int = 10) -> tuple:
    return (FONTE_MONO, tamanho)


def aplicar(raiz: tk.Misc) -> ttk.Style:
    """Aplica a paleta e os estilos ttk na janela raiz."""
    estilo = ttk.Style(raiz)
    try:
        # "clam" respeita cores em todas as plataformas; "vista" ignora.
        estilo.theme_use("clam")
    except tk.TclError:
        pass

    raiz.configure(bg=FUNDO)

    estilo.configure("TFrame", background=FUNDO)
    estilo.configure("Cartao.TFrame", background=CARTAO)
    estilo.configure("TLabel", background=FUNDO, foreground=TEXTO, font=fonte(11))

    estilo.configure("Marca.TLabel", background=FUNDO, foreground=PRIMARIA, font=fonte(12, "bold"))
    estilo.configure("Titulo.TLabel", background=FUNDO, foreground=TEXTO, font=fonte(24, "bold"))
    estilo.configure("Subtitulo.TLabel", background=FUNDO, foreground=TEXTO_SUAVE, font=fonte(11))
    estilo.configure("Mensagem.TLabel", background=FUNDO, foreground=TEXTO_SUAVE, font=fonte(10))

    estilo.configure("Cartao.TLabel", background=CARTAO, foreground=TEXTO, font=fonte(11))
    estilo.configure("CartaoTitulo.TLabel", background=CARTAO, foreground=TEXTO, font=fonte(14, "bold"))
    estilo.configure("Valor.TLabel", background=CARTAO, foreground=PRIMARIA, font=fonte(26, "bold"))
    estilo.configure("Codigo.TLabel", background=CARTAO, foreground=TEXTO_SUAVE, font=fonte_mono(10))

    estilo.configure("Aviso.TLabel", background=AVISO_FUNDO, foreground=AVISO, font=fonte(10))
    estilo.configure("Erro.TLabel", background=FUNDO, foreground=ERRO, font=fonte(10))
    estilo.configure("Sucesso.TLabel", background=FUNDO, foreground=SUCESSO, font=fonte(10))

    estilo.configure("TButton", font=fonte(11), padding=(14, 8))
    estilo.configure(
        "Primario.TButton",
        font=fonte(11, "bold"),
        padding=(14, 10),
        background=PRIMARIA,
        foreground="#ffffff",
        borderwidth=0,
        focuscolor=PRIMARIA,
    )
    estilo.map(
        "Primario.TButton",
        background=[("pressed", PRIMARIA_ESCURA), ("active", PRIMARIA_ESCURA), ("disabled", BORDA)],
        foreground=[("disabled", DESABILITADO)],
    )
    estilo.configure("Secundario.TButton", font=fonte(11), padding=(14, 10))
    estilo.configure(
        "Link.TButton",
        font=fonte(10),
        padding=(2, 2),
        background=FUNDO,
        foreground=PRIMARIA,
        borderwidth=0,
        focuscolor=FUNDO,
    )
    estilo.map("Link.TButton", foreground=[("active", PRIMARIA_ESCURA)])

    estilo.configure("TEntry", padding=7, fieldbackground="#ffffff")
    estilo.configure("TSeparator", background=BORDA)

    estilo.configure(
        "Treeview",
        background=CARTAO,
        fieldbackground=CARTAO,
        foreground=TEXTO,
        rowheight=28,
        font=fonte(10),
        borderwidth=0,
    )
    estilo.configure("Treeview.Heading", font=fonte(10, "bold"), background="#e2e8f0", foreground=TEXTO)
    estilo.map("Treeview", background=[("selected", "#dbeafe")], foreground=[("selected", TEXTO)])

    return estilo
