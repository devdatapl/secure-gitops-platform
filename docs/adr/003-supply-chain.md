# ADR-003: Supply-chain controls

**Status:** accepted

## Decision
Per commit on `main`: build → Trivy scan (fail on fixable HIGH/CRITICAL) → SBOM (SPDX via Syft)
→ push → cosign keyless signature + SBOM attestation. Kyverno `verify-image-signature` admits only
images signed by this repository's workflow on `main`.

## Alternatives
- Scan only in the registry: findings arrive after the image is already deployable.
- Notary v2 / key-based cosign: requires managing a signing key, which ADR-002 avoids.

## Trade-offs
- `ignore-unfixed` lets known but unfixable CVEs through; they are visible in the SARIF report in
  GitHub code scanning and must be triaged.
- Admission depends on Rekor availability; the webhook timeout is 30 s and the policy fails closed.
- Base image is `python:3.12-slim`, not distroless, to keep debugging possible; distroless would
  reduce the CVE surface further.
