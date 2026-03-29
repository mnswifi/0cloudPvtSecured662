#cloud-config
hostname: ${hostname}

users:
  - name: ubuntu
    lock_passwd: true
    ssh_authorized_keys:
      - ${ssh_key}
    sudo: ALL=(ALL) NOPASSWD:ALL
    groups: users, admin
    shell: /bin/bash

ssh_pwauth: false
disable_root: false

package_update: true
%{ if length(write_files) > 0 ~}
write_files:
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

%{ if length(commands) > 0 ~}
runcmd:
%{ for cmd in commands ~}
  - ${jsonencode(cmd)}
%{ endfor ~}
%{ endif ~}
