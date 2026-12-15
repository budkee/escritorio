import os
from sqlalchemy import create_engine, text
import pandas as pd

# Credenciais compartilhadas do serviço
DB_HOST = os.getenv("DB_HOST", "postgres")
DB_PORT = os.getenv("DB_PORT", "5432")
DB_USER = os.getenv("DB_USER", "postgres")
DB_PASSWORD = os.getenv("DB_PASSWORD", "postgres_password_secret")

# Nomes das bases
LOGS_DB = os.getenv("LOGS_DB_NAME", "logs_db")
NOTEBOOKS_DB = os.getenv("NOTEBOOKS_DB_NAME", "notebooks_db")

def get_logs_engine():
    """Conexão com o banco de logs dentro do container Postgres"""
    return create_engine(f"postgresql://{DB_USER}:{DB_PASSWORD}@{DB_HOST}:{DB_PORT}/{LOGS_DB}")

def get_notebooks_engine():
    """Conexão com o banco de cadernos dentro do container Postgres"""
    return create_engine(f"postgresql://{DB_USER}:{DB_PASSWORD}@{DB_HOST}:{DB_PORT}/{NOTEBOOKS_DB}")

def registrar_log(mensagem: str, nivel: str = "INFO"):
    engine = get_logs_engine()
    with engine.begin() as conn:
        conn.execute(text("""
            CREATE TABLE IF NOT EXISTS logs (
                id SERIAL PRIMARY KEY,
                data_hora TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                nivel VARCHAR(10),
                mensagem TEXT
            )
        """))
        conn.execute(
            text("INSERT INTO logs (nivel, mensagem) VALUES (:nivel, :mensagem)"),
            {"nivel": nivel, "mensagem": mensagem}
        )

def registrar_execucao_caderno(nome_caderno: str, autor: str, status: str):
    engine = get_notebooks_engine()
    with engine.begin() as conn:
        conn.execute(text("""
            CREATE TABLE IF NOT EXISTS registro_cadernos (
                id SERIAL PRIMARY KEY,
                data_execucao TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                nome_caderno VARCHAR(255),
                autor VARCHAR(100),
                status VARCHAR(50)
            )
        """))
        conn.execute(
            text("INSERT INTO registro_cadernos (nome_caderno, autor, status) VALUES (:nome, :autor, :status)"),
            {"nome": nome_caderno, "autor": autor, "status": status}
        )