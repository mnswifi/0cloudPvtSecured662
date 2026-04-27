output "servers_ips" {
  value = {
    for name, vm in local.vms :
    name => { for nic in vm.interfaces : nic.network => nic.ip }
  }
}

output "service_endpoints" {
  value = {
    bastion_ssh    = "ssh ubuntu@192.168.10.2"
    web_http       = "http://192.168.12.2"
    management_ssh = "ssh ubuntu@192.168.14.2"
    app_internal   = "192.168.15.2:3000"
    db_internal    = "192.168.16.2:3306"
  }
}
