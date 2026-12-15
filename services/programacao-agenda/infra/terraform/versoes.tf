terraform {
  required_version = ">= 1.6.0"
  required_providers {
    google = { source = "hashicorp/google", version = "~> 6.0" }
    docker = { source = "kreuzwerker/docker", version = "~> 3.0" }
  }
  # Estado remoto criptografado (recomendado: o estado contém os segredos).
  # Crie o bucket antes e descomente:
  # backend "gcs" {
  #   bucket = "programacao-agenda-estado-terraform"
  #   prefix = "terraform/estado"
  # }
}

provider "google" {
  project = var.id_projeto_gcp
  region  = var.regiao
}

provider "docker" {}
