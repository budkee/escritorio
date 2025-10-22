# Atualizar pacotes
sudo apt update && sudo apt upgrade -y

# Instalar dependências
sudo apt install -y curl gnupg

# Adicionar repositório oficial do Tailscale
curl -fsSL https://tailscale.com/install.sh | sh

# Entrar na VPN
sudo tailscale up
