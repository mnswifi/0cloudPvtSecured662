#!/usr/bin/env python3
"""Run post-deployment hardening checks and render a Markdown report."""

from __future__ import annotations

import argparse
import datetime as dt
import json
import shutil
import subprocess
from pathlib import Path
from typing import Dict, List


def run_cmd(cmd: List[str], cwd: Path) -> Dict[str, object]:
    if shutil.which(cmd[0]) is None:
        return {
            "status": "SKIPPED",
            "rc": None,
            "stdout": "",
            "stderr": f"Command not found: {cmd[0]}",
            "command": " ".join(cmd),
        }

    proc = subprocess.run(cmd, cwd=str(cwd), text=True, capture_output=True)
    status = "PASS" if proc.returncode == 0 else "FAIL"
    return {
        "status": status,
        "rc": proc.returncode,
        "stdout": proc.stdout.strip(),
        "stderr": proc.stderr.strip(),
        "command": " ".join(cmd),
    }


def build_checks(terraform_outputs: Dict[str, object], workspace: Path) -> List[Dict[str, object]]:
    checks: List[Dict[str, object]] = []

    expected_ips = {
        "bastion_ext": "192.168.10.2",
        "bastion_int": "192.168.11.2",
        "web_ext": "192.168.12.2",
        "web_int": "192.168.13.2",
        "management": "192.168.14.2",
        "app": "192.168.15.2",
        "db": "192.168.16.2",
    }

    servers_ips = terraform_outputs.get("servers_ips", {}).get("value", {})

    actual_map = {
        "bastion_ext": servers_ips.get("bastion", {}).get("bastion_ext"),
        "bastion_int": servers_ips.get("bastion", {}).get("bastion_int"),
        "web_ext": servers_ips.get("web", {}).get("web_ext"),
        "web_int": servers_ips.get("web", {}).get("web_int"),
        "management": servers_ips.get("management", {}).get("mgmt"),
        "app": servers_ips.get("app", {}).get("app"),
        "db": servers_ips.get("db", {}).get("db"),
    }

    for key, expected in expected_ips.items():
        actual = actual_map.get(key)
        checks.append(
            {
                "name": f"Terraform output IP for {key}",
                "status": "PASS" if actual == expected else "FAIL",
                "details": f"expected={expected}, actual={actual}",
                "required": True,
            }
        )

    state_check = run_cmd(["terraform", "state", "list"], cwd=workspace)
    state_lines = [x for x in state_check.get("stdout", "").splitlines() if x.strip()]
    if state_check["status"] == "PASS":
        checks.append(
            {
                "name": "Terraform state has expected minimum resources",
                "status": "PASS" if len(state_lines) >= 27 else "FAIL",
                "details": f"resource_count={len(state_lines)}",
                "required": True,
            }
        )
    else:
        checks.append(
            {
                "name": "Terraform state has expected minimum resources",
                "status": "SKIPPED",
                "details": state_check.get("stderr", "terraform state list unavailable"),
                "required": True,
            }
        )

    ansible_dir = workspace / "ansible"
    for label, playbook in [
        ("Ansible connectivity policy verification", "verify-connectivity.yml"),
        ("Ansible hardening audit", "security-audit.yml"),
    ]:
        result = run_cmd(["ansible-playbook", playbook], cwd=ansible_dir)
        checks.append(
            {
                "name": label,
                "status": result["status"],
                "details": f"rc={result['rc']} command={result['command']}",
                "log": result,
                "required": True,
            }
        )

    return checks


def render_report(template_text: str, values: Dict[str, str]) -> str:
    output = template_text
    for key, value in values.items():
        output = output.replace(f"{{{{{key}}}}}", value)
    return output


def main() -> int:
    parser = argparse.ArgumentParser(description="Run post-deployment security audit checks")
    parser.add_argument(
        "--workspace",
        default=str(Path(__file__).resolve().parents[1]),
        help="Path to Terraform workspace",
    )
    args = parser.parse_args()

    workspace = Path(args.workspace).resolve()
    template_path = workspace / "reports" / "templates" / "security-audit.md.tmpl"
    output_dir = workspace / "reports" / "generated"
    output_dir.mkdir(parents=True, exist_ok=True)

    timestamp = dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H-%M-%SZ")
    report_path = output_dir / f"security-audit-{timestamp}.md"
    latest_path = output_dir / "security-audit-latest.md"

    tf_out = run_cmd(["terraform", "output", "-json"], cwd=workspace)
    terraform_outputs: Dict[str, object] = {}
    if tf_out["status"] == "PASS" and tf_out["stdout"]:
        terraform_outputs = json.loads(tf_out["stdout"])

    checks = build_checks(terraform_outputs, workspace)

    passed = sum(1 for c in checks if c["status"] == "PASS")
    failed = sum(1 for c in checks if c["status"] == "FAIL")
    skipped = sum(1 for c in checks if c["status"] == "SKIPPED")

    required_skipped = sum(1 for c in checks if c["status"] == "SKIPPED" and c.get("required", False))
    overall = "PASS" if failed == 0 and required_skipped == 0 else "FAIL"

    rows = ["| Check | Status | Details |", "|---|---|---|"]
    for c in checks:
        rows.append(f"| {c['name']} | {c['status']} | {c['details']} |")
    checks_table = "\n".join(rows)

    logs = []
    if tf_out["status"] != "PASS":
        logs.append(
            "### terraform output -json\n\n"
            f"- status: {tf_out['status']}\n"
            f"- stderr: `{tf_out['stderr']}`"
        )

    for c in checks:
        log = c.get("log")
        if not log:
            continue
        logs.append(
            f"### {c['name']}\n\n"
            f"- command: `{log['command']}`\n"
            f"- status: {log['status']}\n"
            f"- stderr: `{log['stderr']}`\n"
        )

    template_text = template_path.read_text(encoding="utf-8")
    report = render_report(
        template_text,
        {
            "generated_at": dt.datetime.now(dt.timezone.utc).isoformat(),
            "overall_status": overall,
            "workspace": str(workspace),
            "passed_count": str(passed),
            "failed_count": str(failed),
            "skipped_count": str(skipped),
            "total_count": str(len(checks)),
            "checks_table": checks_table,
            "terraform_outputs_json": json.dumps(terraform_outputs, indent=2, sort_keys=True),
            "command_logs": "\n\n".join(logs) if logs else "No command logs captured.",
        },
    )

    report_path.write_text(report, encoding="utf-8")
    latest_path.write_text(report, encoding="utf-8")

    print(f"Audit report written: {report_path}")
    print(f"Latest report path: {latest_path}")
    print(f"Overall status: {overall} (pass={passed}, fail={failed}, skipped={skipped}, required_skipped={required_skipped})")

    return 0 if overall == "PASS" else 1


if __name__ == "__main__":
    raise SystemExit(main())

