terraform {
  required_providers {
    docker = {
      source = "kreuzwerker/docker"
    }
  }
}

variable "name"    { type = string }
variable "image"   { type = string }
variable "network" { type = string }
variable "domain"  { type = string }
variable "port"    { default = 80 }
variable "env"     { default = [] }
variable "volumes" { default = {} }          # { nome = "/caminho/no/container" }
variable "group"   { default = "Projetos" }  # grupo no painel Homepage
variable "extra_labels" { default = {} }
variable "socket" {
  type    = bool
  default = false
}
variable "socket_read_only" {
  type    = bool
  default = true
}

resource "docker_image" "this" { name = var.image }

resource "docker_volume" "this" {
  for_each = var.volumes
  name     = "${var.name}_${each.key}"
}

resource "docker_container" "this" {
  name    = var.name
  image   = docker_image.this.image_id
  restart = "unless-stopped"
  env     = var.env

  networks_advanced { name = var.network }

   # volumes nomeados (dados persistentes)
  dynamic "volumes" {
    for_each = var.volumes
    content {
      volume_name    = docker_volume.this[volumes.key].name
      container_path = volumes.value
    }
  }

  # socket do Docker (só para quem precisa)
  dynamic "volumes" {
    for_each = var.socket ? [1] : []
    content {
      host_path      = "/var/run/docker.sock"
      container_path = "/var/run/docker.sock"
      read_only      = var.socket_read_only
    }
  }


  dynamic "labels" {
    for_each = merge({
      "traefik.enable"                                              = "true"
      "traefik.http.routers.${var.name}.rule"                       = "Host(`${var.name}.${var.domain}`)"
      "traefik.http.routers.${var.name}.entrypoints"                = "web"
      "traefik.http.services.${var.name}.loadbalancer.server.port"  = tostring(var.port)
      "homepage.group"                                              = var.group
      "homepage.name"                                               = var.name
      "homepage.href"                                               = "http://${var.name}.${var.domain}"
    }, var.extra_labels)
    content {
      label = labels.key
      value = labels.value
    }
  }
}