# ============================
# Non Persistent
# ============================
# Exemplo: encaminhar porta 80 do host para o Multipass
sudo multipass exec nginx -- bash -c "sudo apt install -y socat"
sudo socat TCP-LISTEN:8080,fork TCP:nginx:80 &
sudo socat TCP-LISTEN:8443,fork TCP:nginx:443 &


# ============================
# Persistently port forward 80 and 443 to a multipass VM
# ============================
multipass launch --name nginx-vm \
  --cloud-init cloud-init.yaml \
  --network "port:80,listen:0.0.0.0:80" \
  --network "port:443,listen:0.0.0.0:443"

# ============================
# Certificado SSL
# ============================
