#!/usr/bin/env bash
# Local platform: k3d cluster + Argo CD + Kyverno + kube-prometheus-stack, then the app via GitOps.
set -euo pipefail

CLUSTER=${CLUSTER:-sgp}
need() { command -v "$1" >/dev/null || { echo "missing: $1"; exit 1; }; }
for t in k3d kubectl helm docker; do need "$t"; done

k3d cluster create "$CLUSTER" --agents 1 --wait --k3s-arg "--disable=traefik@server:0" || true
kubectl config use-context "k3d-$CLUSTER"

helm repo add argo https://argoproj.github.io/argo-helm >/dev/null
helm repo add kyverno https://kyverno.github.io/kyverno >/dev/null
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts >/dev/null
helm repo update >/dev/null

helm upgrade --install kyverno kyverno/kyverno -n kyverno --create-namespace --wait
helm upgrade --install monitoring prometheus-community/kube-prometheus-stack -n monitoring --create-namespace \
  --set grafana.adminPassword=admin --set prometheus.prometheusSpec.serviceMonitorSelectorNilUsesHelmValues=false --wait
helm upgrade --install argocd argo/argo-cd -n argocd --create-namespace --wait

# Signature verification needs images built by CI; skip it locally.
kubectl apply -f platform/policies/require-pod-hardening.yaml -f platform/policies/disallow-latest-and-require-limits.yaml
kubectl apply -f platform/argocd/project.yaml -f platform/argocd/applicationset.yaml

echo
echo "Argo CD:  kubectl -n argocd port-forward svc/argocd-server 8443:443"
echo "          password: kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d"
echo "Grafana:  kubectl -n monitoring port-forward svc/monitoring-grafana 3000:80  (admin/admin)"
