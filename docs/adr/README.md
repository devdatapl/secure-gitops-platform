# Architecture Decision Records

| ADR | Decision |
|-----|----------|
| [001](001-gitops-with-argocd.md) | GitOps with Argo CD instead of `kubectl apply` from CI |
| [002](002-keyless-identities.md) | No static secrets for non-human identities: OIDC and workload identity federation |
| [003](003-supply-chain.md) | Scan, SBOM and keyless signing in CI, enforced at admission |
| [004](004-policy-as-code-kyverno.md) | Kyverno for admission policies, tested in CI |
| [005](005-slo-burn-rate-alerts.md) | Alert on SLO burn rate, not on raw error counts |
