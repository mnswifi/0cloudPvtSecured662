#cloud-config
hostname: ${hostname}

users:
  - name: ubuntu
%{ if try(password, "") != "" ~}
    lock_passwd: false
%{ else ~}
    lock_passwd: true
%{ endif ~}
    ssh_authorized_keys:
      - ${ssh_key}
    sudo: ALL=(ALL) NOPASSWD:ALL
    groups: users, admin
    shell: /bin/bash

ssh_pwauth: false
disable_root: false

%{ if try(password, "") != "" ~}
chpasswd:
  expire: false
  list: |
    ubuntu:${password}
%{ endif ~}

package_update: true

write_files:
  - path: /home/ubuntu/.ssh/id_rsa
    owner: ubuntu:ubuntu
    permissions: '0600'
    content: |
      ${replace(ssh_private_key, "\n", "\n      ")}
%{ if length(write_files) > 0 ~}
%{ for file in write_files ~}
  - path: ${file.path}
    owner: ${file.owner}
    permissions: '${file.permissions}'
%{ if try(file.defer, false) ~}
    defer: true
%{ endif ~}
    content: |
      ${replace(trimspace(file.content), "\n", "\n      ")}
%{ endfor ~}
%{ endif ~}

%{ if length(packages) > 0 ~}
packages:
%{ for pkg in packages ~}
  - ${pkg}
%{ endfor ~}
%{ endif ~}

runcmd:
  - [ sh, -c, "chown -R ubuntu:ubuntu /home/ubuntu" ]
%{ if length(commands) > 0 ~}
%{ for cmd in commands ~}
  - ${jsonencode(cmd)}
%{ endfor ~}
%{ endif ~}



