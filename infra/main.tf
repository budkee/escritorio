resource "docker_network" "edge" { name = "edge" }

resource "docker_image" "traefik" { name = "traefik:v3" }

resource "docker_container" "traefik" {
  name    = "traefik"
  image   = docker_image.traefik.image_id
  restart = "unless-stopped"
  command = [
    "--providers.docker=true",
    "--providers.docker.exposedbydefault=false",
    "--providers.docker.network=edge",
    "--entrypoints.web.address=:80",
    "--api.dashboard=true",
  ]
  ports {
    internal = 80
    external = 80
  }
  networks_advanced { name = docker_network.edge.name }
  volumes {
    host_path      = "/var/run/docker.sock"
    container_path = "/var/run/docker.sock"
    read_only      = true
  }
  labels {
    label = "traefik.enable"
    value = "true"
  }
  labels {
    label = "traefik.http.routers.traefik.rule"
    value = "Host(`traefik.${var.domain}`)"
  }
  labels {
    label = "traefik.http.routers.traefik.service"
    value = "api@internal"
  }
}

# ---------- Ferramentas de gestão (todas pelo mesmo módulo) ----------
locals {
  base_services = {
    portainer = { image = "portainer/portainer-ce:latest", port = 9000, group = "Infra",
                  volumes = { data = "/data" } , socket = true, socket_read_only = false }
    uptime    = { image = "louislam/uptime-kuma:1", port = 3001, group = "Infra",
                  volumes = { data = "/app/data" } }
    dozzle    = { image = "amir20/dozzle:latest", port = 8080, group = "Infra", volumes = { data = "/data" }, socket = true  }
  }
}

module "base" {
  source   = "./modules/service"
  for_each = local.base_services

  name    = each.key
  image   = each.value.image
  port    = each.value.port
  group   = each.value.group
  volumes = each.value.volumes
  network = docker_network.edge.name
  domain  = var.domain
  socket  = try(each.value.socket, false)
  socket_read_only = try(each.value.socket_read_only, true)
}

# ---------- Projetos web: um por entrada no mapa ----------
module "projects" {
  source   = "./modules/service"
  for_each = var.projects

  name    = each.key
  image   = each.value.image
  port    = each.value.port
  env     = each.value.env
  network = docker_network.edge.name
  domain  = var.domain
}