# Mesmo modelo do docker-compose.yml: duas redes, containers sem privilégios e somente leitura.
locals {
  raiz_servico = "${path.module}/../../servicos/importacao"
  raiz_front   = "${path.module}/../../frontend"
}

resource "docker_network" "publica" {
  name = "${local.prefixo}-publica"
}

resource "docker_network" "interna" {
  name     = "${local.prefixo}-interna"
  internal = true # sem saída para a internet nem acesso do host
}

resource "docker_image" "importacao" {
  name = "${local.prefixo}/servico-importacao:latest"
  build {
    context = local.raiz_servico
  }
  triggers = {
    fonte = sha1(join("", [for f in fileset(local.raiz_servico, "**") : filesha1("${local.raiz_servico}/${f}")]))
  }
}

resource "docker_image" "frontend" {
  name = "${local.prefixo}/frontend:latest"
  build {
    context = local.raiz_front
  }
  triggers = {
    fonte = sha1(join("", [for f in fileset(local.raiz_front, "**") : filesha1("${local.raiz_front}/${f}")]))
  }
}

resource "docker_container" "servico_importacao" {
  name          = "${local.prefixo}-servico-importacao"
  image         = docker_image.importacao.image_id
  restart       = "unless-stopped"
  read_only     = true
  security_opts = ["no-new-privileges:true"]
  tmpfs         = { "/tmp" = "" }
  env           = ["TAMANHO_MAXIMO_MB=${var.tamanho_maximo_mb}"]

  capabilities {
    drop = ["ALL"]
  }

  networks_advanced {
    name    = docker_network.interna.name
    aliases = ["servico-importacao"] # nome usado pelo proxy do nginx
  }

  healthcheck {
    test     = ["CMD", "python", "-c", "import urllib.request as u; u.urlopen('http://localhost:8000/saude')"]
    interval = "15s"
    timeout  = "3s"
    retries  = 3
  }
}

resource "docker_container" "frontend" {
  name          = "${local.prefixo}-frontend"
  image         = docker_image.frontend.image_id
  restart       = "unless-stopped"
  read_only     = true
  security_opts = ["no-new-privileges:true"]
  tmpfs         = { "/tmp" = "", "/var/cache/nginx" = "", "/var/run" = "" }

  capabilities {
    drop = ["ALL"]
  }

  ports {
    internal = 8080
    external = var.porta_frontend
  }

  networks_advanced {
    name = docker_network.publica.name
  }
  networks_advanced {
    name = docker_network.interna.name
  }

  depends_on = [docker_container.servico_importacao]
}
