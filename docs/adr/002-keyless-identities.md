# ADR-002: No static secrets for non-human identities

**Status:** accepted

## Context
Pipelines and workloads are non-human identities. Client secrets and kubeconfigs stored in CI
are long-lived, often over-privileged and rarely rotated; leaked CI secrets are a common incident cause.

## Decision
- **GitHub Actions → Azure:** OIDC federation to a user-assigned managed identity, bound to
  `repo:<owner>/<repo>:ref:refs/heads/main`. Role: *AKS Cluster User* on one cluster only.
- **Pod → Azure Key Vault:** AKS workload identity. The Kubernetes service account
  `inventory/inventory-api` is federated to a managed identity with *Key Vault Secrets User*.
- **Image signing:** cosign keyless (Sigstore); the signing identity is the workflow itself.
- Service account tokens are not mounted unless needed (`automountServiceAccountToken: false`).

## Consequences
- No secret to leak, rotate or forget. Every credential is short-lived and scoped to a subject.
- The trust chain depends on the OIDC issuer configuration; a wrong `subject` either breaks deploys
  or over-grants. Subjects are defined in Terraform and reviewed like code.
- Local development without Azure falls back to the in-memory store (no secrets needed).
