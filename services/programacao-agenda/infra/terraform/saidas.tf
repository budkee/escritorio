output "url_aplicacao" {
  value = "http://localhost:${var.porta_frontend}"
}

output "url_swagger" {
  value = "http://localhost:${var.porta_frontend}/documentacao/"
}

output "conta_de_servico" {
  value = google_service_account.aplicacao.email
}

output "segredos" {
  value = { for k, s in google_secret_manager_secret.segredos : k => s.secret_id }
}

output "passos_manuais" {
  description = "O Terraform não cria clientes OAuth web nem a tela de consentimento."
  value       = <<-EOT
    1. Console Google Cloud > APIs e serviços > Tela de consentimento OAuth (escopo: https://www.googleapis.com/auth/calendar).
    2. Credenciais > Criar ID do cliente OAuth (aplicativo da Web).
    3. URI de redirecionamento autorizado: http://localhost:${var.porta_frontend}/api/autenticacao/retorno
    4. Informe o ID e o segredo em terraform.tfvars e execute terraform apply.
  EOT
}
