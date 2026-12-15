#!/bin/bash
# =====================================
# Atualiza certificado Tailscale e reinicia Nginx
# =====================================

# FQDN da VM no Tailnet
TAILSCALE_FQDN="nginx.quoll-sirius.ts.net"

# Caminho para salvar o certificado e chave
CERT_PATH="/etc/nginx/tailscale-cert.pem"
KEY_PATH="/etc/nginx/tailscale-key.pem"

# Gerar certificado Tailscale para o FQDN
sudo tailscale cert $TAILSCALE_FQDN | sudo tee /etc/nginx/tailscale-cert.pem > /dev/null
sudo tailscale cert $TAILSCALE_FQDN --key | sudo tee /etc/nginx/tailscale-key.pem > /dev/null

# Ajustar permissões
sudo chmod 644 /etc/nginx/tailscale-cert.pem
sudo chmod 600 /etc/nginx/tailscale-key.pem


# Reiniciar Nginx para aplicar novo certificado
sudo systemctl restart nginx

echo "✅ Certificado atualizado e Nginx reiniciado"
