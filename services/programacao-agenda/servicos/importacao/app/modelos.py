from datetime import datetime
from typing import Optional
from pydantic import BaseModel

class EventoPrevia(BaseModel):
    linha: int
    titulo: str
    inicio: Optional[datetime] = None
    fim: Optional[datetime] = None
    dia_inteiro: bool = False
    descricao: str = ""
    local: str = ""
    avisos: list[str] = []   # não bloqueiam a criação; o usuário confere na confirmação
    erros: list[str] = []    # bloqueiam a criação do evento

class RespostaPrevia(BaseModel):
    perfil: str
    total: int
    validos: int
    com_erro: int
    com_aviso: int
    observacoes: list[str]
    eventos: list[EventoPrevia]
