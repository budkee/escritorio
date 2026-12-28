# 2_escritorio — Escritório de Automação e Infra Self-Hosted

> Infraestrutura self-hosted em Terraform + Docker (Traefik, Portainer, Uptime Kuma e Dozzle) para publicar projetos web em `<nome>.localhost`, reunindo também serviços de automação (n8n, otimização de imagens, transcrição, financeiro, ETL, LLM e links).

**Status:** `ativo` (vários serviços em desenvolvimento/integração; scripts auxiliares com pendência de path) · **Domínio/cliente:** operações pessoais e clientes (automação, finanças, acessibilidade, e-commerce) · **Herança:** mãe `Desenvolvimento` → `0_hub`

## O que é / Para que serve

O `escritorio` (`git@github.com:budkee/escritorio.git`) é a camada de infraestrutura e serviços de automação do ecossistema:

1. **Base self-hosted (`infra/`)**: provisiona via Terraform (provider Docker) a rede `edge`, o proxy reverso **Traefik v3** e as ferramentas de gestão **Portainer**, **Uptime Kuma** e **Dozzle**. Cada projeto web registrado em `infra/projects.auto.tfvars.json` vira um container com rota automática `http://<nome>.localhost`.
2. **Catálogo de serviços (`services/`)**: scripts Python, stacks com Docker Compose (n8n + otimizador de imagens, agendamento/importação, JupyterLab/Python Lab, LibreLinks) e APIs/integrações (controle financeiro, transcrição GCP, extração de conteúdo/ETL, acessibilidade e base de conhecimento LLM).

> Outros remotes configurados localmente: `heroku` (`controle-financeiro-24`, legado do app de controle financeiro). O remote principal é `origin` (`budkee/escritorio`).

## Features e status

- [x] Base Terraform em `infra/` com rede `edge`, Traefik v3 e módulo reutilizável `infra/modules/service` (labels de roteamento por `Host`, env vars, socket Docker opcional e volumes para serviços base)
- [x] Serviços de base gerenciados pelo módulo Terraform: Portainer (`portainer.localhost`), Uptime Kuma (`uptime.localhost`), Dozzle (`dozzle.localhost`) e dashboard do Traefik (`traefik.localhost`)
- [x] Stack **LibreLinks** em Docker Compose (`services/librelinks/`): Next.js + MongoDB 7 + job único `migrate` (`prisma db push`), adaptada localmente com `Dockerfile`/`compose.yml` (código-fonte versionado direto neste repo)
- [x] Stack **Otimizador de Imagens + n8n + Postgres + pgAdmin** em Docker Compose (`services/otimizador_imagens/`) com workflow do n8n exportado (`otimizador de imagens.json`) e `image-optimizer` próprio (`image-optimizer/Dockerfile`)
- [x] Stack **Programação/Agenda (importação)** em Docker Compose (`services/programacao-agenda/`): frontend (`8080`) e `servico-importacao` (rede interna `internal: true`)
- [x] Stack **Python Lab (JupyterLab + Postgres 15)** em Docker Compose (`services/python_lab/`) com scripts de criação de bancos em `init-scripts/`
- [x] **Primogenito LLM** (`services/llm/primogenito_llm/`): base de conhecimento em Obsidian (`knowledge-base/`) e scripts de LLM (código versionado; PDFs de aulas/livros mantidos apenas localmente)
- [x] Script Python de transcrição/legendas (`services/acessibilidade/transcricao_legenda.py`) e ETL de extração de conteúdo web (`services/extracao_conteudo/extrai_conteudo.py` — BeautifulSoup4 + html2text em `requirements.txt`)
- [x] App de **controle financeiro** (`services/controle_financeiro/app.py`, `Procfile` e `requirements.txt`, histórico Heroku)
- [~] **Scripts auxiliares `novo-projeto.sh` / `remover-projeto.sh` fora do path esperado** (bug conhecido):
  - Hoje estão em `infra/scripts/`, mas procuram a pasta `infra/` em `$SCRIPT_DIR` ou `$SCRIPT_DIR/../` (esperam estar na raiz do repo ou em `scripts/`). Rodados de `infra/scripts/`, eles saem com `Não achei a pasta infra/ perto de ...`.
  - O alvo `make new name=... image=... port=...` do `Makefile` chama `./scripts/novo-projeto.sh`, que também não existe na raiz.
  - **Funciona normalmente** o fluxo direto por Terraform (`infra/projects.auto.tfvars.json` + `terraform -chdir=infra apply`), detalhado abaixo.
- [~] `requirements.txt` raiz contém linhas duplicadas de pacotes Python (pip tolera, mas convém deduplicar)
- [ ] Sem `Dockerfile`/`compose.yml` próprios para: `controle_financeiro` (roda via Python/Heroku `Procfile`), `acessibilidade` (script Python), `extracao_conteudo` (script Python) e `llm/primogenito_llm` (base/scripts Python locais). O serviço `transcribe_gcp` tem `Dockerfile` (sem `compose.yml`)
- [ ] Itens de `todos.md`: legendas/alt text personalizáveis, transcrição consolidada, atualização mensal da planilha de gastos, renomear arquivos/gerar código de barras/SKU/SEO no e-commerce e tradução PT↔ES

## Stack

- **Infra**: Terraform (`hashicorp/docker`), Docker Engine, Traefik v3, Portainer CE, Uptime Kuma 1, Dozzle; `jq` e Bash nos scripts auxiliares.
- **Serviços**: Python 3 (`pyenv`/`venv` via scripts `*setup*.sh`, `requirements.txt`, Flask/Gunicorn em `transcribe_gcp`), n8n, Node.js 20 / Next.js / Prisma / MongoDB (`librelinks`), PostgreSQL 15/16 e pgAdmin, Nginx, JupyterLab, Google Cloud Speech/Storage (`transcribe_gcp`).

## Como instalar e executar (Docker)

O escritório tem **dois níveis** de execução: a **base Terraform** (sobe Traefik e ferramentas de monitoramento) e os **serviços Docker Compose independentes** em `services/*` (que podem ser subidos isoladamente com `docker compose`, sem passar pelo Terraform).

### Pré-requisitos

- Docker em execução (`docker ps` sem erro) e Docker Compose v2.
- Para a base Terraform: **Terraform** (`terraform version`) e **`jq`** (para os scripts auxiliares e consultas ao `projects.auto.tfvars.json`).
- Nunca versionar `.env`, `credentials.json` nem `terraform.tfstate*` — já protegidos pelo `.gitignore`.

### A. Base Terraform (Traefik + gestão) — `infra/`

1. Suba a base uma vez (equivale ao alvo `make up` do `Makefile`):

```sh
make up
# ou manualmente:
terraform -chdir=infra init
terraform -chdir=infra apply
```

Por padrão `var.domain` é `"localhost"`, então os endereços criados são:

| Serviço | Endereço (via Traefik na porta 80) | Porta interna do container |
|---|---|---|
| Traefik (dashboard/API `api@internal`) | http://traefik.localhost | `80` (entrypoint `web`, publicado `80:80` no host) |
| Portainer | http://portainer.localhost | `9000` |
| Uptime Kuma | http://uptime.localhost | `3001` |
| Dozzle | http://dozzle.localhost | `8080` |

2. **Criar ou atualizar um projeto** (método que funciona hoje — o `projects.auto.tfvars.json` já existe com `{"projects": {}}`):

Edite `infra/projects.auto.tfvars.json` (schema de `variables.tf`: `image` obrigatório, `port` opcional padrão `80`, `env` opcional lista de strings):

```json
{
  "projects": {
    "loja-cliente": {
      "image": "meuuser/loja:1.0",
      "port": 3000,
      "env": ["NODE_ENV=production"]
    }
  }
}
```

Aplique:

```sh
terraform -chdir=infra apply
# depois confira: jq '.projects' infra/projects.auto.tfvars.json
```

> **Variáveis e segredos**: não coloque senhas em `infra/projects.auto.tfvars.json` (ele é versionado). Prefira serviços com `env_file` ou variáveis de ambiente locais nos `compose.yml` para segredos.
> **Volumes em projetos**: o módulo `projects` do `variables.tf` aceita apenas `image`, `port` e `env` (não há `volumes` no objeto de `projects`). Se o app precisa de volume persistente próprio, prefira subi-lo pelo seu `compose.yml` ou conectá-lo à rede `edge` com labels Traefik.

3. **Remover um projeto** (método direto enquanto `remover-projeto.sh` está com o bug de path): apague a chave correspondente em `infra/projects.auto.tfvars.json` e rode `terraform -chdir=infra apply`. O Terraform remove apenas o container daquele projeto.

4. **Derrubar toda a base Terraform** (para containers recém-criados pelo Terraform):

```sh
terraform -chdir=infra plan     # revise o que será destruído antes
terraform -chdir=infra destroy
```

> Os scripts `infra/scripts/novo-projeto.sh <nome> [imagem] [porta]` e `infra/scripts/remover-projeto.sh <nome>` usam `terraform apply -auto-approve`, mas **estão temporariamente quebrados pelo path** (ver **Features e status**). Evite executá-los até a correção.

### B. Serviços Docker Compose independentes (`services/`)

Cada stack roda no seu próprio diretório (`cd` para a pasta antes de `docker compose ...`, pois os `env_file` são relativos ao compose).

| Serviço | Pasta | Como preparar variáveis | Comando | Portas publicadas no host |
|---|---|---|---|---|
| **LibreLinks** | `services/librelinks` | `cp .env.example .env.docker` e preencher `DATABASE_URL` (MongoDB), `BETTER_AUTH_SECRET` (`openssl rand -base64 32`), `BETTER_AUTH_URL`, e opcionalmente `GOOGLE_CLIENT_ID`/`GOOGLE_CLIENT_SECRET`. Compose usa `env_file: .env.docker` (`APP_PORT` tem default `3000`). | `docker compose up -d --build` | `3000` (ou `${APP_PORT}`) → app |
| **Otimizador de imagens + n8n** | `services/otimizador_imagens` | Já possui `.env.example` (`cp .env.example .env` se ainda não tiver `.env`): configure `POSTGRES_*`, `PGADMIN_DEFAULT_*`, `DB_*`, `WEBHOOK_URL` etc. | `docker compose up -d --build` | n8n em `5679` (`5679:5678`); pgAdmin em `127.0.0.1:5051` (`5051:80`). `image-optimizer` e `nginx` não publicam porta no host (rede interna `rede`) |
| **Programação / Agenda** | `services/programacao-agenda` | O modelo chama-se **`.env.exemplo`** (sem o `le` final): `cp .env.exemplo .env` e ajuste. O `servico-importacao` lê `.env` (`env_file: .env`). | `docker compose up -d --build` | frontend em `8080` (`8080:8080`) |
| **Python Lab (JupyterLab)** | `services/python_lab` | Não há `.env.example` versionado. Crie `.env` com `JUPYTER_TOKEN`, `DB_USER`, `DB_PASSWORD`, `DB_HOST=postgres`, `DB_PORT=5432`, `LOGS_DB_NAME`, `NOTEBOOKS_DB_NAME` (opcionais `JUPYTER_PORT`, `DB_PORT` de host têm defaults). | `docker compose up -d --build` | JupyterLab em `8888` (`${JUPYTER_PORT:-8888}:8888`); Postgres publicado em `${DB_PORT:-5432}:5432` |

Para parar e limpar uma stack de serviço (sempre dentro da pasta dela):

```sh
docker compose down          # para containers, preserva volumes (dados do banco)
docker compose down -v       # CUIDADO: apaga também volumes/dados persistidos
```

### C. Serviços Python nativos e Dockerfile avulso (sem Compose)

- **Controle financeiro** (`services/controle_financeiro/`): app Python com `Procfile` (`web: ...` para deploy tipo Heroku) e `requirements.txt` próprios. Rode em `venv` local conforme `venv_setup.sh`/`runtime.txt`. Sem Dockerfile.
- **Acessibilidade** (`services/acessibilidade/transcricao_legenda.py`) e **Extração de conteúdo** (`services/extracao_conteudo/extrai_conteudo.py`): scripts Python executados localmente em ambiente virtual (o `requirements.txt` da raiz cobre extração de conteúdo: `requests`, `beautifulsoup4`, `html2text`). Não usam Docker.
- **Transcribe GCP** (`services/transcribe_gcp/`): possui `Dockerfile` (`EXPOSE 5001`, `CMD gunicorn --bind 0.0.0.0:5001 app:app`) e não possui `compose.yml`. Exige `credentials.json` da conta de serviço GCP (presente localmente e ignorado pelo Git). Consulte `services/transcribe_gcp/README.md` para credenciais, variáveis e mount correto antes de rodar `docker build` / `docker run -p 5001:5001`. Sem auth extra no Flask — não exponha na internet pública sem proteção.

## Estrutura do repo

```text
2_escritorio/
├── infra/                         # infraestrutura Terraform (base self-hosted)
│   ├── providers.tf, main.tf, variables.tf
│   ├── projects.auto.tfvars.json  # mapa de projetos ({"projects": {...}}) lido pelo módulo projects
│   ├── modules/service/main.tf    # módulo de container Docker + labels Traefik
│   ├── scripts/                   # novo-projeto.sh, remover-projeto.sh (com bug de path atual) + setups de VM/Python/nginx/Tailscale
│   └── terraform.tfstate*         # estado local (IGNORADO pelo Git — não versionar)
├── services/                      # catálogo de serviços e stacks
│   ├── librelinks/                # [código versionado] Next.js + Prisma + Mongo (compose.yml + Dockerfile)
│   ├── otimizador_imagens/        # [código versionado] n8n + Postgres + pgAdmin + image-optimizer (compose.yml)
│   ├── programacao-agenda/        # frontend + servico-importacao (compose.yml, .env.exemplo)
│   ├── python_lab/                # JupyterLab + Postgres 15 (compose.yml + Dockerfile)
│   ├── transcribe_gcp/            # Flask/Gunicorn de transcrição GCP (Dockerfile, sem compose)
│   ├── controle_financeiro/       # app.py Flask/Python + Procfile Heroku (sem Docker)
│   ├── acessibilidade/            # transcricao_legenda.py (sem Docker)
│   ├── extracao_conteudo/         # extrai_conteudo.py + subpasta ecommerce (sem Docker)
│   ├── llm/primogenito_llm/       # base de conhecimento Obsidian + código LLM (PDFs raw/ apenas locais)
│   └── addon-registry.md          # catálogo/notas adicionais de addons
├── llm/primogenito_llm/           # diretório local apenas com subpastas vazias (não rastreado pelo Git)
├── em-manutencao/                 # artes/banners de aviso de manutenção (1920x1080)
├── requirements.txt               # dependências Python de scripts (requests, bs4, html2text etc.)
├── Makefile                       # alvo up (terraform init/apply em infra/) e new (quebrado: path scripts/)
├── pyenv_virtualenv_setup.sh      # bootstrap de pyenv/virtualenv
├── LGBTQIAPN_Defendendo_Direitos_2026.md  # documento de contexto e direitos LGBTQIAPN+
├── todos.md                       # backlog funcional (acessibilidade, financeiro, ecommerce, tradução)
└── README.md
```

## Problemas comuns (base Terraform / Traefik)

| Sintoma | Causa provável | O que fazer |
|---|---|---|
| `404 page not found` | Rota não existe no Traefik | Abra http://traefik.localhost → **HTTP > Routers** e confira se `<nome>@docker` aparece |
| `502 Bad Gateway` | Porta errada no `projects.auto.tfvars.json`, ou app escutando só em `127.0.0.1` | Corrija `port` (porta **interna** do container) e configure o app para escutar em `0.0.0.0` |
| Navegador não abre `*.localhost` | Resolução de nome do sistema | Teste `curl -i -H "Host: <nome>.localhost" http://localhost`; se funcionar, adicione `127.0.0.1 <nome>.localhost` ao `/etc/hosts` |
| Container reiniciando | Erro de aplicação | `docker logs <nome> --tail 50` |
| Erro ao baixar a imagem | Imagem existe só localmente e não num registry | Publique a imagem num registry ou suba via `compose.yml` com `build:` |
| `Unsupported block type` / `Argument or block definition required` | Sintaxe `.tf` ou JSON inválido | `terraform fmt` e `terraform -chdir=infra validate`; valide o JSON com `jq . infra/projects.auto.tfvars.json` |

## Cuidados de segurança e operação

- Os scripts auxiliares usam `-auto-approve`. Se for rodar `apply` manual, prefira revisar com `terraform -chdir=infra plan` antes — se recriar a base (Traefik/Portainer/Dozzle), cancele com `Ctrl+C`.
- **Segredos locais presentes no disco, protegidos pelo `.gitignore`**: `.env`, `.env.docker`, `services/transcribe_gcp/credentials.json`, `credentials_OAuth2.json` e `terraform.tfstate*` (tanto na raiz quanto em `infra/`). Mantenha-os fora de qualquer commit (`git status --ignored` ajuda a auditar).
- PDFs de aulas/livros em `services/llm/primogenito_llm/knowledge-base/raw/` ficam **apenas na máquina local** (ignorados via `.gitignore`), evitando redistribuição de material protegido e arquivos grandes em repo público.
- Portainer e Dozzle enxergam os containers do host via socket Docker. **Ative autenticação forte** antes de expor qualquer rota fora de `localhost` (especialmente em VPS; `infra/scripts/` também contém scripts antigos de Nginx/Tailscale para publicação remota).
- Quando o ambiente for de produção, fixe versões de imagens (`latest` está presente hoje em vários serviços da base e do hub).
