"""Testes das funcoes puras da ponte e um teste real contra o backend.

Rodar a partir da raiz do projeto:

    python -m unittest discover -s testes/python

Os testes marcados com "integracao" montam e executam o MARS de verdade;
saem sem falhar quando Java ou o simulador nao estao disponiveis.
"""

import shutil
import sys
import unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
if str(RAIZ) not in sys.path:
    sys.path.insert(0, str(RAIZ))

import frontend.ponte as ponte  # noqa: E402


class TestDinheiro(unittest.TestCase):
    def test_formatar(self):
        casos = {
            0: "R$ 0,00",
            5: "R$ 0,05",
            1234: "R$ 12,34",
            100000: "R$ 1.000,00",
            123456789: "R$ 1.234.567,89",
            -1234: "-R$ 12,34",
        }
        for centavos, esperado in casos.items():
            with self.subTest(centavos=centavos):
                self.assertEqual(ponte.formatar_dinheiro(centavos), esperado)

    def test_converter(self):
        casos = {
            "12,34": 1234,
            "R$ 12,34": 1234,
            "1.234,56": 123456,
            "1,234.56": 123456,
            "1234": 123400,
            "12": 1200,
            "0": 0,
            "0,05": 5,
            "12.5": 1250,
            "1.234": 123400,
            "1 234,56": 123456,
            "-5,00": -500,
            "-R$ 5,00": -500,
        }
        for texto, esperado in casos.items():
            with self.subTest(texto=texto):
                self.assertEqual(ponte.converter_dinheiro(texto), esperado)

    def test_converter_invalido(self):
        for texto in ("", "   ", "abc", ",", "12,345", "1,2,3"):
            with self.subTest(texto=texto):
                with self.assertRaises(ValueError):
                    ponte.converter_dinheiro(texto)

    def test_ida_e_volta(self):
        for centavos in (0, 1, 99, 100, 1234, -98765):
            with self.subTest(centavos=centavos):
                self.assertEqual(
                    ponte.converter_dinheiro(ponte.formatar_dinheiro(centavos)), centavos
                )


class TestProtocolo(unittest.TestCase):
    def test_montar_comando(self):
        self.assertEqual(ponte.montar_comando("CAD", "Ana", "1234", "000"), "CAD|Ana|1234|000")
        self.assertEqual(ponte.montar_comando("INFO"), "INFO")

    def test_montar_comando_com_acento(self):
        comando = ponte.montar_comando("CAD", "João da Silva", "1234", "000")
        self.assertEqual(comando, "CAD|João da Silva|1234|000")
        # o separador continua sendo so o pipe, mesmo com acento no nome
        self.assertEqual(comando.count("|"), 3)

    def test_interpretar_resposta_com_acento(self):
        resultado = ponte.interpretar_resposta("OK|João da Silva|1234")
        self.assertEqual(resultado.campo(1), "João da Silva")

    def test_montar_comando_recusa_separador(self):
        with self.assertRaises(ponte.ErroDaPonte):
            ponte.montar_comando("CAD", "Ana|Paula")

    def test_montar_comando_recusa_quebra_de_linha(self):
        with self.assertRaises(ponte.ErroDaPonte):
            ponte.montar_comando("CAD", "Ana\nPaula")

    def test_interpretar_ok(self):
        resultado = ponte.interpretar_resposta("OK|1|0\n")
        self.assertEqual(resultado.campos, ("OK", "1", "0"))
        self.assertEqual(resultado.campo(1), "1")
        self.assertEqual(resultado.campo(9, "x"), "x")

    def test_interpretar_erro(self):
        with self.assertRaises(ponte.ErroDaPonte) as contexto:
            ponte.interpretar_resposta("ERRO|5|comando desconhecido")
        self.assertEqual(contexto.exception.codigo, 5)
        self.assertEqual(contexto.exception.mensagem, "comando desconhecido")

    def test_interpretar_erro_com_separador_na_mensagem(self):
        with self.assertRaises(ponte.ErroDaPonte) as contexto:
            ponte.interpretar_resposta("ERRO|4|valor|invalido")
        self.assertEqual(contexto.exception.codigo, 4)
        self.assertEqual(contexto.exception.mensagem, "valor|invalido")

    def test_interpretar_vazio(self):
        with self.assertRaises(ponte.ErroDaPonte) as contexto:
            ponte.interpretar_resposta("   ")
        self.assertEqual(contexto.exception.codigo, 0)

    def test_interpretar_fora_do_protocolo(self):
        with self.assertRaises(ponte.ErroDaPonte):
            ponte.interpretar_resposta("qualquer coisa")

    def test_para_inteiro(self):
        self.assertEqual(ponte.para_inteiro("42"), 42)
        self.assertEqual(ponte.para_inteiro(" 7 "), 7)
        self.assertEqual(ponte.para_inteiro("", 9), 9)
        self.assertEqual(ponte.para_inteiro(None, 9), 9)


class TestConta(unittest.TestCase):
    def test_estado_inicial(self):
        conta = ponte.Conta(numero=7)
        self.assertEqual(conta.nome, "")
        self.assertEqual(conta.saldo, 0)


AMBIENTE_OK = shutil.which("java") is not None and ponte.SIMULADOR.is_file()


@unittest.skipUnless(AMBIENTE_OK, "Java ou Mars4_5.jar indisponivel")
class TestIntegracao(unittest.TestCase):
    """Monta os 9 modulos e conversa com o backend de verdade."""

    def test_info(self):
        resultado = ponte.executar_operacao("INFO")
        self.assertEqual(resultado.bruto, "OK|1|0")

    def test_comando_desconhecido(self):
        with self.assertRaises(ponte.ErroDaPonte) as contexto:
            ponte.executar_operacao("XYZ")
        self.assertEqual(contexto.exception.codigo, 5)

    def test_comando_vazio(self):
        with self.assertRaises(ponte.ErroDaPonte) as contexto:
            ponte.executar_operacao("   ")
        self.assertEqual(contexto.exception.codigo, 6)

    def test_acento_no_backend(self):
        """O acento chega ao MARS em UTF-8, sem BOM, e nao quebra a leitura."""
        with self.assertRaises(ponte.ErroDaPonte) as contexto:
            ponte.executar_operacao("CAD|João da Silva|1234|00000000000")
        self.assertEqual(contexto.exception.codigo, 5)

        gravado = ponte.ARQUIVO_ENTRADA.read_bytes()
        self.assertFalse(gravado.startswith(b"\xef\xbb\xbf"))
        self.assertIn("João da Silva".encode("utf-8"), gravado)


if __name__ == "__main__":
    unittest.main()
