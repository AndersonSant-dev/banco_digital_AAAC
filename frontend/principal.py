"""Ponto de entrada da interface.

Uso, a partir da raiz do projeto:

    python -m frontend.principal

ou

    .\\scripts\\rodar.ps1
"""

import tkinter as tk

import frontend.ponte as ponte
import frontend.tema as tema
from frontend.telas import TelaDeLogin, TelaPrincipal


class Aplicativo(tk.Tk):
    """Janela unica. Troca de tela destruindo a anterior (mesma janela)."""

    def __init__(self):
        super().__init__()
        self.title("Banco Digital AAAC")
        self.geometry("560x700")
        self.minsize(520, 640)

        tema.aplicar(self)

        self.container = tk.Frame(self, bg=tema.FUNDO)
        self.container.pack(fill="both", expand=True)

        self.tela = None
        self.mostrar(TelaDeLogin)

    def mostrar(self, classe, **opcoes):
        if self.tela is not None:
            self.tela.ao_sair()
            self.tela.destroy()

        self.tela = classe(self.container, self, **opcoes)
        self.tela.pack(fill="both", expand=True)
        self.tela.ao_entrar()

    def chamar_banco(self, comando: str) -> ponte.Resultado:
        """Executa o comando no MARS com o cursor de espera."""
        self.config(cursor="watch")
        try:
            self.update_idletasks()
            return ponte.executar_operacao(comando)
        finally:
            self.config(cursor="")

    def iniciar(self):
        self.mainloop()


def main():
    Aplicativo().iniciar()


if __name__ == "__main__":
    main()
