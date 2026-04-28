locals {
  networks = {
    bastion_ext = { cidr = "192.168.10.0/24" }
    bastion_int = { cidr = "192.168.11.0/24" }
    web_ext     = { cidr = "192.168.12.0/24" }
    web_int     = { cidr = "192.168.13.0/24" }
    mgmt        = { cidr = "192.168.14.0/24" }
    app         = { cidr = "192.168.15.0/24" }
    db          = { cidr = "192.168.16.0/24" }
    wan         = { cidr = "10.254.0.0/24" }
  }

  vms = {
    firewall = {
      memory    = 512
      vcpu      = 1
      disk_size = 10
      interfaces = [
        { name = "ens3", network = "bastion_ext", ip = "192.168.10.254" },
        { name = "ens4", network = "bastion_int", ip = "192.168.11.254" },
        { name = "ens5", network = "web_ext", ip = "192.168.12.254" },
        { name = "ens6", network = "web_int", ip = "192.168.13.254" },
        { name = "ens7", network = "mgmt", ip = "192.168.14.254" },
        { name = "ens8", network = "app", ip = "192.168.15.254" },
        { name = "ens9", network = "db", ip = "192.168.16.254" },
        { name = "ens10", network = "wan", ip = "10.254.0.2", gateway = "10.254.0.1" }
      ]
    }

    bastion = {
      memory    = 512
      vcpu      = 1
      disk_size = 12
      interfaces = [
        { name = "ens3", network = "bastion_ext", ip = "192.168.10.2" },
        { name = "ens4", network = "bastion_int", ip = "192.168.11.2", gateway = "192.168.11.254" }
      ]
    }

    web = {
      memory    = 512
      vcpu      = 1
      disk_size = 16
      interfaces = [
        { name = "ens3", network = "web_ext", ip = "192.168.12.2" },
        { name = "ens4", network = "web_int", ip = "192.168.13.2", gateway = "192.168.13.254" }
      ]
    }

    management = {
      memory    = 4096
      vcpu      = 2
      disk_size = 40
      interfaces = [
        { name = "ens3", network = "mgmt", ip = "192.168.14.2", gateway = "192.168.14.254" }
      ]
    }

    app = {
      memory    = 512
      vcpu      = 1
      disk_size = 20
      interfaces = [
        { name = "ens3", network = "app", ip = "192.168.15.2", gateway = "192.168.15.254" }
      ]
    }

    db = {
      memory    = 512
      vcpu      = 1
      disk_size = 20
      interfaces = [
        { name = "ens3", network = "db", ip = "192.168.16.2", gateway = "192.168.16.254" }
      ]
    }
  }

  metadata = {
    firewall = {
      instance_id = "firewall-002"
      hostname    = "firewall"
      packages    = ["iptables-persistent", "openssh-server"]
      password    = "FirewallConsole123!"
      command = [
        "sysctl -w net.ipv4.ip_forward=1",
        "sed -i 's/^#*net.ipv4.ip_forward=.*/net.ipv4.ip_forward=1/' /etc/sysctl.conf",
        "systemctl enable ssh",
        "systemctl restart ssh",
        "netfilter-persistent save"
      ]
    }

    bastion = {
      instance_id = "bastion-001"
      hostname    = "bastion"
    }

    web = {
      instance_id = "web-server-001"
      hostname    = "web-server"
    }

    management = {
      instance_id = "management-001"
      hostname    = "management"
    }

    app = {
      instance_id = "app-server-001"
      hostname    = "app-server"
    }

    db = {
      instance_id = "db-server-001"
      hostname    = "db-server"
    }
  }

  ssh_key = file(pathexpand(var.ssh_public_key))
  ssh_private_key = file(pathexpand(var.ssh_private_key))
}
