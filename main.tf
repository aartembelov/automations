terraform {
  required_version = ">= 1.5.0"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
    http = {
      source  = "hashicorp/http"
      version = "~> 3.0"
    }
  }
}

variable "project_id" {
  description = "The GCP Project ID"
  type        = string
}

variable "duck_domain" {
  description = "DuckDNS domain"
  type        = string
}

variable "duck_token" {
  description = "DuckDNS account token"
  type        = string
  sensitive   = true
}

provider "google" {
  project = var.project_id
  region  = "us-east1"
  zone    = "us-east1-b"
}

resource "google_compute_firewall" "fw" {
  name    = "n8n-fw"
  network = "default"

  allow {
    protocol = "tcp"
    ports    = ["22", "80", "443", "5678"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["n8n"]
}

resource "google_compute_instance" "vm" {
  name         = "n8n"
  machine_type = "e2-micro"
  zone         = "us-east1-b"
  tags         = ["n8n"]

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
      type  = "pd-standard"
      size  = 30
    }
  }

  network_interface {
    network = "default"
    access_config {
      // Ephemeral public IP assignment
    }
  }

  metadata_startup_script = <<-EOF
    #!/bin/bash
    set -e
    
    # Configure 1GB Swap securely and persistently
    if [ ! -f /swapfile ]; then
      fallocate -l 1G /swapfile
      chmod 600 /swapfile
      mkswap /swapfile
      swapon /swapfile
      echo "/swapfile none swap sw 0 0" >> /etc/fstab
    fi

    # Update packages and install container runtime
    apt-get update
    apt-get install -y docker.io docker-compose

    # Prepare persistent volume for n8n
    mkdir -p /opt/n8n/n8n-data
    chown -R 1000:1000 /opt/n8n
  EOF
}

data "http" "duckdns" {
  url = "https://www.duckdns.org/update?domains=${var.duck_domain}&token=${var.duck_token}&ip=${google_compute_instance.vm.network_interface[0].access_config[0].nat_ip}"
}