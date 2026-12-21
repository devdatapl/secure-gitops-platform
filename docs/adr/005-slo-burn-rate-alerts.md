# ADR-005: SLO burn-rate alerting

**Status:** accepted

## Decision
SLO: 99.5 % of requests return non-5xx over 30 days. Page when the error budget burns 14.4× faster
than allowed in both the 5-minute and 1-hour window (multi-window, multi-burn-rate alert from the
Google SRE Workbook). p95 latency > 300 ms for 10 minutes opens a ticket, not a page.

## Why
Static thresholds ("> 5 errors/min") page at night for harmless spikes and miss slow degradation.
Burn rate ties alerts to user impact.

## Trade-offs
- Low traffic makes ratios noisy; `clamp_min` avoids division by zero but not noise.
- Only one fast-burn alert is defined; a slow-burn (6×, 6 h) alert is the next step.
