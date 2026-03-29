########################
# Disk Pool
########################

resource "libvirt_pool" "cloudarch_pool" {
  name = "0cloud-pool"
  type = "dir"
  target {
    path = var.libvirt_disk_path
  }
}

########################
# VM DISK - BASE IMAGE
########################

resource "libvirt_volume" "ubuntu_base" {
  name   = "ubuntu-base"
  pool   = libvirt_pool.cloudarch_pool.name
  source = var.ubuntu_image_url
  format = "qcow2"
}

########################
# VM DISK - PER VM OVERLAY
########################

resource "libvirt_volume" "vm_disks" {
  for_each = local.vms

  name           = "${each.key}.qcow2"
  base_volume_id = libvirt_volume.ubuntu_base.id
  pool           = libvirt_pool.cloudarch_pool.name
  size           = each.value.disk_size * 1024 * 1024 * 1024
}

########################
# CLOUD INIT DISK
########################
resource "libvirt_cloudinit_disk" "vm_init" {
  for_each = local.metadata
  name     = "${each.key}.iso"
  meta_data = yamlencode({
    instance_id    = each.value.instance_id
    local_hostname = each.value.hostname
  })
  user_data = templatefile("${path.module}/config/cloud-init.tpl", {
    hostname    = each.value.hostname
    ssh_key     = local.ssh_key
    write_files = try(each.value.write_files, [])
    packages    = try(each.value.packages, [])
    commands    = try(each.value.command, [])
  })

  network_config = templatefile("${path.module}/config/network_config.tpl", {
    ip_address = local.vms[each.key].ip
  })
}

########################
# DOMAIN (VM)
########################

resource "libvirt_domain" "domain-ubuntu" {
  for_each = local.vms

  name   = each.key
  memory = each.value.memory
  vcpu   = each.value.vcpu
  depends_on = [
    libvirt_pool.cloudarch_pool,
    libvirt_volume.ubuntu_base,
    libvirt_volume.vm_disks,
    libvirt_cloudinit_disk.vm_init
  ]

  cloudinit = libvirt_cloudinit_disk.vm_init[each.key].id

  type      = "kvm"
  running   = true
  autostart = true

  disk {
    volume_id = libvirt_volume.vm_disks[each.key].id
  }

  network_interface {
    network_name   = "default"
    wait_for_lease = false
    hostname       = "${each.key}-server"
  }


  #  provisioner "remote-exec" {
  #   inline = [
  #     "echo 'Hello World'"
  #   ]

  #   connection {
  #     type                = "ssh"
  #     user                = var.ssh_username
  #     host                = libvirt_domain.domain-ubuntu.network_interface[0].addresses[0]
  #     private_key         = file(var.ssh_private_key)
  #     bastion_host        = "ams-kvm-remote-host"
  #     bastion_user        = "deploys"
  #     bastion_private_key = file("~/.ssh/deploys.pem")
  #     timeout             = "2m"
  #   }
  # }

  # provisioner "local-exec" {
  #   command = <<EOT
  #     echo "[nginx]" > nginx.ini
  #     echo "${libvirt_domain.domain-ubuntu.network_interface[0].addresses[0]}" >> nginx.ini
  #     echo "[nginx:vars]" >> nginx.ini
  #     echo "ansible_ssh_common_args='-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ProxyCommand=\"ssh -W %h:%p -q ams-kvm-remote-host\"'" >> nginx.ini
  #     ansible-playbook -u ${var.ssh_username} --private-key ${var.ssh_private_key} -i nginx.ini ansible/playbook.yml
  #     EOT
  # }
}
