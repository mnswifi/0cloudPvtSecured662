variable "libvirt_disk_path" {
  description = "Path for libvirt pool"
  default     = "/var/lib/libvirt/0cloudarch"
}

variable "ubuntu_image_url" {
  description = "URL for the Ubuntu cloud image"
  #   default     = "https://cloud-images.ubuntu.com/noble/current/noble-server-cloudimg-amd64.img"
  default = "/var/lib/libvirt/images/focal-server-cloudimg-amd64.img"
}

# variable "vm_hostname" {
#   description = "vm hostname"
#   default     = "app-server"
# }

# variable "ssh_username" {
#   description = "the ssh user to use"
#   default     = "ubuntu"
# }

# variable "ssh_private_key" {
#   description = "the private key to use"
#   default     = "~/.ssh/appserver"
# }

variable "ssh_public_key" {
  description = "the public key to inject into cloud-init"
  default     = "~/.ssh/0cloudarch.pub"
  sensitive   = true
}
