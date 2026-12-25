#!/bin/bash
kubectl delete httproute web-route --ignore-not-found 2>/dev/null
kubectl delete gateway web-gateway --ignore-not-found 2>/dev/null
kubectl delete ingress web --ignore-not-found
kubectl delete deploy web-deployment --ignore-not-found
kubectl delete svc web-service --ignore-not-found
kubectl delete secret web-tls --ignore-not-found
rm -f /root/tls.crt /root/tls.key
kubectl delete gatewayclass nginx-class --ignore-not-found 2>/dev/null
if [[ ! -f /root/.cka-v2/q3-had-gwapi ]]; then
  kubectl get crd -o name | grep 'gateway.networking.k8s.io' | xargs -r kubectl delete --ignore-not-found
fi
rm -f /root/.cka-v2/q3-had-gwapi
echo "[OK] Question 11 cleanup complete"
