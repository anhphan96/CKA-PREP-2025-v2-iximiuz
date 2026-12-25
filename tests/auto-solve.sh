#!/bin/bash
# Reference solutions, used by the self-test (do not peek while practicing :)
set -uo pipefail
N=$1
S=/root/.cka-v2
SSH="ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10"
W=$(kubectl get nodes -l '!node-role.kubernetes.io/control-plane' -o name | sort | sed -n 1p | cut -d/ -f2)
case $N in
1) PSC=$(kubectl get pv mariadb-pv -o jsonpath='{.spec.storageClassName}')
   kubectl patch pv mariadb-pv --type json -p '[{"op":"remove","path":"/spec/claimRef"}]' 2>/dev/null
   kubectl apply -f - <<EOF
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: mariadb
  namespace: mariadb
spec:
  accessModes: ["ReadWriteOnce"]
  resources:
    requests:
      storage: 250Mi
  storageClassName: "$PSC"
EOF
   sed -i 's/claimName: ""/claimName: mariadb/' /root/mariadb-deploy.yaml
   kubectl apply -f /root/mariadb-deploy.yaml
   kubectl -n mariadb rollout status deploy mariadb --timeout=180s ;;
2) kubectl create ns argocd
   helm repo add argocd https://argoproj.github.io/argo-helm
   helm repo update argocd
   helm template argocd argocd/argo-cd --version 7.7.3 --set crds.install=false --namespace argocd > /root/argo-helm.yaml ;;
3) kubectl patch deploy wordpress --type strategic -p '{"spec":{"template":{"spec":{
     "volumes":[{"name":"log","emptyDir":{}}],
     "containers":[{"name":"wordpress","volumeMounts":[{"name":"log","mountPath":"/var/log"}]},
                   {"name":"sidecar","image":"busybox:stable","command":["/bin/sh","-c","tail -F /var/log/wordpress.log"],
                    "volumeMounts":[{"name":"log","mountPath":"/var/log"}]}]}}}}'
   kubectl rollout status deploy wordpress --timeout=180s ;;
4) kubectl scale deploy wordpress --replicas 0
   R='{"requests":{"cpu":"100m","memory":"128Mi"},"limits":{"cpu":"200m","memory":"256Mi"}}'
   kubectl patch deploy wordpress --type json -p "[
     {\"op\":\"add\",\"path\":\"/spec/template/spec/initContainers/0/resources\",\"value\":$R},
     {\"op\":\"add\",\"path\":\"/spec/template/spec/containers/0/resources\",\"value\":$R}]"
   kubectl scale deploy wordpress --replicas 3
   kubectl rollout status deploy wordpress --timeout=300s ;;
5) kubectl apply -f - <<'EOF'
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: apache-server
  namespace: autoscale
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: apache-deployment
  minReplicas: 1
  maxReplicas: 4
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 50
  behavior:
    scaleDown:
      stabilizationWindowSeconds: 30
EOF
   ;;
6) kubectl get crd | grep cert-manager > /root/resources.yaml
   kubectl explain certificate.spec.subject > /root/subject.yaml ;;
7) MAX=$(kubectl get pc -o jsonpath='{range .items[*]}{.metadata.name}={.value}{"\n"}{end}' | grep -v '^system-' | cut -d= -f2 | sort -n | tail -1)
   kubectl create priorityclass high-priority --value=$((MAX - 1)) --description="high priority"
   kubectl -n priority patch deploy busybox-logger -p '{"spec":{"template":{"spec":{"priorityClassName":"high-priority"}}}}'
   kubectl -n priority rollout status deploy busybox-logger --timeout=120s ;;
8) kubectl create -f https://raw.githubusercontent.com/projectcalico/calico/v3.28.2/manifests/tigera-operator.yaml
    if [[ "$(cat $S/q11-mode 2>/dev/null)" == "flannel" ]]; then
      kubectl -n tigera-operator wait deploy tigera-operator --for=condition=Available --timeout=180s
      timeout 120 bash -c 'until kubectl get crd installations.operator.tigera.io >/dev/null 2>&1; do sleep 3; done'
      kubectl create -f https://raw.githubusercontent.com/projectcalico/calico/v3.28.2/manifests/custom-resources.yaml
    fi ;;
9) H=$(cat $S/q13-host)
    $SSH "$H" bash -s <<'EOF'
dpkg -i /root/cri-dockerd.deb
systemctl enable --now cri-docker.service
modprobe br_netfilter; modprobe nf_conntrack
sysctl -w net.bridge.bridge-nf-call-iptables=1 net.ipv6.conf.all.forwarding=1 net.ipv4.ip_forward=1 net.netfilter.nf_conntrack_max=131072
EOF
    ;;
10) kubectl taint node "$W" PERMISSION=granted:NoSchedule --overwrite
    kubectl apply -f - <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: tolerant
spec:
  nodeSelector:
    kubernetes.io/hostname: $W
  tolerations:
  - key: PERMISSION
    operator: Equal
    value: granted
    effect: NoSchedule
  containers:
  - name: nginx
    image: nginx:alpine
EOF
    kubectl wait pod tolerant --for=condition=Ready --timeout=120s ;;
11) kubectl apply -f - <<'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: web-gateway
spec:
  gatewayClassName: nginx-class
  listeners:
  - name: https
    protocol: HTTPS
    port: 443
    hostname: gateway.web.k8s.local
    tls:
      mode: Terminate
      certificateRefs:
      - kind: Secret
        name: web-tls
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: web-route
spec:
  parentRefs:
  - name: web-gateway
  hostnames:
  - gateway.web.k8s.local
  rules:
  - matches:
    - path:
        type: PathPrefix
        value: /
    backendRefs:
    - name: web-service
      port: 80
EOF
   ;;
12) kubectl -n echo-sound expose deploy echo --name echo-service --type NodePort --port 8080 --target-port 8080
   kubectl apply -f - <<'EOF'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: echo
  namespace: echo-sound
spec:
  rules:
  - host: example.org
    http:
      paths:
      - path: /echo
        pathType: Prefix
        backend:
          service:
            name: echo-service
            port:
              number: 8080
EOF
   kubectl -n echo-sound rollout status deploy echo --timeout=120s ;;
13) kubectl apply -f /root/network-policies/network-policy-3.yaml ;;
14) kubectl apply -f - <<'EOF'
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: local-storage
provisioner: rancher.io/local-path
volumeBindingMode: WaitForFirstConsumer
EOF
   kubectl patch sc local-storage -p '{"metadata":{"annotations":{"storageclass.kubernetes.io/is-default-class":"true"}}}'
   for SC in $(kubectl get sc -o name | grep -v local-storage); do
     kubectl patch "$SC" -p '{"metadata":{"annotations":{"storageclass.kubernetes.io/is-default-class":"false"}}}'
   done ;;
15) sed -i 's/:2380/:2379/g' /etc/kubernetes/manifests/kube-apiserver.yaml
    timeout 240 bash -c 'until kubectl get --raw=/readyz >/dev/null 2>&1; do sleep 5; done' ;;
16) kubectl -n relative patch deploy nodeport-deployment --type json -p '[{"op":"add","path":"/spec/template/spec/containers/0/ports","value":[{"containerPort":80,"name":"http","protocol":"TCP"}]}]'
    kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Service
metadata:
  name: nodeport-service
  namespace: relative
spec:
  type: NodePort
  selector:
    app: nodeport-deployment
  ports:
  - port: 80
    targetPort: 80
    nodePort: 30080
    protocol: TCP
EOF
    kubectl -n relative rollout status deploy nodeport-deployment --timeout=120s ;;
17) kubectl -n nginx-static get cm nginx-config -o yaml | sed 's/ssl_protocols TLSv1.2 TLSv1.3;/ssl_protocols TLSv1.3;/' | kubectl apply -f -
    kubectl -n nginx-static rollout restart deploy nginx-static
    kubectl -n nginx-static rollout status deploy nginx-static --timeout=120s
    IP=$(kubectl -n nginx-static get svc nginx-static -o jsonpath='{.spec.clusterIP}')
    sed -i '/ckaquestion\.k8s\.local/d' /etc/hosts
    echo "$IP ckaquestion.k8s.local" >> /etc/hosts ;;
18) kubectl patch deployment resource-app -n patch-ns --type=strategic \
     -p '{"spec":{"template":{"spec":{"containers":[{"name":"nginx","resources":{"limits":{"cpu":"500m","memory":"512Mi"}}}]}}}}'
    kubectl -n patch-ns rollout status deploy resource-app --timeout=120s ;;
19) kubectl -n relative-fawn set resources deployment/wordpress --containers=wordpress --requests=cpu=250m,memory=300Mi
    kubectl -n relative-fawn rollout status deploy wordpress --timeout=180s ;;
*) echo "no solution for $N"; exit 1 ;;
esac
