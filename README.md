# Segmented Ubuntu Lab (Terraform + Ansible)

This workspace provisions an Ubuntu-based multi-tier lab with a dedicated routing firewall VM.

## Topology

- `firewall` (routing point): `192.168.10.254`, `192.168.11.254`, `192.168.12.254`, `192.168.13.254`, `192.168.14.254`, `192.168.15.254`, `192.168.16.254`, plus WAN uplink `10.254.0.2`
- `bastion`: external `192.168.10.2`, internal `192.168.11.2`
- `web`: external `192.168.12.2`, internal `192.168.13.2`
- `management`: `192.168.14.2` (Vault + Wazuh manager)
- `app`: `192.168.15.2`
- `db`: `192.168.16.2`

## Security policy implemented

- DB allows:
  - MySQL `3306/tcp` only from `192.168.15.2` (app)
  - SSH `22/tcp` only from `192.168.11.2` (bastion)
- App allows:
  - App port `3000/tcp` only from `192.168.13.2` (web)
  - SSH `22/tcp` only from `192.168.11.2` (bastion)
- Web allows:
  - HTTP `80/tcp` from external networks
  - SSH `22/tcp` only from `192.168.11.2` (bastion)

## Internet access model

- The dedicated `firewall` VM now also has a WAN-facing interface on `10.254.0.0/24`.
- Internal subnets are forwarded through the firewall and masqueraded out that WAN uplink.
- This restores outbound internet for package installs, GPG key downloads, and general OS updates without exposing the lab hosts directly to the internet.

## Administrative access model

- SSH to `firewall` is allowed from the host-side WAN admin subnet.
- SSH to `bastion` is allowed only from `firewall`.
- SSH to `web`, `app`, `db`, and `management` is intended to flow as `firewall -> bastion -> target`.

## Provision infrastructure

```bash
terraform init
terraform plan
terraform apply
```

## Configure services with Ansible

```bash
cd ansible
ansible-playbook playbook.yml
```

## Verify security policy paths

```bash
cd ansible
ansible-playbook verify-connectivity.yml
```

This verification playbook checks:

- web -> app `3000/tcp` is allowed
- app -> db `3306/tcp` is allowed
- web -> db `3306/tcp` is denied
- bastion -> web/app/db `22/tcp` is allowed
- web -> app/db `22/tcp` is denied

## Run automated security audit report

```bash
python3 scripts/post_deploy_audit.py
```

Generated artifacts:

- `reports/generated/security-audit-latest.md`
- `reports/generated/security-audit-<timestamp>.md`

The audit script validates Terraform outputs, checks state resources, runs Ansible verification playbooks if available, and renders a Markdown report from `reports/templates/security-audit.md.tmpl`.

Ansible configures:

- management: Vault + Wazuh manager
- bastion/web/app/db: Wazuh agent
- firewall VM: IPv4 forwarding + routed ACLs
- web/app/db: host firewalls matching the policy above
