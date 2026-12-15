#!/usr/bin/env bash
set -euo pipefail

# Descobre a pasta infra/ a partir do local do script (funciona de qualquer diretório)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if   [ -d "$SCRIPT_DIR/infra" ];    then INFRA="$SCRIPT_DIR/infra"      # script na raiz
elif [ -d "$SCRIPT_DIR/../infra" ]; then INFRA="$SCRIPT_DIR/../infra"   # script em scripts/
else echo "Não achei a pasta infra/ perto de $SCRIPT_DIR" >&2; exit 1
fi

command -v jq >/dev/null || { echo "Instale o jq (ex.: sudo apt install jq)" >&2; exit 1; }
[ $# -ge 1 ] || { echo "Uso: $0 <nome> [imagem] [porta]" >&2; exit 1; }

NAME="$1"; IMAGE="${2:-nginx:alpine}"; PORT="${3:-80}"
F="$INFRA/projects.auto.tfvars.json"
[ -f "$F" ] || echo '{"projects":{}}' > "$F"

jq --arg n "$NAME" --arg i "$IMAGE" --argjson p "$PORT" \
   '.projects[$n] = {image:$i, port:$p}' "$F" > "$F.tmp" && mv "$F.tmp" "$F"

terraform -chdir="$INFRA" apply -auto-approve
echo "→ http://$NAME.localhost"