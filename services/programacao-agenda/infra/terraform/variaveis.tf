variable "id_projeto_gcp" {
  description = "ID do projeto no Google Cloud onde a API do Google Agenda será habilitada."
  type        = string
}

variable "regiao" {
  type    = string
  default = "southamerica-east1"
}

variable "ambiente" {
  type    = string
  default = "dev"
  validation {
    condition     = contains(["dev", "homologacao", "producao"], var.ambiente)
    error_message = "Use dev, homologacao ou producao."
  }
}

variable "google_client_id" {
  description = "ID do cliente OAuth (criado manualmente no console do Google)."
  type        = string
  sensitive   = true
}

variable "google_client_secret" {
  description = "Segredo do cliente OAuth."
  type        = string
  sensitive   = true
}

variable "porta_frontend" {
  type    = number
  default = 8080
}

variable "tamanho_maximo_mb" {
  type    = number
  default = 5
}
