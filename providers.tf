terraform {
  required_providers {
    libvirt = {
      source  = "dmacvicar/libvirt"
      version = "0.8.3"
    }
  }
}

# Configure the Libvirt Provider
provider "libvirt" {
  uri = "qemu:///system"
}