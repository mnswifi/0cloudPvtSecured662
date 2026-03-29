output "servers_ips" {
  value = {
    for name, vm in local.vms :
    name => vm.ip
  }
}

output "servers_urls" {
  value = {
    for name, vm in local.vms :
    name => "http://${vm.ip}"
  }
}
