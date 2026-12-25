#!/bin/bash
kubectl delete ns patch-ns --ignore-not-found
rm -f /tmp/cka-q18-audit.log /tmp/cka-q18-hook.bash /root/deployment.yaml /root/patch.yaml
echo "[OK] Question 18 cleanup complete"
