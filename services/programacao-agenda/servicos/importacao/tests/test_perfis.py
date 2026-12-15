from datetime import datetime, time
from app.perfis import detectar_perfil, importar_cronograma, importar_programacao
from app.utilitarios import extrair_horas

CAB_P = ["Título da atividade", "Confirmação", "Data", "Início", "Término (previsão)", "Turno", "Local", "Telefone"]
CAB_C = ["MES / DATA", "METAS GERAIS", "TAREFAS", "HORÁRIOS", "ARÉAS RESPONSÁVEIS", "PESSOAS"]

def prog(titulo, data, ini="19:00", conf="Confirmado", fim="", turno="3. Noite"):
    return [titulo, conf, data, ini, fim, turno, "Autocine", "67 99999-0000"]

def test_horarios_em_texto_livre():
    assert extrair_horas("07 horas - 8:30h") == [time(7), time(8, 30)]
    assert extrair_horas("13 hpras") == [time(13)]
    assert extrair_horas("08h às 10h") == [time(8), time(10)]
    assert extrair_horas("18") == [time(18)]
    assert extrair_horas("Ao final") == [] and extrair_horas("-") == []

def test_detecta_perfis():
    assert detectar_perfil([CAB_P]) == ("programacao", 0)
    assert detectar_perfil([["", "Prog"], [], CAB_C]) == ("cronograma", 2)
    assert detectar_perfil([["a", "b"]])[0] is None

def test_programacao_datas_multiplas_cancelado_e_lgpd():
    ev, _ = importar_programacao([CAB_P,
        prog("Abertura", "21/09/2026 (segunda-feira)"), prog("Mostra", "TODOS"),
        prog("Oficina", "23, 24 e 25"), prog("Sem hora", "22/09/2026", ini=""),
        prog("Cancelada", "22/09/2026", conf="Cancelado"), prog("Fim", "25/09/2026", ini="18", fim="19:30")], 0)
    assert len([e for e in ev if e.titulo == "Mostra"]) == 5          # 21 a 25
    assert len([e for e in ev if e.titulo == "Oficina"]) == 3
    assert "turno: Noite" in next(e for e in ev if e.titulo == "Sem hora").erros[0]
    assert next(e for e in ev if e.titulo == "Cancelada").erros
    fim = next(e for e in ev if e.titulo == "Fim")
    assert (fim.inicio, fim.fim) == (datetime(2026, 9, 25, 18), datetime(2026, 9, 25, 19, 30))
    assert not any("99999" in e.descricao for e in ev)

def test_cronograma_heranca_horarios_e_sem_data():
    ev, _ = importar_cronograma([["", "Programação"], [], CAB_C,
        ["SETEMBRO", "1.1 Visita", "- Organizar visita;", "- ", "GERAL", "Lais"],
        ["02/10/2026", "2.1 Espaço", "- Preparar documento;", "MODELO SEMED", "", "Kelly"],
        ["", "", "- Montagem;", "07 horas - 8:30h", "", "Lais"],
        ["", "", "- Chegada;", "13 hpras", "", "Marcus"],
        ["", "", "- Desmontagem;", "Ao final", "", "Kaê"]], 2)
    assert ev[0].erros and "SETEMBRO" in ev[0].erros[0]               # bloco só com mês
    assert ev[1].dia_inteiro and ev[1].avisos                         # sem horário no início do dia
    assert (ev[2].inicio.hour, ev[2].fim.minute) == (7, 30)
    assert ev[3].inicio.hour == 13 and "Meta: 2.1 Espaço" in ev[3].descricao
    assert ev[4].inicio == ev[3].fim and ev[4].avisos                 # "Ao final" herda o término
