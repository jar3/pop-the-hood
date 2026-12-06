#!/usr/bin/env bash
# Checks that the HPA opens more pods under load.
# Prueba que el HPA abre más pods con carga.
set -euo pipefail
cd "$(dirname "$0")"

NS="lab-$(basename "$PWD")"
kubectl create namespace "$NS"
trap 'kubectl delete namespace "$NS" --wait=false >/dev/null' EXIT
k() { kubectl -n "$NS" "$@"; }
wait_for() { local n=$2; for _ in $(seq 1 "$n"); do eval "$1" && return 0; sleep 5; done; echo "timeout: $1" >&2; return 1; }

kubectl apply -k manifests/metrics-server
kubectl -n kube-system rollout status deployment/metrics-server --timeout=180s

k apply -f manifests/app/
k rollout status deployment/web --timeout=120s
# The HPA reads the CPU once metrics-server has data.
wait_for '[[ -n "$(k get hpa web -o jsonpath="{.status.currentMetrics[0].resource.current.averageUtilization}")" ]]' 36

k apply -f manifests/load.yaml
wait_for '[[ "$(k get hpa web -o jsonpath="{.status.desiredReplicas}")" -ge 2 ]]' 48
k get hpa web
echo "hpa OK"
