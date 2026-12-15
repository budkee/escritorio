"""Perfis de importação: cada estrutura de planilha tem um adaptador que a
converte para a mesma lista de EventoPrevia."""
import re
from collections import Counter
from datetime import date, datetime, time, timedelta
from .modelos import EventoPrevia
from .utilitarios import extrair_data, extrair_horas, normalizar

DURACAO_PADRAO = timedelta(hours=1)

def detectar_perfil(linhas):
    for i, l in enumerate(linhas[:10]):
        colunas = {normalizar(c) for c in l}
        if "titulo da atividade" in colunas:
            return "programacao", i
        if {"metas gerais", "tarefas"} <= colunas:
            return "cronograma", i
    return None, 0

def _mapa(cabecalho):
    return {normalizar(n): i for i, n in enumerate(cabecalho)}

def _celula(linha, mapa, nome):
    i = mapa.get(nome)
    return linha[i].strip() if i is not None and i < len(linha) else ""

# ---------- Perfil 1: Programação (uma atividade por linha) ----------
def _dias(texto, dias_programa):
    d = extrair_data(texto)
    if d:
        return [d]
    if normalizar(texto) == "todos" and dias_programa:           # todos os dias do evento
        total = (dias_programa[-1] - dias_programa[0]).days + 1
        return [dias_programa[0] + timedelta(days=i) for i in range(total)]
    numeros = [int(n) for n in re.findall(r"\d{1,2}", texto)]    # "23, 24 e 25"
    if numeros and dias_programa:
        ano, mes = Counter((d.year, d.month) for d in dias_programa).most_common(1)[0][0]
        try:
            return [date(ano, mes, n) for n in numeros]
        except ValueError:
            return []
    return []

def importar_programacao(linhas, cab):
    mapa = _mapa(linhas[cab])
    corpo = [(i + 1, l) for i, l in enumerate(linhas) if i > cab and any(c.strip() for c in l)]
    dias_programa = sorted({d for _, l in corpo if (d := extrair_data(_celula(l, mapa, "data")))})
    eventos = []
    for n, l in corpo:
        c = lambda nome: _celula(l, mapa, nome)
        titulo, erros, avisos = c("titulo da atividade"), [], []
        if not titulo:
            erros.append("Título obrigatório.")
        if normalizar(c("confirmacao")) == "cancelado":
            erros.append("Atividade cancelada na planilha.")
        dias = _dias(c("data"), dias_programa)
        if not dias:
            erros.append(f"Data não reconhecida: “{c('data') or 'vazia'}”.")
        h_ini, h_fim = extrair_horas(c("inicio")), extrair_horas(c("termino (previsao)"))
        if not h_ini:
            turno = re.sub(r"^\d+\.\s*", "", c("turno"))
            erros.append("Início não informado" + (f" (turno: {turno})." if turno else "."))
        if len(dias) > 1:
            avisos.append(f"Atividade repetida em {len(dias)} dias.")
        partes = [c("descricao / sinopse / release")]
        for rotulo, chave in [("Categoria", "categoria"), ("Linguagem", "linguagem artistica"),
                              ("Artista/ministrante", "nome palestrante/artista"), ("Vagas", "vagas"),
                              ("Observações", "observacoes"), ("Responsável", "responsavel"),
                              ("Inscrição", "link de inscricao"), ("Mapa", "local maps")]:
            if c(chave):
                partes.append(f"{rotulo}: {c(chave)}")   # telefone/WhatsApp ficam de fora (LGPD)
        base = dict(linha=n, titulo=titulo, descricao="\n".join(p for p in partes if p),
                    local=c("local"), avisos=avisos)
        for d in (dias or [None]):
            inicio = datetime.combine(d, h_ini[0]) if d and h_ini else None
            fim = None
            if inicio:
                fim = datetime.combine(d, h_fim[0]) if h_fim else inicio + DURACAO_PADRAO
            erros_dia = list(erros)
            if inicio and fim <= inicio:
                erros_dia.append("O término deve ser depois do início.")
            eventos.append(EventoPrevia(**base, inicio=inicio, fim=fim, erros=erros_dia))
    return eventos, ["Atividades sem término recebem duração de 1 hora.",
                     "Telefone e WhatsApp dos responsáveis não são enviados ao Google Agenda."]

# ---------- Perfil 2: Cronograma (blocos por data, metas e tarefas) ----------
def _limpar_tarefa(t):
    return re.sub(r"\s+", " ", re.sub(r"^[\s\-–•]+", "", t)).rstrip(" ;.")

def importar_cronograma(linhas, cab):
    mapa = _mapa(linhas[cab])
    data, periodo, meta, ultimo_fim, eventos = None, "", "", None, []
    for i, l in enumerate(linhas):
        if i <= cab or not any(c.strip() for c in l):
            continue
        c = lambda nome: _celula(l, mapa, nome)
        if c("mes / data"):                       # novo bloco: data completa ou só o mês
            data, periodo, ultimo_fim = extrair_data(c("mes / data")), c("mes / data"), None
        if c("metas gerais"):
            meta = c("metas gerais")
        tarefa = _limpar_tarefa(c("tarefas"))
        if not tarefa:
            continue
        erros, avisos, inicio, fim, dia_inteiro = [], [], None, None, False
        horas = extrair_horas(c("horarios"))
        if data is None:
            erros.append(f"Bloco “{periodo}” sem data definida: informe o dia na planilha.")
        elif horas:
            inicio = datetime.combine(data, horas[0])
            fim = datetime.combine(data, horas[1]) if len(horas) > 1 else inicio + DURACAO_PADRAO
            if fim <= inicio:
                erros.append("O término deve ser depois do início.")
        elif ultimo_fim:
            inicio, fim = ultimo_fim, ultimo_fim + DURACAO_PADRAO
            avisos.append(f"Horário não informado (“{c('horarios') or 'vazio'}”): usado o término da tarefa anterior.")
        else:
            inicio, dia_inteiro = datetime.combine(data, time()), True
            fim = inicio + timedelta(days=1)
            avisos.append("Sem horário: será criado como evento de dia inteiro.")
        if fim and not erros and not dia_inteiro:
            ultimo_fim = fim
        partes = [f"Meta: {meta}" if meta else "", f"Área: {c('areas responsaveis')}" if c("areas responsaveis") else "",
                  f"Pessoas: {c('pessoas')}" if c("pessoas") else ""]
        titulo = tarefa if len(tarefa) <= 100 else tarefa[:99] + "…"
        if titulo != tarefa:
            partes.insert(0, f"Tarefa: {tarefa}")
        eventos.append(EventoPrevia(linha=i + 1, titulo=titulo, inicio=inicio, fim=fim, dia_inteiro=dia_inteiro,
                                    descricao="\n".join(p for p in partes if p), avisos=avisos, erros=erros))
    return eventos, ["Tarefas sem término recebem duração de 1 hora.",
                     "Tarefas sem horário usam o término da tarefa anterior ou viram evento de dia inteiro."]

IMPORTADORES = {"programacao": importar_programacao, "cronograma": importar_cronograma}
