import re
import unicodedata
from datetime import date, time

def normalizar(texto: str) -> str:
    """Minúsculo e sem acento, para comparar nomes de colunas."""
    t = unicodedata.normalize("NFD", texto or "")
    return "".join(c for c in t if unicodedata.category(c) != "Mn").lower().strip()

_RE_DATA = re.compile(r"(\d{1,2})/(\d{1,2})/(\d{4})")

def extrair_data(texto: str):
    m = _RE_DATA.search(texto or "")
    if not m:
        return None
    dia, mes, ano = map(int, m.groups())
    try:
        return date(ano, mes, dia)
    except ValueError:
        return None

# Aceita "19:00", "18", "08 horas", "7:00h", "08h às 10h", "13 hpras" (typo)
_RE_HORA = re.compile(r"(?<!\d)(\d{1,2})(?::(\d{2}))?(?:\s*h|\b)", re.I)

def extrair_horas(texto: str) -> list[time]:
    horas = []
    for m in _RE_HORA.finditer(texto or ""):
        h, mi = int(m.group(1)), int(m.group(2) or 0)
        if h < 24 and mi < 60:
            horas.append(time(h, mi))
    return horas
