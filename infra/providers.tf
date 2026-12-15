terraform {
  required_providers {
    docker = { source = "kreuzwerker/docker", version = "~> 3.0" }
  }
}

provider "docker" {
  host = var.docker_host # Podman rootless: unix:///run/user/1000/podman/podman.sock
}