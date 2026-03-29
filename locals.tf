locals {
  vms = {
    web = { memory = 1024, vcpu = 1, disk_size = 10, ip = "192.168.122.10" }
    app = { memory = 2048, vcpu = 2, disk_size = 20, ip = "192.168.122.20" }
    db  = { memory = 2048, vcpu = 2, disk_size = 50, ip = "192.168.122.30" }
  }
  metadata = {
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
                    proxy_pass http://192.168.122.20:3000;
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

  ssh_key = file(var.ssh_public_key)
}
