# ADR-001: GitOps with Argo CD

**Status:** accepted

## Context
Deployments must be reproducible and auditable. A CI job with cluster-admin credentials that runs
`kubectl apply` is a powerful non-human identity with network access to the API server.

## Options
1. CI pushes to the cluster (`kubectl`/`helm` from GitHub Actions).
2. Pull-based GitOps with Argo CD; CI only changes Git.
3. Flux CD.

## Decision
Option 2. CI builds, scans and signs the image, then commits the new tag to the `dev` overlay.
Argo CD reconciles the cluster from Git. `dev` syncs automatically; `prod` syncs manually after a
reviewed pull request that bumps the prod overlay.

## Consequences
- The cluster pulls; CI needs no cluster credentials. Git history is the deployment log.
- Drift is detected and reverted (`selfHeal`).
- Cost: Argo CD is another component to run and secure. Flux would be lighter, but Argo CD's UI
  makes the state visible to people who do not live in `kubectl`.
- An `AppProject` restricts the source repo and target namespace so a mistake in one manifest
  cannot deploy cluster-wide resources.
