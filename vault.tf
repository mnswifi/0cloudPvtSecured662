data "vault_ssh_secret_backend_sign" "test" {
  count            = var.enable_vault_sign_test ? 1 : 0
  path             = "ssh"
  public_key       = var.vault_ssh_pub_key
  name             = var.vault_id
  valid_principals = "my-user"
}