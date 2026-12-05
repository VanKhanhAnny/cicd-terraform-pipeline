terraform {
  # Fixed state location so CI runs and manual applies share one state.
  backend "local" {
    path = "C:/terraform-state/cicd-terraform-pipeline/terraform.tfstate"
  }

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

# Talks to the local Docker Desktop daemon (default host).
provider "docker" {}

variable "app_image" {
  description = "Tag of the locally built application image"
  type        = string
  default     = "cicd-demo-app:local"
}

variable "proxy_port" {
  description = "Host port exposed by the nginx reverse proxy"
  type        = number
  default     = 8080
}

# Private network so the proxy can reach the app by container name.
resource "docker_network" "app_net" {
  name = "cicd-demo-net"
}

resource "docker_image" "nginx" {
  name = "nginx:1.27-alpine"
}

# Container 1: the Node web server (image is built by the CI pipeline).
resource "docker_container" "app" {
  name  = "cicd-demo-app"
  image = var.app_image

  networks_advanced {
    name = docker_network.app_net.name
  }
}

# Container 2: nginx reverse proxy, the only container exposed to the host.
resource "docker_container" "proxy" {
  name  = "cicd-demo-proxy"
  image = docker_image.nginx.image_id

  networks_advanced {
    name = docker_network.app_net.name
  }

  ports {
    internal = 80
    external = var.proxy_port
  }

  upload {
    file = "/etc/nginx/conf.d/default.conf"
    content = <<-EOF
      server {
        listen 80;
        location / {
          proxy_pass http://${docker_container.app.name}:3000;
          proxy_set_header Host $host;
        }
      }
    EOF
  }
}

output "app_url" {
  value = "http://localhost:${var.proxy_port}"
}
