
terraform {
  required_version = ">= 1.17.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "4.6.0"
    }
  }
}

provider "docker" {
  host = "npipe:////./pipe/dockerDesktopLinuxEngine"
}

variable "release_image_id" {
  description = "Verified SHA-256 image ID of the qualified CI release."
  type        = string

  validation {
    condition     = can(regex("^sha256:[0-9a-f]{64}$", var.release_image_id))
    error_message = "A valid SHA-256 Docker image ID is required."
  }
}

variable "enable_profiling" {
  description = "Enable Java Flight Recorder for staging diagnostics."
  type        = bool
  default     = false
}

resource "docker_network" "staging" {
  name   = "cen4802-final-staging-net"
  driver = "bridge"
}

resource "docker_container" "staging" {
  name        = "cen4802-final-staging"
  image       = var.release_image_id
  memory      = 768
  memory_swap = 1536
  restart     = "unless-stopped"

  env = var.enable_profiling ? [
    "JAVA_TOOL_OPTIONS=-XX:StartFlightRecording=name=staging,settings=profile,delay=10s,duration=120s,filename=/tmp/staging.jfr"
  ] : []

  networks_advanced {
    name = docker_network.staging.name
  }

  ports {
    internal = 8080
    external = 8088
    ip       = "127.0.0.1"
  }
}

output "application_url" {
  value = "http://localhost:8088"
}

output "release_image_id" {
  value = var.release_image_id
}
