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

variable "mode" {
  description = "the mode to use for the cloud-init disk"
  default     = "nat"
}
variable "ssh_public_key" {
  description = "the public key to inject into cloud-init"
  default     = "~/.ssh/0cloudarch.pub"
  sensitive   = true
}

variable "ssh_private_key" {
  description = "the private key to inject into cloud-init for inter-vm ssh"
  default     = "~/.ssh/0cloudarch"
  sensitive   = true
}

variable "vault_id" {
  description = "Optional Vault SSH role name used by the signing test"
  type        = string
  default     = ""
}

variable "vault_address" {
  description = "Vault API address used by Terraform Vault provider"
  type        = string
  default     = "http://127.0.0.1:8200"
}

variable "vault_token" {
  description = "Vault token for Terraform Vault provider"
  type        = string
  default     = ""
  sensitive   = true
}

variable "enable_vault_sign_test" {
  description = "Enable the optional Vault SSH signing data source"
  type        = bool
  default     = false
}

variable "vault_ssh_pub_key" {
  description = "Optional public key used by the Vault SSH signing test"
  type        = string
  default     = ""
}
