# Project Review: Segmented Ubuntu Lab with Terraform, Ansible, Vault, and Wazuh

## Executive summary

This project was transformed from a smaller libvirt-based setup into a segmented Ubuntu lab with:

- a dedicated routing/firewall VM,
- a bastion host with dual-facing IPs,
- a web server with external and internal interfaces,
- a management server intended for Vault and Wazuh manager,
- an app server,
- a database server,
- Ansible-based configuration and audit automation,
- Markdown audit reporting for post-deployment review.

The design goal was to separate infrastructure provisioning from OS/service hardening:

- **Terraform** provisions VMs, libvirt networks, disks, and cloud-init bootstrapping.
- **Ansible** configures services, routing policy, firewall policy, and audit checks.

The current state of the repository reflects a working infrastructure definition, verification automation, and reporting workflow. The lab was also tested and then destroyed successfully, leaving Terraform state empty after teardown.

## Topology at a glance

```text
                External / admin access
                         |
                    [bastion]
              192.168.10.2 / 192.168.11.2
                         |
               ------------------------
               | Dedicated firewall VM |
               | 192.168.10.1-16.1     |
               ------------------------
                 |       |       |      
            [web]  [management] [app]  [db]
  192.168.12.2/13.2   .14.2    .15.2   .16.2
                 |
              Internet-facing HTTP
```

The firewall VM is the routing point between the segmented subnets, while the bastion remains the controlled SSH entry point for administration.

---

## Before vs after

| Area | Before | After |
|---|---|---|
| Host layout | Smaller host set | Bastion, firewall, management, web, app, db |
| Network model | Flat libvirt network | Segmented libvirt networks per zone |
| Routing | Implicit / not clearly separated | Dedicated firewall/router VM |
| Security policy | Limited or implicit | Explicit host firewalls and routing ACLs |
| Configuration style | Mostly infrastructure-focused | Terraform + Ansible split |
| Verification | None or manual | Connectivity checks + audit report |
| Reporting | Console output only | Markdown audit report template and generator |

---

## What was implemented

### 1) Infrastructure topology redesign

The original setup used a smaller host set and a single flat libvirt network model. It was replaced with a segmented architecture built around these nodes and IPs:

- `firewall`
  - `192.168.10.1`
  - `192.168.11.1`
  - `192.168.12.1`
  - `192.168.13.1`
  - `192.168.14.1`
  - `192.168.15.1`
  - `192.168.16.1`
- `bastion`
  - external: `192.168.10.2`
  - internal: `192.168.11.2`
- `web`
  - external: `192.168.12.2`
  - internal: `192.168.13.2`
- `management`
  - `192.168.14.2`
- `app`
  - `192.168.15.2`
- `db`
  - `192.168.16.2`

This was implemented primarily in:

- `locals.tf`
- `main.tf`
- `config/network_config.tpl`
- `outputs.tf`

### 2) Segmented libvirt networks

Separate libvirt networks were introduced for each subnet. This allows the infrastructure to express the intended security zones instead of placing every host on one shared network.

Networks added:

- `bastion_ext`
- `bastion_int`
- `web_ext`
- `web_int`
- `mgmt`
- `app`
- `db`

### 3) Multi-NIC host configuration

`bastion`, `web`, and `firewall` were given multiple interfaces so they can participate in more than one segment. That was necessary to model the external/internal boundary and the routing point.

### 4) Dedicated firewall/router VM

A dedicated `firewall` VM was added as the routing point instead of overloading the bastion role. This is the cleaner security design because it keeps route control and policy enforcement separate from interactive administration access.

### 5) Cloud-init and guest bootstrapping

The Terraform cloud-init logic was expanded so each host receives role-specific bootstrap data such as:

- hostname,
- SSH key injection,
- package list,
- service start commands,
- static network configuration.

This is handled through:

- `config/cloud-init.tpl`
- `config/network_config.tpl`
- `locals.tf`

### 6) Terraform Vault provider cleanup

The Vault provider block was corrected so it no longer contains malformed syntax or a hardcoded token. Instead, it now uses variables:

- `var.vault_address`
- `var.vault_token`

Optional Vault SSH signing test data was also made conditional so the Terraform workflow does not depend on it.

Files involved:

- `providers.tf`
- `variables.tf`
- `vault.tf`

### 7) Ansible configuration management

The old single-purpose nginx playbook was replaced with a multi-stage Ansible workflow:

- base packages on all Linux hosts,
- firewall/router configuration,
- management server service setup,
- Wazuh agent installation on the other nodes,
- host firewall policy enforcement.

Files involved:

- `ansible/playbook.yml`
- `ansible/ansible.cfg`
- `ansible/inventory.ini`
- `ansible/group_vars/all.yml`
- `ansible/templates/firewall.rules.v4.j2`

### 8) Connectivity verification automation

A dedicated verification playbook was added to check that the policy matches the intended segmentation.

Checks include:

- `web -> app:3000` allowed,
- `app -> db:3306` allowed,
- `web -> db:3306` denied,
- `bastion -> web/app/db:22` allowed,
- `web -> app/db:22` denied.

File added:

- `ansible/verify-connectivity.yml`

### 9) Security audit workflow and Markdown report generation

A post-deployment audit pipeline was added that:

1. reads Terraform outputs,
2. checks expected IP assignments,
3. checks Terraform state resource count,
4. runs the Ansible verification playbooks,
5. renders a Markdown report from a template.

Files added:

- `ansible/security-audit.yml`
- `reports/templates/security-audit.md.tmpl`
- `scripts/post_deploy_audit.py`
- `reports/generated/security-audit-latest.md` (generated artifact)

### 10) Documentation refresh

The root `README.md` was rewritten so the repository explains:

- the full topology,
- the security policy,
- the Terraform and Ansible run sequence,
- how to run verification,
- how to generate audit reports.

---

## Why these choices were made

### Terraform for infrastructure, Ansible for configuration

This split is intentional and important:

- Terraform is good for lifecycle management of VMs, networks, and volumes.
- Ansible is better for host-level configuration, service installation, firewall rules, and runtime verification.

Using Terraform alone would make the repo harder to maintain for service configuration. Using Ansible alone would make the virtual network and VM topology harder to reason about. The hybrid design gives each tool the job it does best.

### Dedicated firewall VM instead of using bastion as router

A dedicated router/firewall VM is safer and cleaner than using the bastion host for routing.

Benefits:

- stronger separation of duties,
- clearer packet-flow boundary,
- easier auditing,
- less chance of mixing admin access and forwarding policy.

### Ubuntu baseline for all hosts

Ubuntu was kept as the standard OS base image because it simplifies:

- package management,
- cloud-init usage,
- Ansible support,
- service installation consistency,
- learning and grading alignment.

---

## Tradeoffs and limitations

### 1) NAT-based libvirt segments instead of a real physical network

Each subnet is represented as a libvirt network. That is ideal for a lab, but it is still a virtualized model.

Tradeoff:

- **Pro:** easy to reproduce locally; clean segmentation
- **Con:** not identical to a production physical topology

### 2) Host firewall + router firewall model is more complex

Security is enforced both at the routing point and on individual hosts.

Tradeoff:

- **Pro:** defense in depth
- **Con:** more moving parts, more room for misconfiguration

### 3) Wazuh and Vault are defined, but full production-grade integration is not completed

The management server is intended to host Vault and Wazuh manager, and the other hosts are intended to run Wazuh agents. The repo now contains the installation/configuration logic for that flow, but there are environment-dependent issues that can block one-click execution in this local lab.

### 4) Ansible runtime compatibility mattered

The local environment required a Python virtual environment and a compatible `ansible-core` version to run playbooks.

Tradeoff:

- **Pro:** the repo remains portable and avoids system package conflicts
- **Con:** extra setup is needed on the control machine

### 5) Audit script requires external tools to be installed

The audit script can render a useful Markdown report, but it depends on tools such as Terraform and Ansible being present in PATH.

This is acceptable for a lab, but in CI you would want a pinned runner image or container.

---

## Validation performed

The following validations were run during implementation:

### Terraform

- `terraform init -upgrade`
- `terraform fmt -recursive`
- `terraform validate`
- `terraform plan -refresh=false -lock=false`
- `terraform apply -auto-approve`
- `terraform destroy -auto-approve`
- `terraform state list` after destroy, confirming empty state

### Ansible / YAML

- YAML parse checks for:
  - `ansible/playbook.yml`
  - `ansible/verify-connectivity.yml`
  - `ansible/security-audit.yml`
  - `ansible/group_vars/all.yml`

### Audit report generation

- `python3 scripts/post_deploy_audit.py`
- report file generated at:
  - `reports/generated/security-audit-latest.md`

### Final teardown

The Terraform-managed infrastructure was destroyed successfully after the audit run, so the repo is now back in a clean infrastructure state.

---

## Current SSH answer: is SSH managed by Vault?

**No, not in the current operational setup.**

What is true right now:

- SSH keys are injected through cloud-init from `local.ssh_key` in Terraform.
- Bastion access is controlled through host/network firewall policy.
- The current Ansible policy assumes standard SSH access paths through the bastion.
- The repo has a Vault provider configuration and an optional SSH signing test, but Vault is **not** currently the live SSH authority for the hosts.

So the short answer is:

- **SSH access is not managed by Vault yet.**
- **Vault exists as a management-service target and Terraform provider integration point, but not as the active SSH certificate authority for this deployment.**

If you want Vault to actually manage SSH, the next step would be to enable the Vault SSH secrets engine, configure a CA role, distribute the signing certificate workflow, and adjust host/client SSH configuration accordingly.

---

## Appendix: file impact summary

### Terraform and infrastructure

- `locals.tf` — defines the host inventory, per-host roles, IPs, interfaces, and cloud-init metadata.
- `main.tf` — creates the segmented libvirt networks, disks, cloud-init ISO files, and VM domains.
- `config/network_config.tpl` — renders static multi-interface guest networking.
- `outputs.tf` — exposes host IPs and service endpoints for review and audit.
- `providers.tf` — fixes provider syntax and makes Vault access configurable through variables.
- `variables.tf` — adds Vault address/token inputs and optional signing-test toggles.
- `vault.tf` — keeps Vault SSH signing test logic optional instead of mandatory.

### Ansible and policy enforcement

- `ansible/ansible.cfg` — points Ansible at the repo inventory.
- `ansible/inventory.ini` — defines host groups and the firewall router address.
- `ansible/group_vars/all.yml` — centralizes shared IP and port variables.
- `ansible/playbook.yml` — installs packages, configures Vault/Wazuh targets, applies routing rules, and enforces host firewalls.
- `ansible/security-audit.yml` — checks hardening controls after deployment.
- `ansible/verify-connectivity.yml` — validates allowed and denied network paths.
- `ansible/templates/firewall.rules.v4.j2` — contains the router firewall rules template.

### Reporting and documentation

- `reports/templates/security-audit.md.tmpl` — Markdown template used for audit output.
- `scripts/post_deploy_audit.py` — runs audit checks and renders the report.
- `reports/generated/security-audit-latest.md` — latest generated audit report.
- `README.md` — explains the topology, workflow, and audit commands.

### Validation artifacts

- `terraform.tfstate` and `terraform.tfstate.backup` — reflect the test apply/destroy cycle that was executed during the review process.

---

## What a reviewer should notice

1. The repo now expresses a real segmented security architecture instead of a flat lab.
2. Terraform and Ansible responsibilities are separated cleanly.
3. The project now includes verification and reporting, not just provisioning.
4. The current implementation is suitable for a lab/demo and is much closer to an auditable security exercise.
5. Vault is present, but SSH is not yet fully driven by Vault-issued certificates.

---

## Suggested next step

If you want to continue hardening this project, the most useful next enhancement would be:

- finish a true Vault SSH CA workflow,
- make Ansible idempotent against all hosts,
- add CI-friendly report generation,
- remove any remaining environment-specific assumptions.

