#!/usr/bin/env bash
# Sobe o Librelinks + MongoDB (replica set) em containers, sem configuração manual.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

ENV_FILE=".env.docker"
BASE="${BASE:-}"
PLACEHOLDER="preencher_depois"

usage() {
  cat <<'EOF'
Uso: scripts/docker.sh [comando] [--base debian|ubuntu]

Comandos:
  up       gera o .env.docker (se faltar), builda a imagem e sobe tudo (padrão)
  down     para os containers (mantém os dados do MongoDB)
  logs     acompanha os logs do app
  status   mostra o estado dos containers
  reset    para tudo e APAGA os dados do MongoDB

Opções:
  --base debian   imagem base node:20-bookworm-slim (padrão)
  --base ubuntu   imagem base ubuntu:24.04 (Node.js instalado via NodeSource)

A escolha da base fica salva no .env.docker. Para trocar, rode "up --base ..." de novo.
EOF
}

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31mxx\033[0m %s\n' "$*" >&2; exit 1; }

# ---------- argumentos ----------
CMD="${1:-up}"
if [[ $# -gt 0 ]]; then shift; fi
case "$CMD" in -h|--help|help) usage; exit 0 ;; esac

while [[ $# -gt 0 ]]; do
  case "$1" in
    --base) BASE="${2:-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) warn "Opção desconhecida: $1"; usage; exit 1 ;;
  esac
done

# ---------- helpers de .env ----------
get_var() { # get_var ARQUIVO CHAVE
  [[ -f "$1" ]] || return 0
  { grep -E "^$2=" "$1" || true; } | tail -n1 | cut -d= -f2- | sed -e 's/^"//' -e 's/"$//'
}

set_var() { # set_var CHAVE VALOR
  local tmp
  tmp="$(mktemp)"
  { grep -vE "^$1=" "$ENV_FILE" || true; } > "$tmp"
  printf '%s=%s\n' "$1" "$2" >> "$tmp"
  cat "$tmp" > "$ENV_FILE"
  rm -f "$tmp"
}

set_default() { # set_default CHAVE VALOR  (só define se estiver vazio)
  if [[ -z "$(get_var "$ENV_FILE" "$1")" ]]; then set_var "$1" "$2"; fi
}

# ---------- checagens ----------
command -v docker >/dev/null 2>&1 || die "Docker não encontrado. Instale o Docker (ou Docker Desktop/OrbStack)."
docker info >/dev/null 2>&1 || die "O Docker não está rodando. Inicie o Docker e tente de novo."

if docker compose version >/dev/null 2>&1; then
  DC=(docker compose)
elif command -v docker-compose >/dev/null 2>&1; then
  DC=(docker-compose)
else
  die "'docker compose' não encontrado."
fi

check_standalone() {
  if ! grep -qs "standalone" next.config.js next.config.mjs next.config.ts 2>/dev/null; then
    warn "next.config.* não tem output: 'standalone'. O Dockerfile depende disso."
    warn "Adicione:  output: 'standalone'  dentro do objeto de configuração do Next."
  fi
}

ensure_env() {
  touch "$ENV_FILE"
  chmod 600 "$ENV_FILE"

  case "$BASE" in
    "")     ;;
    debian) set_var BASE_IMAGE "node:20-bookworm-slim" ;;
    ubuntu) set_var BASE_IMAGE "ubuntu:24.04" ;;
    *)      die "--base deve ser 'debian' ou 'ubuntu'." ;;
  esac
  set_default BASE_IMAGE "node:20-bookworm-slim"
  set_default APP_PORT "3000"
  set_default NODE_ENV "production"
  set_default DATABASE_URL "mongodb://mongo:27017/librelinks?replicaSet=rs0"
  set_default BETTER_AUTH_URL "http://localhost:$(get_var "$ENV_FILE" APP_PORT)"

  if [[ -z "$(get_var "$ENV_FILE" BETTER_AUTH_SECRET)" ]]; then
    command -v openssl >/dev/null 2>&1 || die "openssl não encontrado (necessário para gerar o BETTER_AUTH_SECRET)."
    log "Gerando BETTER_AUTH_SECRET"
    set_var BETTER_AUTH_SECRET "$(openssl rand -base64 32)"
  fi

  local key val
  for key in GOOGLE_CLIENT_ID GOOGLE_CLIENT_SECRET; do
    if [[ -z "$(get_var "$ENV_FILE" "$key")" ]]; then
      # Reaproveita do .env de desenvolvimento, se existir
      val="$(get_var .env "$key")"
      if [[ -z "$val" || "$val" == "$PLACEHOLDER" ]]; then
        val=""
        if [[ -t 0 ]]; then
          if [[ "$key" == *SECRET ]]; then
            read -rsp "$key (Enter para pular): " val || true
            echo
          else
            read -rp "$key (Enter para pular): " val || true
          fi
        fi
      fi
      set_var "$key" "${val:-$PLACEHOLDER}"
    fi
  done

  # Não deixa o arquivo com segredos ir para o Git
  if [[ -f .gitignore ]] && ! grep -qxF "$ENV_FILE" .gitignore; then
    printf '\n%s\n' "$ENV_FILE" >> .gitignore
  fi
}

need_env() {
  [[ -f "$ENV_FILE" ]] || die "$ENV_FILE não existe. Rode primeiro: scripts/docker.sh up"
}

# ---------- comandos ----------
case "$CMD" in
  up)
    check_standalone
    ensure_env
    DC+=(--env-file "$ENV_FILE")
    log "Base: $(get_var "$ENV_FILE" BASE_IMAGE)"
    log "Buildando a imagem (a primeira vez demora)"
    "${DC[@]}" build
    log "Subindo MongoDB, migração do schema e app"
    "${DC[@]}" up -d
    echo
    log "Pronto: http://localhost:$(get_var "$ENV_FILE" APP_PORT)"
    log "Logs:   scripts/docker.sh logs"
    if [[ "$(get_var "$ENV_FILE" GOOGLE_CLIENT_ID)" == "$PLACEHOLDER" ]]; then
      warn "Login com Google desativado: preencha GOOGLE_CLIENT_ID/SECRET no $ENV_FILE e rode 'up' de novo."
    fi
    ;;
  down)
    need_env
    DC+=(--env-file "$ENV_FILE")
    "${DC[@]}" down
    ;;
  logs)
    need_env
    DC+=(--env-file "$ENV_FILE")
    "${DC[@]}" logs -f app
    ;;
  status)
    need_env
    DC+=(--env-file "$ENV_FILE")
    "${DC[@]}" ps -a
    ;;
  reset)
    need_env
    DC+=(--env-file "$ENV_FILE")
    read -rp "Isso apaga TODOS os dados do MongoDB deste projeto. Continuar? [s/N] " ans
    [[ "$ans" =~ ^[sSyY]$ ]] || { echo "Cancelado."; exit 0; }
    "${DC[@]}" down -v
    ;;
  *)
    warn "Comando desconhecido: $CMD"
    usage
    exit 1
    ;;
esac 