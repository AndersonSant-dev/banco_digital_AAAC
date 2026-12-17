"""Banco Digital AAAC - ponto de entrada.  Execute:  python interface/principal.py

Janela unica: cada "tela" e um tk.Frame; ao navegar o Frame anterior e destruido
(sem resquicios de widgets) e o novo e criado no mesmo container.
"""
import queue
import threading
import traceback
import tkinter as tk

import ponte
import tema as T
from ponte import Account, fmt_money
from telas import AdminScreen, DashboardScreen, ExtratoScreen, LoginScreen  # noqa: F401


class App(tk.Tk):
    POLL_MS = 500                  # verifica mudancas feitas por outra janela

    def __init__(self):
        super().__init__()
        self.title(T.WINDOW_TITLE)
        self.geometry(T.WINDOW_SIZE)
        self.configure(bg=T.BG)
        self.container = tk.Frame(self, bg=T.BG)
        self.container.pack(fill="both", expand=True)
        self.current = None
        self.account = None                    # estado da conta logada
        self.nome_var = tk.StringVar()
        self.saldo_var = tk.StringVar()

        # sincronizacao entre janelas/terminais
        self.api_busy = False                  # chamada normal em andamento
        self._refresh_busy = False             # INFO automatico em andamento
        self._refresh_q = queue.Queue()
        self._data_sig = ponte.data_signature()
        self.after(self.POLL_MS, self._poll)

        self.show(LoginScreen)

    # -- navegacao (troca de Frame na mesma janela)
    def show(self, screen_cls, flash=None, **kw):
        if self.current is not None:
            self.current.destroy()
        self.current = screen_cls(self, **kw)
        self.current.pack(fill="both", expand=True)
        if flash:
            self.current.show_msg(*flash)

    def show_dashboard(self):
        self.show(DashboardScreen)

    # -- sessao
    def login(self, nome, res):
        self.account = Account.from_fields(nome, res.fields)
        if res.sig:
            self._data_sig = res.sig
        self.nome_var.set(nome)
        self.saldo_var.set(fmt_money(self.account.saldo))
        self.show_dashboard()

    def update_account(self, res):
        """Atualiza o estado a partir da resposta OK;saldo;limite;fatura;emprestimo;chave"""
        if len(res.fields) >= 5:
            self.account = Account.from_fields(self.account.nome, res.fields)
            if res.sig:
                self._data_sig = res.sig
            self.saldo_var.set(fmt_money(self.account.saldo))

    def logout(self):
        self.account = None
        self.nome_var.set("")
        self.saldo_var.set("")
        self.show(LoginScreen)

    # -- sincronizacao entre janelas
    def _poll(self):
        try:
            self._apply_refresh()
            if not self._refresh_busy and not self.api_busy:
                sig = ponte.data_signature()
                if sig != self._data_sig:
                    if self.account is not None:
                        self._refresh_busy = True
                        threading.Thread(
                            target=self._fetch_info,
                            args=(self.account.nome, self._data_sig),
                            daemon=True).start()
                    elif isinstance(self.current, AdminScreen):
                        self._data_sig = sig
                        self.show(AdminScreen)
                    else:
                        self._data_sig = sig
        except Exception:
            traceback.print_exc()
        try:
            self.after(self.POLL_MS, self._poll)
        except tk.TclError:
            pass

    def _fetch_info(self, nome, base_sig):
        try:
            res = ponte.run("INFO", nome)
        except Exception as e:
            self._refresh_q.put((nome, base_sig, None, e))
        else:
            self._refresh_q.put((nome, base_sig, res, None))

    def _apply_refresh(self):
        try:
            nome, base_sig, res, err = self._refresh_q.get_nowait()
        except queue.Empty:
            return
        self._refresh_busy = False
        if err is not None or res is None:
            return                         # tenta de novo no proximo ciclo
        if self._data_sig != base_sig:
            # Uma operacao local (ou outra atualizacao) mudou o estado enquanto
            # o INFO rodava; este resultado pode ser antigo, entao descarta.
            return
        self._data_sig = res.sig
        if self.account is None or self.account.nome != nome:
            return
        if res.ok:
            self.update_account(res)
            if hasattr(self.current, "refresh_info"):
                self.current.refresh_info()
            if isinstance(self.current, (ExtratoScreen, AdminScreen)):
                self.show(type(self.current))


if __name__ == "__main__":
    App().mainloop()
