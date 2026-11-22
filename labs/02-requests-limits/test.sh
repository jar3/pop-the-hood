#!/usr/bin/env bash
# Checks QoS, OOMKilled, Pending for lack of room and in-place resize.
# Prueba QoS, OOMKilled, Pending por falta de lugar y resize sin reinicio.
set -euo pipefail
cd "$(dirname "$0")"

NS="lab-$(basename "$PWD")"
kubectl create namespace "$NS"
trap 'kubectl delete namespace "$NS" --wait=false >/dev/null' EXIT
k() { kubectl -n "$NS" "$@"; }
wait_for() { for _ in $(seq 1 60); do eval "$1" && return 0; sleep 2; done; echo "timeout: $1" >&2; return 1; }

k apply -f manifests/

# 1. requests = limits -> Guaranteed.
k wait --for=condition=Ready pod/reserved --timeout=60s
[[ "$(k get pod reserved -o jsonpath='{.status.qosClass}')" == "Guaranteed" ]]

# 2. Past the memory limit -> OOMKilled.
wait_for '[[ "$(k get pod greedy -o jsonpath="{.status.containerStatuses[0].state.terminated.reason}")" == "OOMKilled" ]]'

# 3. Bigger than any node -> Pending, Unschedulable.
wait_for '[[ "$(k get pod too-big -o jsonpath="{.status.conditions[?(@.type==\"PodScheduled\")].reason}")" == "Unschedulable" ]]'

# 4. In-place resize (stable since Kubernetes 1.35): more CPU, no restart.
k patch pod reserved --subresource resize --patch \
  '{"spec":{"containers":[{"name":"app","resources":{"requests":{"cpu":"200m"},"limits":{"cpu":"200m"}}}]}}'
wait_for '[[ "$(k get pod reserved -o jsonpath="{.status.containerStatuses[0].resources.limits.cpu}")" == "200m" ]]'
[[ "$(k get pod reserved -o jsonpath='{.status.containerStatuses[0].restartCount}')" == "0" ]]
echo "requests/limits OK"
