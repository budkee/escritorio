up:
	terraform -chdir=infra init && terraform -chdir=infra apply -auto-approve
new:
	./scripts/novo-projeto.sh $(name) $(image) $(port)
