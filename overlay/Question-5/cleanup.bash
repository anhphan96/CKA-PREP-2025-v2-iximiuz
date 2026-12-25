#!/bin/bash
kubectl delete ns autoscale --ignore-not-found
if [[ ! -f /root/.cka-v2/q10-had-ms ]]; then
  kubectl delete -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml --ignore-not-found
fi
rm -f /root/.cka-v2/q10-had-ms
echo "[OK] Question 5 cleanup complete"
