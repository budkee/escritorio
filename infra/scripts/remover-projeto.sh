#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if   [ -d "$SCRIPT_DIR/infra" ];    then INFRA="$SCRIPT_DIR/infra"
elif [ -d "$SCRIPT_DIR/../infra" ]; then INFRA="$SCRIPT_DIR/../infra"
else echo "Não achei a pasta infra/ perto de $SCRIPT_DIR" >&2; exit 1
fi

command -v jq >/dev/null || { echo "Instale o jq (ex.: sudo apt install jq)" >&2; exit 1; }
[ $# -eq 1 ] || { echo "Uso: $0 <nome>" >&2; exit 1; }

NAME="$1"
F="$INFRA/projects.auto.tfvars.json"
[ -f "$F" ] || { echo "Nenhum projeto cadastrado ($F não existe)" >&2; exit 1; }
jq -e --arg n "$NAME" '.projects | has($n)' "$F" >/dev/null \
  || { echo "Projeto '$NAME' não encontrado em $F" >&2; exit 1; }

jq --arg n "$NAME" 'del(.projects[$n])' "$F" > "$F.tmp" && mv "$F.tmp" "$F"

terraform -chdir="$INFRA" apply -auto-approve
echo "→ projeto '$NAME' removido"