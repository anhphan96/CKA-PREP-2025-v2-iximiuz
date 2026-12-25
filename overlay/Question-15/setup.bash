#!/bin/bash
set -e
S=/root/.cka-v2; mkdir -p $S
cp /etc/kubernetes/manifests/kube-apiserver.yaml $S/q14-kube-apiserver.yaml
cd /root && bash "$UPSTREAM_DIR/Question-15/LabSetUp.bash" || true
grep -q ':2380' /etc/kubernetes/manifests/kube-apiserver.yaml
