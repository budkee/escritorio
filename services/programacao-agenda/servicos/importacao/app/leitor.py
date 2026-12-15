"""Lê CSV ou XLSX e devolve sempre a mesma estrutura: lista de linhas de textos."""
import csv
import io
from datetime import date, datetime, time
from openpyxl import load_workbook

def _texto(valor) -> str:
    if valor is None:
        return ""
    if isinstance(valor, datetime):
        return valor.strftime("%d/%m/%Y") if valor.time() == time() else valor.strftime("%H:%M")
    if isinstance(valor, date):
        return valor.strftime("%d/%m/%Y")
    if isinstance(valor, time):
        return valor.strftime("%H:%M")
    return str(valor).strip()

def ler_linhas(nome: str, conteudo: bytes) -> list[list[str]]:
    if nome.endswith(".csv"):
        texto = conteudo.decode("utf-8-sig", errors="replace")
        return [[c.strip() for c in l] for l in csv.reader(io.StringIO(texto, newline=""))]
    planilha = load_workbook(io.BytesIO(conteudo), read_only=True, data_only=True)
    return [[_texto(c) for c in l] for l in planilha.active.iter_rows(values_only=True)]
