# 02 · Requests and limits · Requests y limits

- **Post:** [LinkedIn](https://www.linkedin.com/feed/update/urn:li:activity:7530260233806516224/)
- **Topic · Tema:** Kubernetes
- **Level · Nivel:** beginner · inicial
- **Time · Tiempo:** ~15 min

## The analogy · La analogía

**EN** · *Requests* are the table you reserve: the restaurant (the scheduler) only seats you where there's a free table of that size. *Limits* are the cap of the open bar: go past the CPU cap and you're served slower; go past the memory cap and you're kicked out.

**ES** · Los *requests* son la mesa que reservás: el restaurante (el scheduler) solo te sienta donde hay una mesa libre de ese tamaño. Los *limits* son el tope de la barra libre: si te pasás del tope de CPU, te atienden más lento; si te pasás del de memoria, te echan.

## What you'll learn · Qué vas a aprender

- EN · How requests decide **where** a pod runs and limits decide **how much** it can use.
- EN · What `OOMKilled` and `Pending` mean, and the QoS class (Guaranteed, Burstable, BestEffort).
- EN · How to change CPU and memory of a running pod without restarting it (stable since Kubernetes 1.35).
- ES · Cómo los requests deciden **dónde** corre un pod y los limits **cuánto** puede usar.
- ES · Qué significan `OOMKilled` y `Pending`, y la clase QoS (Guaranteed, Burstable, BestEffort).
- ES · Cómo cambiar la CPU y la memoria de un pod andando sin reiniciarlo (estable desde Kubernetes 1.35).

## Steps · Pasos

1. Create the cluster and apply the manifests · Crear el cluster y aplicar los manifiestos:

   ```sh
   kind create cluster --name pop-the-hood
   kubectl apply -f manifests/
   kubectl get pods
   ```

2. **The well-behaved customer · El cliente educado:** `reserved` asks for the same it can use (requests = limits).

   ```sh
   kubectl get pod reserved -o jsonpath='{.status.qosClass}{"\n"}'   # Guaranteed
   ```

3. **The one who drank past the cap · El que se pasó del tope:** `greedy` eats memory until it hits 64Mi.

   ```sh
   kubectl get pod greedy   # STATUS OOMKilled
   kubectl get pod greedy -o jsonpath='{.status.containerStatuses[0].state.terminated.reason}{"\n"}'
   ```

4. **The table for 1000 · La mesa para 1000:** `too-big` requests 1000 CPUs. No node has them.

   ```sh
   kubectl get pod too-big          # Pending
   kubectl describe pod too-big     # Events: Insufficient cpu
   ```

## Break it on purpose · Rompelo a propósito

**Resize without restarting · Cambiar el tamaño sin reiniciar**

```sh
kubectl patch pod reserved --subresource resize --patch \
  '{"spec":{"containers":[{"name":"app","resources":{"requests":{"cpu":"200m"},"limits":{"cpu":"200m"}}}]}}'
kubectl get pod reserved -o jsonpath='{.status.containerStatuses[0].resources}{"\n"}'
kubectl get pod reserved   # RESTARTS 0
```

**EN** · Before Kubernetes 1.35 (beta since 1.33), changing resources meant recreating the pod. Now CPU and memory can change in place.
**ES** · Antes de Kubernetes 1.35 (en beta desde la 1.33), cambiar recursos era recrear el pod. Ahora la CPU y la memoria cambian en el lugar.

**Your turn · Te toca:** remove the limits from `reserved`. Which QoS class does it get? Who gets killed first when the node runs out of memory? · Sacale los limits a `reserved`. ¿Qué clase QoS le toca? ¿A quién matan primero cuando el nodo se queda sin memoria?

## Clean up · Limpiar

```sh
kind delete cluster --name pop-the-hood
```

## What you learned · Qué aprendiste

- EN · Requests are for the scheduler; limits are enforced on the node.
- EN · Too much CPU = throttling (slower). Too much memory = `OOMKilled`.
- EN · A request nobody can satisfy leaves the pod `Pending` forever, without an error in the pod itself: look at the events.
- ES · Los requests son para el scheduler; los limits se aplican en el nodo.
- ES · Mucha CPU = throttling (más lento). Mucha memoria = `OOMKilled`.
- ES · Un request que nadie puede cumplir deja el pod `Pending` para siempre, sin error en el pod: hay que mirar los eventos.

**Docs:** [Resource Management for Pods and Containers](https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/) · [Resize CPU and Memory Resources assigned to Containers](https://kubernetes.io/docs/tasks/configure-pod-container/resize-container-resources/) · [In-Place Pod Resize Graduates to Stable](https://kubernetes.io/blog/2025/12/19/kubernetes-v1-35-in-place-pod-resize-ga/)

## Test · Prueba

`test.sh` checks Guaranteed, OOMKilled, Pending (Unschedulable) and the resize without restart. · `test.sh` prueba Guaranteed, OOMKilled, Pending (Unschedulable) y el resize sin reinicio.
