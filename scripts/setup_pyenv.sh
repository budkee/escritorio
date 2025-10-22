#!/usr/bin/env bash
set -e

# Versão do Python que você quer usar
PYTHON_VERSION="3.13.1"
# Nome do ambiente virtual
VENV_NAME="ecommerce-env"

echo "🔎 Verificando se o Python $PYTHON_VERSION está instalado..."
if ! pyenv versions --bare | grep -q "^${PYTHON_VERSION}\$"; then
    echo "⬇️ Instalando Python $PYTHON_VERSION via pyenv..."
    pyenv install "$PYTHON_VERSION"
else
    echo "✅ Python $PYTHON_VERSION já está instalado."
fi

echo "🔎 Verificando se o virtualenv $VENV_NAME existe..."
if ! pyenv virtualenvs --bare | grep -q "^${VENV_NAME}\$"; then
    echo "⬇️ Criando virtualenv $VENV_NAME..."
    pyenv virtualenv "$PYTHON_VERSION" "$VENV_NAME"
else
    echo "✅ Virtualenv $VENV_NAME já existe."
fi

echo "📌 Definindo $VENV_NAME como ambiente local do projeto..."
pyenv local "$VENV_NAME"

# Carrega pyenv
export PATH="$HOME/.pyenv/bin:$PATH"
eval "$(pyenv init --path)"
eval "$(pyenv virtualenv-init -)"

echo "⚡ Ativando ambiente $VENV_NAME..."
pyenv activate "$VENV_NAME"

echo "✅ Ambiente pronto! Para sair use: pyenv deactivate"
