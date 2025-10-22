#!/usr/bin/env bash
set -e

# ==============================
# CONFIGURAÇÕES
# ==============================
PYTHON_VERSION="3.13.1"
SHELL_RC="$HOME/.bashrc"   # troque para ~/.zshrc se usar zsh

echo "⚡ Iniciando setup de Python com pyenv..."

# ==============================
# 1. Instalar dependências
# ==============================
echo "📦 Instalando dependências do sistema..."
sudo apt update
sudo apt install -y \
    make build-essential libssl-dev zlib1g-dev \
    libbz2-dev libreadline-dev libsqlite3-dev wget curl llvm \
    libncursesw5-dev xz-utils tk-dev libxml2-dev libxmlsec1-dev \
    libffi-dev liblzma-dev git

# ==============================
# 2. Instalar pyenv
# ==============================
if [ ! -d "$HOME/.pyenv" ]; then
    echo "⬇️ Instalando pyenv..."
    git clone https://github.com/pyenv/pyenv.git ~/.pyenv
else
    echo "✅ pyenv já instalado."
fi

# ==============================
# 3. Instalar pyenv-virtualenv
# ==============================
if [ ! -d "$HOME/.pyenv/plugins/pyenv-virtualenv" ]; then
    echo "⬇️ Instalando pyenv-virtualenv..."
    git clone https://github.com/pyenv/pyenv-virtualenv.git ~/.pyenv/plugins/pyenv-virtualenv
else
    echo "✅ pyenv-virtualenv já instalado."
fi

# ==============================
# 4. Configurar shell
# ==============================
if ! grep -q 'pyenv init' "$SHELL_RC"; then
    echo "⚙️ Configurando $SHELL_RC..."
    cat << 'EOF' >> "$SHELL_RC"

# >>> pyenv setup >>>
export PYENV_ROOT="$HOME/.pyenv"
export PATH="$PYENV_ROOT/bin:$PATH"
eval "$(pyenv init -)"
eval "$(pyenv virtualenv-init -)"
# <<< pyenv setup <<<
EOF
else
    echo "✅ pyenv já configurado em $SHELL_RC."
fi

# ==============================
# 5. Instalar versão do Python
# ==============================
export PYENV_ROOT="$HOME/.pyenv"
export PATH="$PYENV_ROOT/bin:$PATH"
eval "$(pyenv init -)"
eval "$(pyenv virtualenv-init -)"

if ! pyenv versions --bare | grep -q "^${PYTHON_VERSION}\$"; then
    echo "⬇️ Instalando Python $PYTHON_VERSION..."
    pyenv install "$PYTHON_VERSION"
else
    echo "✅ Python $PYTHON_VERSION já instalado."
fi

echo "📌 Definindo Python $PYTHON_VERSION como global..."
pyenv global "$PYTHON_VERSION"

echo "🎉 Setup concluído!"
echo "➡️ Reinicie o terminal ou rode: source $SHELL_RC ou source ~/.bashrc"
echo "➡️ Versão ativa: $(python --version)"
