"""Serviço de importação: lê a planilha, identifica o modelo, trata os dados e
devolve a prévia para confirmação. Não grava nada no Google Agenda."""
import os
from fastapi import FastAPI, File, HTTPException, UploadFile
from .leitor import ler_linhas
from .modelos import RespostaPrevia
from .perfis import IMPORTADORES, detectar_perfil

TAMANHO_MAXIMO = int(os.getenv("TAMANHO_MAXIMO_MB", "5")) * 1024 * 1024

aplicacao = FastAPI(title="Serviço de Importação", version="0.2.0",
                    description="Importa planilhas (.csv/.xlsx) de modelos diferentes e gera a prévia de eventos.")

@aplicacao.get("/saude", tags=["infra"])
def saude():
    return {"status": "ok"}

@aplicacao.get("/importacoes/perfis", tags=["importação"], summary="Modelos de planilha reconhecidos")
def listar_perfis():
    return {"programacao": "Uma atividade por linha (coluna 'Título da atividade').",
            "cronograma": "Blocos por data com 'Metas gerais' e 'Tarefas'."}

@aplicacao.post("/importacoes/previa", response_model=RespostaPrevia, tags=["importação"],
                summary="Envia a planilha e recebe a prévia para confirmação")
async def gerar_previa(arquivo: UploadFile = File(...)):
    nome = (arquivo.filename or "").lower()
    if not nome.endswith((".csv", ".xlsx")):
        raise HTTPException(415, "Envie um arquivo .csv ou .xlsx.")
    conteudo = await arquivo.read(TAMANHO_MAXIMO + 1)
    if len(conteudo) > TAMANHO_MAXIMO:
        raise HTTPException(413, "Arquivo maior que o limite permitido.")
    try:
        linhas = ler_linhas(nome, conteudo)
    except Exception:
        raise HTTPException(422, "Não foi possível ler a planilha.")
    perfil, cabecalho = detectar_perfil(linhas)
    if not perfil:
        raise HTTPException(422, "Modelo de planilha não reconhecido. Veja GET /importacoes/perfis.")
    eventos, observacoes = IMPORTADORES[perfil](linhas, cabecalho)
    com_erro = sum(1 for e in eventos if e.erros)
    return RespostaPrevia(perfil=perfil, total=len(eventos), validos=len(eventos) - com_erro, com_erro=com_erro,
                          com_aviso=sum(1 for e in eventos if e.avisos and not e.erros),
                          observacoes=observacoes, eventos=eventos)
