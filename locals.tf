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
      packages    = ["nginx"]
      write_files = [
        {
          path        = "/etc/nginx/sites-available/default"
          owner       = "root:root"
          permissions = "0644"
          content     = <<-EOT
            server {
                listen 80 default_server;
                listen [::]:80 default_server;
                server_name _;

                location / {
                    proxy_pass http://192.168.15.2:3000;
                    proxy_http_version 1.1;
                    proxy_set_header Host $host;
                    proxy_set_header X-Real-IP $remote_addr;
                    proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
                    proxy_set_header X-Forwarded-Proto $scheme;
                    proxy_set_header Connection "";
                }
            }
          EOT
        }
      ]
      command = [
        "nginx -t",
        "systemctl enable nginx",
        "systemctl restart nginx"
      ]
    }

    management = {
      instance_id = "management-001"
      hostname    = "management"
    }

    app = {
      instance_id = "app-server-001"
      hostname    = "app-server"
      packages    = ["nodejs"]
      write_files = [
        {
          path        = "/home/ubuntu/server.js"
          owner       = "ubuntu:ubuntu"
          permissions = "0644"
          defer       = true
          content     = <<-EOT
            const http = require('http');
            const hostname = '0.0.0.0';
            const port = 3000;

            const server = http.createServer((req, res) => {
              res.writeHead(200, { 'Content-Type': 'text/plain' });
              res.end('Hello from the internal app server behind the web reverse proxy.\n');
            });

            server.listen(port, hostname, () => {
              console.log('App server listening on http://' + hostname + ':' + port);
            });
          EOT
        },
        {
          path        = "/etc/systemd/system/app.service"
          owner       = "root:root"
          permissions = "0644"
          defer       = true
          content     = <<-EOT
            [Unit]
            Description=Demo Node.js app service
            After=network.target

            [Service]
            ExecStart=/usr/bin/env node /home/ubuntu/server.js
            Restart=always
            User=ubuntu
            Group=ubuntu
            Environment=NODE_ENV=production
            WorkingDirectory=/home/ubuntu

            [Install]
            WantedBy=multi-user.target
          EOT
        }
      ]
      command = [
        "systemctl daemon-reload",
        "systemctl enable app.service",
        "systemctl restart app.service"
      ]
    }

    db = {
      instance_id = "db-server-001"
      hostname    = "db-server"
      packages    = ["mysql-server"]
      command     = ["systemctl enable mysql", "systemctl start mysql"]
    }
  }

  ssh_key = file(pathexpand(var.ssh_public_key))
  ssh_private_key = file(pathexpand(var.ssh_private_key))
}
