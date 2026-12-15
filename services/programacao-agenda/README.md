# programacao-agenda

Plataforma para criar agendas e eventos sincronizados com o Google Agenda.

## Como rodar
```bash
cp .env.exemplo .env
docker compose up --build
```
- Aplicação: http://localhost:8080
- Swagger (documentação da API): http://localhost:8080/documentacao/

## Arquitetura (fase 1)
`frontend (nginx + gateway)` → `servico-importacao (FastAPI)`

Próximos serviços: `servico-autenticacao` (OAuth Google), `servico-agenda` (Google Calendar API), `servico-eventos` (banco + sincronização).

## Práticas DevSecOps já aplicadas
- Containers não-root, sistema de arquivos somente leitura, `no-new-privileges`.
- Serviço de importação em rede interna (não exposto ao host).
- Validação de tipo/tamanho do arquivo, escape de saída (anti-XSS), cabeçalhos de segurança e CSP.
- Segredos só via `.env` (ignorado no git).
- Pipeline com SAST (bandit), SCA (pip-audit) e scan de imagem (Trivy).

## Infraestrutura com Terraform (`infra/terraform`)
Replica o modelo do docker-compose (redes pública/interna, containers sem privilégios) e provisiona a base Google:
APIs (Calendar, Secret Manager), conta de serviço com menor privilégio e segredos OAuth no Secret Manager.
```bash
cd infra/terraform
cp terraform.tfvars.exemplo terraform.tfvars   # preencha
terraform init && terraform plan && terraform apply
```
O cliente OAuth web e a tela de consentimento são criados manualmente (veja a saída `passos_manuais`).

## Modelos de planilha aceitos (.csv ou .xlsx, detectados automaticamente)
- **programacao**: uma atividade por linha (`Título da atividade`, `Data`, `Início`, `Término (previsão)`, `Local`...). Aceita `TODOS` e `23, 24 e 25`.
- **cronograma**: blocos por data (`MES / DATA`, `METAS GERAIS`, `TAREFAS`, `HORÁRIOS`...). Data e meta valem até o próximo bloco.

## Formato da planilha (modelo genérico antigo)
Colunas: `título`, `data` (DD/MM/AAAA), `início` (HH:MM), `fim`, `descrição`, `local`, `convidados` (e-mails separados por vírgula).
