#!/bin/bash
# Script de instalação e configuração do PostgreSQL em Linux (Debian/Ubuntu)
# Autor: Kaê Budke

# ==============================
# 1. Definir variáveis
# ==============================
PG_VERSION="15"
DB_NAME="meubanco"
DB_USER="meuusuario"
DB_PASS="minhasenha"

# ==============================
# 2. Atualizar pacotes do sistema
# ==============================
sudo apt update -y && sudo apt upgrade -y

# ==============================
# 3. Instalar PostgreSQL e contrib
# ==============================
sudo apt install -y postgresql postgresql-contrib

# ==============================
# 4. Habilitar e iniciar o serviço
# ==============================
sudo systemctl enable postgresql
sudo systemctl start postgresql

# ==============================
# 5. Criar usuário e banco de dados
# ==============================
sudo -u postgres psql -c "CREATE USER $DB_USER WITH PASSWORD '$DB_PASS';"
sudo -u postgres psql -c "CREATE DATABASE $DB_NAME OWNER $DB_USER;"

# ==============================
# 6. Ajustar permissões do usuário
# ==============================
sudo -u postgres psql -c "ALTER ROLE $DB_USER CREATEDB;"

# ==============================
# 7. Configurar acesso remoto (opcional)
# ==============================
PG_HBA="/etc/postgresql/$PG_VERSION/main/pg_hba.conf"
POSTGRESQL_CONF="/etc/postgresql/$PG_VERSION/main/postgresql.conf"

sudo sed -i "s/#listen_addresses = 'localhost'/listen_addresses = '*'/g" $POSTGRESQL_CONF
echo "host    all             all             0.0.0.0/0               md5" | sudo tee -a $PG_HBA
echo "host    all             all             ::/0                    md5" | sudo tee -a $PG_HBA

# ==============================
# 8. Reiniciar PostgreSQL
# ==============================
sudo systemctl restart postgresql

# ==============================
# 9. Exibir resumo da instalação
# ==============================
echo "=== Instalação e configuração concluídas ==="
echo "Banco de dados: $DB_NAME"
echo "Usuário: $DB_USER"
echo "Senha: $DB_PASS"
echo "Versão do PostgreSQL: $(psql --version)"