# ADR-004: Kyverno for policy as code

**Status:** accepted

## Context
Pod Security Admission (`restricted` label on the namespace) blocks the worst cases but cannot
express rules such as "no `:latest` tag", "memory limits required" or "image must be signed".

## Options
OPA Gatekeeper (Rego) or Kyverno (YAML).

## Decision
Kyverno: policies are Kubernetes YAML, readable by application teams, and the CLI runs the same
policies in CI (`kyverno test`, `kyverno apply` against rendered overlays). Gatekeeper/Rego is more
expressive; here readability for application teams was weighted higher.

## Consequences
- Policies are tested with good and bad fixtures in `platform/policies/tests`.
- Checkov on Terraform runs in soft-fail mode until the baseline (private cluster, private
  endpoints) is addressed; findings are visible but do not block.
- Trivy on the same code does block. Access to the AKS API server and Key Vault is therefore limited
  to `allowed_ip_ranges` plus the fixed egress IP of the cluster.
