locals {
  prefixo = "programacao-agenda-${var.ambiente}"
  apis    = ["calendar-json.googleapis.com", "secretmanager.googleapis.com", "iam.googleapis.com"]
  nomes_segredos = toset(["google-client-id", "google-client-secret"])
}

# Habilita a API do Google Agenda e as APIs de apoio
resource "google_project_service" "apis" {
  for_each           = toset(local.apis)
  service            = each.value
  disable_on_destroy = false
}

# Identidade da aplicação (menor privilégio: só lê os próprios segredos)
resource "google_service_account" "aplicacao" {
  account_id   = substr("sa-${local.prefixo}", 0, 30) # limite de 30 caracteres
  display_name = "programacao-agenda (${var.ambiente})"
  depends_on   = [google_project_service.apis]
}

resource "google_secret_manager_secret" "segredos" {
  for_each  = local.nomes_segredos
  secret_id = "${local.prefixo}-${each.key}"
  replication {
    auto {}
  }
  depends_on = [google_project_service.apis]
}

resource "google_secret_manager_secret_version" "client_id" {
  secret      = google_secret_manager_secret.segredos["google-client-id"].id
  secret_data = var.google_client_id
}

resource "google_secret_manager_secret_version" "client_secret" {
  secret      = google_secret_manager_secret.segredos["google-client-secret"].id
  secret_data = var.google_client_secret
}

resource "google_secret_manager_secret_iam_member" "leitura" {
  for_each  = local.nomes_segredos
  secret_id = google_secret_manager_secret.segredos[each.key].id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.aplicacao.email}"
}
