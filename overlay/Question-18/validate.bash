#!/bin/bash
source "$(dirname "$0")/../lib.bash"
header "18: kubectl patch"
r() { kubectl -n patch-ns get deploy resource-app -o jsonpath="{.spec.template.spec.containers[?(@.name==\"nginx\")].resources.$1}"; }
export -f r
check "Deployment resource-app exists in patch-ns" kubectl -n patch-ns get deploy resource-app
check "nginx CPU limit is 500m" bash -c '[[ "$(r limits.cpu)" == "500m" ]]'
check "nginx memory limit is 512Mi" bash -c '[[ "$(r limits.memory)" == "512Mi" ]]'
check "requests unchanged (cpu 100m, memory 128Mi)" \
  bash -c '[[ "$(r requests.cpu)" == "100m" && "$(r requests.memory)" == "128Mi" ]]'
# kubectl records which command changed the object in managedFields
check "changed with kubectl patch (managedFields has manager kubectl-patch)" \
  bash -c 'kubectl -n patch-ns get deploy resource-app --show-managed-fields -o jsonpath="{.metadata.managedFields[*].manager}" | grep -qw kubectl-patch'
check "not changed with kubectl edit" \
  bash -c '! kubectl -n patch-ns get deploy resource-app --show-managed-fields -o jsonpath="{.metadata.managedFields[*].manager}" | grep -qw kubectl-edit'
check "2 replicas available (waits up to 120s)" \
  env T="$(w 120)" bash -c 'kubectl -n patch-ns rollout status deploy resource-app --timeout="${T}s" >/dev/null && [[ "$(kubectl -n patch-ns get deploy resource-app -o jsonpath="{.status.availableReplicas}")" == "2" ]]'
footer
