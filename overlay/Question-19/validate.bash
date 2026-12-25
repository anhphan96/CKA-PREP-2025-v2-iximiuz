#!/bin/bash
source "$(dirname "$0")/../lib.bash"
header "19: Size resource requests"
c() { kubectl -n relative-fawn get deploy wordpress -o jsonpath="{.spec.template.spec.containers[?(@.name==\"wordpress\")].resources.$1}"; }
export -f c
# quantities -> millicores / MiB
cpu_m() { local v=$1; [[ $v == *m ]] && echo "${v%m}" || awk -v x="$v" 'BEGIN{printf "%d", x*1000}'; }
mem_mi() { local v=$1; case $v in *Gi) echo $(( ${v%Gi} * 1024 ));; *Mi) echo "${v%Mi}";; *Ki) echo $(( ${v%Ki} / 1024 ));;
  *G) echo $(( ${v%G} * 1000000000 / 1048576 ));; *M) echo $(( ${v%M} * 1000000 / 1048576 ));; *) echo $(( v / 1048576 ));; esac; }
export -f cpu_m mem_mi
check "Deployment wordpress in relative-fawn has 3 replicas" \
  bash -c '[[ "$(kubectl -n relative-fawn get deploy wordpress -o jsonpath="{.spec.replicas}")" == "3" ]]'
check "limits unchanged (cpu 300m, memory 500Mi)" bash -c '[[ "$(c limits.cpu)" == "300m" && "$(c limits.memory)" == "500Mi" ]]'
check "CPU request raised above 100m and not above the limit" \
  bash -c 'v=$(cpu_m "$(c requests.cpu)"); (( v > 100 && v <= 300 ))'
check "memory request raised above 100Mi and not above the limit" \
  bash -c 'v=$(mem_mi "$(c requests.memory)"); (( v > 100 && v <= 500 ))'
check "all 3 Pods are Running and Ready (waits up to 180s)" \
  kubectl -n relative-fawn rollout status deploy wordpress --timeout=$(w 180)s
check "no Pending Pods in relative-fawn" \
  bash -c '[[ -z "$(kubectl -n relative-fawn get pods --field-selector=status.phase=Pending --no-headers 2>/dev/null)" ]]'
footer
