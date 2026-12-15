variable "docker_host" { default = "unix:///var/run/docker.sock" }
variable "domain"      { default = "localhost" }

variable "projects" {
  type = map(object({
    image = string
    port  = optional(number, 80)
    env   = optional(list(string), [])
  }))
  default = {}
}
