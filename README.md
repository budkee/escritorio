# Escritório

Infraestrutura self-hosted para monitorar containers e subir projetos web com um comando. Tudo é Terraform + Docker, com o Traefik roteando cada projeto para `http://<nome>.localhost`.

## Pré-requisitos

- Docker em execução (`docker ps` sem erro)
- Terraform (`terraform version`)
- `jq` (`sudo apt install jq`)

## Estrutura

```
escritorio/
├── infra/
│   ├── providers.tf
│   ├── main.tf                    # rede, Traefik e ferramentas de gestão
│   ├── variables.tf
│   ├── projects.auto.tfvars.json  # lista de projetos (editado pelos scripts)
│   └── modules/service/main.tf    # módulo reutilizável de container
└── scripts/
    ├── novo-projeto.sh
    └── remover-projeto.sh
```

## Subir a base (uma vez)

```bash
cd infra
terraform init
terraform apply
```

| Serviço   | Endereço                     |
|-----------|------------------------------|
| Traefik   | http://traefik.localhost     |
| Portainer | http://portainer.localhost   |
| Uptime Kuma | http://uptime.localhost    |
| Dozzle    | http://dozzle.localhost      |

## Criar um projeto

Os scripts funcionam de qualquer diretório.

```bash
./scripts/novo-projeto.sh <nome> [imagem] [porta]
```

| Argumento | Padrão        | Descrição                               |
|-----------|---------------|-----------------------------------------|
| `nome`    | (obrigatório) | Vira o endereço `http://<nome>.localhost` |
| `imagem`  | `nginx:alpine`| Imagem Docker (precisa estar num registry) |
| `porta`   | `80`          | Porta em que o app escuta **dentro** do container |

Exemplos:

```bash
# Teste rápido
./scripts/novo-projeto.sh teste traefik/whoami 80

# Projeto real
./scripts/novo-projeto.sh loja-cliente meuuser/loja:1.0 3000
```

Ao terminar, o script imprime o endereço. O container sobe, o Traefik cria a rota sozinho.

### Variáveis de ambiente

O script não recebe variáveis de ambiente. Para adicioná-las, edite `infra/projects.auto.tfvars.json` e rode `terraform -chdir=infra apply`:

```json
{
  "projects": {
    "loja-cliente": {
      "image": "meuuser/loja:1.0",
      "port": 3000,
      "env": ["NODE_ENV=production", "CHAVE=valor"]
    }
  }
}
```

Não coloque senhas nesse arquivo se ele for para o Git.

## Listar projetos

```bash
jq '.projects' infra/projects.auto.tfvars.json
```

## Remover um projeto

```bash
./scripts/remover-projeto.sh <nome>
```

O script confere se o projeto existe, tira a entrada do JSON e aplica. O Terraform destrói apenas aquele container.

**Atenção:** projetos que declaram volumes têm os volumes removidos junto. Faça backup antes se houver dados.

## Problemas comuns

| Sintoma | Causa provável | O que fazer |
|---|---|---|
| `404 page not found` | Rota não existe | Confira em `traefik.localhost` > HTTP > Routers se `<nome>@docker` aparece |
| `502 Bad Gateway` | Porta errada, ou o app escuta só em `127.0.0.1` | Corrija a porta; configure o app para escutar em `0.0.0.0` |
| Navegador não abre `*.localhost` | Resolução de nome | `curl -i -H "Host: <nome>.localhost" http://localhost`; se funcionar, adicione a linha ao `/etc/hosts` |
| Container reiniciando | Erro no app | `docker logs <nome> --tail 50` |
| Erro ao baixar a imagem | Imagem existe só na máquina local | Publique num registry |
| `Não achei a pasta infra/` | Scripts fora da estrutura esperada | Mantenha `scripts/` ao lado de `infra/` |
| `Unsupported block type` / `Argument or block definition required` | Chaves `{}` desbalanceadas em algum `.tf` | `terraform fmt` e `terraform validate` |

## Cuidados

- Os scripts usam `-auto-approve`. Se o `apply` recriar algo além do projeto (Traefik, Portainer, Dozzle), cancele com `Ctrl+C` e rode `terraform -chdir=infra plan` para entender o motivo.
- Não versione `terraform.tfstate*` nem `.terraform/`. Confirme no `.gitignore`.
- Dozzle e Portainer enxergam todos os containers. Ative o login antes de expor o escritório fora da máquina.
- Fixe versões de imagens (evite `latest`) quando o ambiente for para produção.