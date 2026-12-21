# Runbook: inventory-api

## InventoryApiErrorBudgetFastBurn
1. Open Grafana dashboard *inventory-api: golden signals*. Which route returns 5xx?
2. `kubectl -n inventory get pods` and `kubectl -n inventory logs deploy/inventory-api --since=15m`.
3. Was there a deploy? Argo CD → *inventory-api-dev/prod* → History.
4. Roll back: revert the image-tag commit in Git (`git revert <sha>`). Argo CD syncs the previous
   version. Do not `kubectl edit` in prod: self-heal will undo it.
5. Write a short post-incident note: impact, timeline, root cause, follow-up.

## Pod rejected by admission
`kubectl -n inventory describe rs` shows the Kyverno message. Typical causes: unsigned image
(built outside CI), `:latest` tag, missing limits. Fix the manifest in Git, never disable the policy.
