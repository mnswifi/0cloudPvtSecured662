terraform {
  required_providers {
    libvirt = {
      source  = "dmacvicar/libvirt"
      version = "0.8.3"
    }
    vault = {
      source  = "hashicorp/vault"
      version = "5.3.0"
    }
  }
}

# Configure the Libvirt Provider
provider "libvirt" {
  uri = "qemu:///system"
}

provider "vault" {
  address = var.vault_address
  token   = var.vault_token
}