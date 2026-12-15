# Publicar projetos no registry

Como transformar um projeto em imagem, enviá-la a um registry e subi-la no escritório com `novo-projeto.sh`.

Fluxo completo:

```
Dockerfile → docker build → docker push → ./scripts/novo-projeto.sh
```

## 1. Escolha o registry

| Registry | Quando usar | Nome da imagem |
|---|---|---|
| **Docker Hub** | Padrão, simples, 1 repositório privado no plano gratuito | `usuario/projeto:tag` |
| **GitHub Container Registry (GHCR)** | Código já está no GitHub, pacotes privados ilimitados para uso pessoal | `ghcr.io/usuario/projeto:tag` |

Confira os limites de cada plano nos sites oficiais, porque eles mudam.

Os exemplos abaixo usam variáveis para você trocar uma vez só:

```bash
export IMG=ghcr.io/meuusuario/loja-cliente   # ou: meuusuario/loja-cliente (Docker Hub)
export TAG=1.0.0
```

> No GHCR, o nome da imagem precisa estar **em minúsculas**.

## 2. Login

Use um token de acesso em vez da senha da conta, e passe-o por `stdin` para ele não ficar no histórico do shell.

**Docker Hub:** gere um token em *Account Settings > Personal access tokens*.

```bash
echo "$TOKEN" | docker login -u meuusuario --password-stdin
```

**GHCR:** gere um *Personal access token (classic)* com a permissão `write:packages`.

```bash
echo "$GITHUB_TOKEN" | docker login ghcr.io -u meuusuario --password-stdin
```

## 3. Build

Na pasta do projeto (onde está o `Dockerfile`):

```bash
docker build -t $IMG:$TAG .
```

### Arquitetura: atenção se você usa Mac com chip Apple

Se a sua máquina é ARM (Apple Silicon) e a VPS é `amd64`, uma imagem feita com o `build` simples **não roda na VPS** (erro `exec format error`). Gere para as duas:

```bash
docker buildx build --platform linux/amd64,linux/arm64 -t $IMG:$TAG --push .
```

O `--push` envia direto no fim do build, então o passo 4 já está feito. Para saber a arquitetura da sua máquina: `uname -m` (`arm64` = ARM, `x86_64` = amd64).

## 4. Tag e push

```bash
docker push $IMG:$TAG

# Opcional: marcar também como latest
docker tag  $IMG:$TAG $IMG:latest
docker push $IMG:latest
```

Prefira **versões fixas** (`1.0.0`) ao subir projetos no escritório. Com `latest`, o Terraform não percebe quando a imagem mudou e não recria o container.

## 5. Subir no escritório

```bash
./scripts/novo-projeto.sh loja-cliente $IMG:$TAG 3000
```

O terceiro argumento é a porta em que o app escuta **dentro** do container. Resultado: `http://loja-cliente.localhost`.

## Atualizar um projeto (nova versão)

1. Gere e envie a nova tag:
   ```bash
   export TAG=1.0.1
   docker build -t $IMG:$TAG . && docker push $IMG:$TAG
   ```
2. Troque a imagem em `infra/projects.auto.tfvars.json`:
   ```json
   "loja-cliente": { "image": "ghcr.io/meuusuario/loja-cliente:1.0.1", "port": 3000 }
   ```
3. Aplique:
   ```bash
   terraform -chdir=infra apply
   ```

O Terraform recria só aquele container.

## Imagens privadas

Se o repositório for privado, o Docker precisa estar autenticado **na máquina onde o container sobe**. Rode o `docker login` do passo 2 nessa máquina (local e, depois, na VPS).

O Terraform usa o Docker local para baixar a imagem. Se mesmo logado o `pull` falhar com `unauthorized`, o módulo precisará de credenciais explícitas (`registry_auth` no provider). Me avise que isso é uma extensão pequena do módulo.

No GHCR, novos pacotes são criados como **privados**. Para torná-los públicos: página do pacote > *Package settings* > *Change visibility*.

## Registry próprio (opcional)

Para guardar imagens na própria máquina, sem depender de serviço externo, dá para rodar o `registry:2` como mais um serviço do escritório. Isso fica para uma etapa futura, porque exige decidir sobre HTTPS e autenticação, e na VPS ele se torna alvo de acesso externo.

## Checklist antes de publicar

- [ ] `.dockerignore` existe e exclui `.git`, `node_modules`, `.env` e arquivos de segredo
- [ ] Nenhuma senha ou chave dentro da imagem (use `env` no JSON ou variáveis de ambiente em runtime)
- [ ] O app escuta em `0.0.0.0`, não em `127.0.0.1`
- [ ] A porta do `EXPOSE` no Dockerfile é a mesma passada ao `novo-projeto.sh`
- [ ] Imagem com tag de versão, não só `latest`

## Problemas comuns

| Sintoma | Causa | O que fazer |
|---|---|---|
| `denied: requested access to the resource is denied` no push | Não logado, ou nome da imagem não bate com seu usuário | `docker login` e confira o prefixo (`usuario/` ou `ghcr.io/usuario/`) |
| `unauthorized` no pull pelo Terraform | Imagem privada e Docker sem login | `docker login` na máquina, ou `registry_auth` no módulo |
| `exec format error` nos logs do container | Imagem de outra arquitetura | Refaça o build com `buildx --platform` |
| `manifest unknown` / `not found` | Tag não existe no registry | `docker images` e confira o nome e a tag enviados |
| Container não atualiza após novo push | Tag reutilizada (`latest`) | Use uma tag nova e altere o JSON |