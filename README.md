# Secure GitOps Platform

A production-style Kubernetes platform for a Python service: GitOps delivery with Argo CD,
supply-chain security (scan, SBOM, keyless signing), policy as code, SLO-based alerting and
Azure infrastructure where **no pipeline or workload holds a static secret**.

[![ci](https://github.com/devdatapl/secure-gitops-platform/actions/workflows/ci.yml/badge.svg)](./.github/workflows/ci.yml)
[![iac](https://github.com/devdatapl/secure-gitops-platform/actions/workflows/iac.yml/badge.svg)](./.github/workflows/iac.yml)
![Kubernetes](https://img.shields.io/badge/Kubernetes-Argo%20CD%20%7C%20Kyverno-326CE5)
![Terraform](https://img.shields.io/badge/Terraform-AKS%20%7C%20Workload%20Identity-7B42BC)

![Validation of manifests, policies and Terraform](docs/images/demo.png)

*Unit tests, manifests, Kyverno policies and Terraform, all checked locally.*

## What it shows

| Area | Implementation |
|------|----------------|
| **Delivery** | GitHub Actions → GHCR → commit to `dev` overlay → Argo CD sync. `prod` is promoted by pull request |
| **Supply chain** | Trivy (fails on fixable HIGH/CRITICAL), SPDX SBOM, cosign keyless signature + SBOM attestation, Kyverno verifies the signature at admission |
| **Non-human identities** | GitHub → Azure via OIDC federation; pod → Key Vault via AKS workload identity; no client secrets, no kubeconfig in CI |
| **Hardening** | Non-root, read-only root FS, all capabilities dropped, seccomp, Pod Security `restricted`, default-deny NetworkPolicies, PDB |
| **Policy as code** | Kyverno policies with good/bad fixtures, tested in CI; Checkov on Terraform; Trivy config scan |
| **Observability** | Prometheus metrics in the app, ServiceMonitor, SLO recording rules, multi-window burn-rate alert, Grafana dashboard, runbook |
| **Infrastructure** | Terraform for AKS (Entra ID only, Azure RBAC, Cilium, auto-upgrades), Key Vault (RBAC, purge protection), managed identities, region `germanywestcentral` |

## Architecture

```mermaid
flowchart LR
    DEV[Developer] -->|PR / merge| GH[(GitHub repo)]
    subgraph CI[GitHub Actions]
        T[lint + tests] --> B[build image] --> S[Trivy scan] --> SB[SBOM] --> P[push GHCR] --> SG[cosign sign<br/>keyless OIDC]
        SG --> BUMP[commit new tag<br/>to dev overlay]
    end
    GH --> CI
    BUMP --> GH
    subgraph AKS[AKS cluster]
        ARGO[Argo CD] -->|sync| NS[namespace inventory]
        KY[Kyverno admission<br/>signature, hardening, limits] -.checks.-> NS
        PROM[Prometheus] -->|scrape /metrics| NS
    end
    GH -->|pull| ARGO
    NS -->|workload identity| KV[(Azure Key Vault)]
    CI -->|OIDC, no secret| AZ[Azure]
```

### Trust chain for non-human identities

```mermaid
sequenceDiagram
    participant GA as GitHub Actions (main)
    participant ENTRA as Entra ID
    participant AKS as AKS / Kyverno
    participant POD as inventory-api pod
    participant KV as Key Vault
    GA->>ENTRA: OIDC token (sub = repo:owner/repo:ref:refs/heads/main)
    ENTRA-->>GA: short-lived access token (AKS Cluster User only)
    GA->>GA: cosign sign (Sigstore Fulcio cert for this workflow)
    AKS->>AKS: admission: verify signature subject = ci.yml@main
    POD->>ENTRA: projected SA token (system:serviceaccount:inventory:inventory-api)
    ENTRA-->>POD: token for managed identity
    POD->>KV: read secret (Key Vault Secrets User)
```

## Repository layout

```
app/                     FastAPI service, tests, hardened Dockerfile
deploy/k8s/base          Deployment, Service, PDB, NetworkPolicies, ServiceAccount
deploy/k8s/overlays      dev (auto-sync, 1 replica) and prod (HPA, manual sync)
platform/argocd          AppProject (least privilege) + ApplicationSet for both environments
platform/policies        Kyverno policies + tests
platform/monitoring      ServiceMonitor, SLO rules and alerts
infra/terraform/azure    AKS, Key Vault, managed identities, federated credentials
local/                   Prometheus + Grafana provisioning for docker compose
docs/adr                 Architecture decisions with alternatives and trade-offs
docs/runbook.md          What to do when an alert fires
```

## Quick start

**1. Local service with metrics and dashboards (Docker only)**

```bash
make up
# API      http://localhost:8080/docs
# Grafana  http://localhost:3000  → Platform / inventory-api: golden signals
# Prometheus http://localhost:9090/alerts
```

A load generator produces traffic, including 404s, so the dashboard is not empty.

**2. Full platform on a local cluster (k3d)**

```bash
make cluster      # k3d + Kyverno + kube-prometheus-stack + Argo CD + ApplicationSet
```

Before running, set your GitHub user everywhere (`./scripts/set-owner.sh your-github-user`)
and push the repository so Argo CD can pull it.

**3. Azure (optional, costs money)**

```bash
cd infra/terraform/azure
cp terraform.tfvars.example terraform.tfvars   # set github_repository
terraform init && terraform apply
```

Then put `workload_identity_client_id` into `deploy/k8s/base/serviceaccount.yaml`.

## Checks

| Command | What it verifies |
|---------|------------------|
| `make test` / `make lint` | API tests (probes, CRUD, validation, metrics), ruff |
| `make k8s-validate` | Both overlays render and pass the Kubernetes schema (kubeconform, strict) |
| `make policy-test` | Kyverno policies accept a hardened pod and reject an insecure one |
| `make tf-validate` | Terraform format and validation without credentials |
| CI `iac.yml` | All of the above + CRD schema validation, Trivy config scan, Checkov |

## Design decisions

Short version below, full records in [`docs/adr`](docs/adr).

| Decision | Why | Accepted trade-off |
|----------|-----|--------------------|
| Pull-based GitOps ([ADR-001](docs/adr/001-gitops-with-argocd.md)) | CI never holds cluster credentials; Git is the audit log | One more component to operate |
| Keyless identities ([ADR-002](docs/adr/002-keyless-identities.md)) | Nothing to leak or rotate | Correct OIDC subjects become security-critical config |
| Sign + verify images ([ADR-003](docs/adr/003-supply-chain.md)) | Only CI-built, scanned images run | Admission depends on Sigstore availability |
| Kyverno over Gatekeeper ([ADR-004](docs/adr/004-policy-as-code-kyverno.md)) | YAML policies readable by app teams, testable in CI | Less expressive than Rego |
| Burn-rate alerts ([ADR-005](docs/adr/005-slo-burn-rate-alerts.md)) | Alerts follow user impact | Noisy at very low traffic |

## Limitations and next steps

- The service uses an in-memory store; a real workload would add PostgreSQL (CloudNativePG or
  Azure Database for PostgreSQL with Entra ID auth).
- The AKS API server and Key Vault have public endpoints limited to `allowed_ip_ranges` and the
  cluster egress IP; production would use a private cluster and private endpoints (Checkov reports
  these). The Terraform code is validated in CI but has not been applied to a subscription.
- No ingress/TLS manifest yet (cert-manager + ingress-nginx is the next step).
- Slow-burn SLO alert and Alertmanager routing are not configured.

## License

MIT
