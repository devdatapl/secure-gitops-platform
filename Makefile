.PHONY: help test lint up down k8s-validate policy-test tf-validate cluster clean

help: ## Show targets
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-14s %s\n", $$1, $$2}'

lint: ## Lint the service
	cd app && ruff check . && ruff format --check .

test: ## Unit tests
	cd app && pytest -q

up: ## Local stack: API :8080, Prometheus :9090, Grafana :3000
	docker compose up --build -d

down: ## Stop local stack
	docker compose down -v

k8s-validate: ## Render overlays and validate against Kubernetes schemas
	@for env in dev prod; do kustomize build deploy/k8s/overlays/$$env | kubeconform -strict -summary -; done

policy-test: ## Kyverno policy unit tests
	kyverno test platform/policies/tests

tf-validate: ## Terraform fmt + validate (no backend, no credentials)
	cd infra/terraform/azure && terraform fmt -check && terraform init -backend=false && terraform validate

cluster: ## Full local platform on k3d (Argo CD, Kyverno, Prometheus)
	./scripts/bootstrap-k3d.sh

clean: ## Delete the k3d cluster
	k3d cluster delete sgp
