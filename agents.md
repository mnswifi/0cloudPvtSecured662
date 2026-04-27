# Agent Implementation Log

This file summarizes the agent-assisted implementation work as a compact project log.

## Phase 1 — Vault deployment and persistence

### Actions

- Built the initial Vault Docker Compose setup.
- Moved from a dev-mode prototype to a persistent local deployment.
- Diagnosed bind-mount permission failures and the image capability issue.
- Switched Vault storage to named volumes and used `SKIP_SETCAP=true` in the local container environment.

### Outcome

- Vault became runnable in the local Docker environment.
- Data persisted across restarts in non-dev mode.

### Validation notes

- Confirmed Vault could initialize, unseal, and accept login.
- Confirmed the compose stack no longer depended on bind-mounted log/file directories.

## Phase 2 — Segmented infrastructure redesign

### Actions

- Reviewed the original flat libvirt layout.
- Redesigned the lab around six roles: `firewall`, `bastion`, `web`, `management`, `app`, and `db`.
- Added segmented libvirt networks and multi-NIC host support.
- Updated cloud-init networking to support static multi-interface configuration.
- Fixed Terraform provider syntax and converted Vault provider inputs to variables.

### Outcome

- The repo now models the requested segmented Ubuntu topology.
- The firewall VM acts as the dedicated routing point.

### Validation notes

- `terraform init -upgrade` completed successfully.
- `terraform validate` passed.
- `terraform plan -refresh=false -lock=false` showed the expected host and network layout.

## Phase 3 — Ansible configuration and hardening

### Actions

- Replaced the old nginx-only playbook with a multi-stage configuration flow.
- Added inventory, group variables, and a firewall rules template.
- Added tasks for routing, package installation, Vault/Wazuh roles, Wazuh agents, and host firewalls.

### Outcome

- Configuration logic moved out of Terraform and into Ansible where it is easier to maintain.
- Security policy enforcement became explicit instead of implied.

### Validation notes

- Parsed the Ansible YAML files successfully during review.
- The main playbook exposed environment-sensitive issues during live execution, which were documented for follow-up.

## Phase 4 — Verification and audit reporting

### Actions

- Added `ansible/verify-connectivity.yml` to check allowed and denied traffic paths.
- Added `ansible/security-audit.yml` to check hardening controls.
- Added a Markdown audit template and a Python report generator.
- Documented the verification and audit workflow in `README.md`.

### Outcome

- The project can now produce a human-readable audit report after deployment.
- Connectivity policy is verified separately from configuration tasks.

### Validation notes

- The audit script successfully rendered a Markdown report.
- The report captures Terraform outputs, check results, and command logs.

## Phase 5 — Deployment test and teardown

### Actions

- Ran `terraform apply -auto-approve` to test the full build.
- Created a local Python virtual environment for Ansible.
- Ran the configuration and audit flows.
- Destroyed the lab with `terraform destroy -auto-approve`.

### Outcome

- The infrastructure lifecycle was exercised end to end.
- Terraform state was cleaned up after teardown.

### Validation notes

- `terraform state list` returned empty after destroy.
- The audit workflow is present, but the Ansible runtime remains environment-sensitive.

## Current status

- The repository has a solid segmented lab design, audit workflow, and teardown path.
- The main unresolved area is operational hardening so the Ansible playbooks run cleanly in the target environment without manual intervention.
- SSH is **not** currently managed by Vault as the live SSH authority; it is still cloud-init plus firewall policy in the implemented workflow.

## Key takeaways

- Terraform now defines the infrastructure and network topology clearly.
- Ansible owns host configuration, firewall policy, and verification.
- Vault is integrated as a project component, but not yet the production SSH CA for the lab.

