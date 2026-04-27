version: 2
ethernets:
%{ for iface in interfaces ~}
  ${iface.name}:
    dhcp4: false
    addresses:
      - ${iface.ip}/24
%{ if try(iface.gateway, "") != "" ~}
    gateway4: ${iface.gateway}
%{ endif ~}
    nameservers:
      addresses:
        - 10.254.0.1
%{ endfor ~}
