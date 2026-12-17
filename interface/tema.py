"""Estilo centralizado. Quando os mockups chegarem, o ajuste visual (cores, fontes,
tamanhos, espacamentos) deve ficar quase todo aqui."""
import tkinter as tk
from tkinter import ttk

# ---- janela
WINDOW_TITLE = "Banco Digital AAAC"
WINDOW_SIZE = "520x760"

# ---- cores
BG = "#f5f2fb"
CARD = "#ffffff"
PRIMARY = "#6a2fd8"
PRIMARY_FG = "#ffffff"
SECONDARY = "#e4dcf6"
SECONDARY_FG = "#3b1a82"
TEXT = "#1e1636"
MUTED = "#6b6485"
OK = "#1b8a4b"
ERR = "#c62828"

# ---- fontes
FAMILY = "Segoe UI"
FONTS = {
    "title": (FAMILY, 22, "bold"),
    "h1": (FAMILY, 16, "bold"),
    "saldo": (FAMILY, 26, "bold"),
    "sub": (FAMILY, 11),
    "body": (FAMILY, 11),
    "msg": (FAMILY, 10, "bold"),
    "button": (FAMILY, 11, "bold"),
}

_FG = {"title": TEXT, "h1": TEXT, "saldo": PRIMARY, "sub": MUTED, "body": TEXT, "msg": ERR}


def label(parent, text="", kind="body", **kw):
    kw.setdefault("bg", parent.cget("bg"))
    kw.setdefault("fg", _FG.get(kind, TEXT))
    kw.setdefault("font", FONTS.get(kind, FONTS["body"]))
    return tk.Label(parent, text=text, **kw)


def button(parent, text, command, kind="primary", **kw):
    bg, fg = (PRIMARY, PRIMARY_FG) if kind == "primary" else (SECONDARY, SECONDARY_FG)
    kw.setdefault("font", FONTS["button"])
    kw.setdefault("padx", 12)
    kw.setdefault("pady", 8)
    return tk.Button(parent, text=text, command=command, bg=bg, fg=fg,
                     activebackground=bg, activeforeground=fg,
                     relief="flat", bd=0, cursor="hand2", **kw)


def entry(parent, show=None, **kw):
    return tk.Entry(parent, show=show, font=FONTS["body"], relief="solid", bd=1,
                    highlightthickness=0, **kw)


def combo(parent, values, **kw):
    return ttk.Combobox(parent, values=values, state="readonly", font=FONTS["body"], **kw)
