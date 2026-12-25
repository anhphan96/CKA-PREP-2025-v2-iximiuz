#!/bin/bash
helm uninstall argocd -n argocd >/dev/null 2>&1 || true
kubectl delete ns argocd --ignore-not-found
helm repo remove argocd >/dev/null 2>&1 || true
rm -f /root/argo-helm.yaml
echo "[OK] Question 2 cleanup complete"
