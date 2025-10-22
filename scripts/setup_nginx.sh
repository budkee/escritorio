#!/bin/bash
# =====================================
# Script de instalação do Nginx
# =====================================

# ==============================
# 1. Atualizar o sistema
# ==============================
echo "🔄 Atualizando pacotes do sistema..."
sudo apt update -y
sudo apt upgrade -y

# ==============================
# 2. Instalar Nginx
# ==============================
echo "⬇️ Instalando Nginx..."
sudo apt install nginx -y

# ==============================
# 3. Habilitar e iniciar o serviço
# ==============================
echo "⚡ Ativando e iniciando o Nginx..."
sudo systemctl enable nginx
sudo systemctl start nginx

# ==============================
# 4. Configurar firewall (opcional)
# ==============================
echo "🔐 Configurando firewall para liberar HTTP e HTTPS..."
sudo ufw allow 'Nginx Full'
sudo ufw reload
# ==============================
# 5. Mostrar IP interno
# ==============================
IP_INTERNO=$(ip route get 1.1.1.1 | awk '{print $7}')
echo "📡 IP interno do servidor: http://$IP_INTERNO"

# ==============================
# 6. Mostrar IP público
# ==============================
IP_PUBLICO=$(curl -s ifconfig.me)
echo "🌍 IP público do servidor: http://$IP_PUBLICO (verifique port forwarding no roteador)"

# ==============================
# 7. Verificar status do Nginx
# ==============================
echo "✅ Verificando status do Nginx..."
sudo systemctl status nginx | grep Active

# ==============================
# 8. Testar instalação
# ==============================
echo "🌐 Teste acessando o IP do servidor no navegador."

echo "✅ Instalação do Nginx concluída!"