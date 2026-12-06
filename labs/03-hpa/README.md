# 03 · HPA: open more cashiers when there's a queue · HPA: abrir más cajas cuando hay cola

- **Post:** [LinkedIn](https://www.linkedin.com/feed/update/urn:li:share:7535328382180528128/)
- **Topic · Tema:** Kubernetes
- **Level · Nivel:** intermediate · intermedio
- **Time · Tiempo:** ~20 min

## The analogy · La analogía

**EN** · A supermarket with one cashier. A supervisor watches how busy the cashiers are: when they're working at more than half their capacity on average, they open another one, up to five. When the queue is gone, they close them again. The HPA (Horizontal Pod Autoscaler) is that supervisor; metrics-server is the one who counts how busy each cashier is.

**ES** · Un súper con una sola caja. Un supervisor mira qué tan ocupadas están las cajas: cuando en promedio trabajan a más de la mitad de su capacidad, abre otra, hasta cinco. Cuando se va la cola, las cierra. El HPA (Horizontal Pod Autoscaler, el escalador automático horizontal) es ese supervisor; metrics-server es el que cuenta qué tan ocupada está cada caja.

## What you'll learn · Qué vas a aprender

- EN · Why the HPA needs metrics-server and CPU **requests** (the percentage is over what was reserved).
- EN · How it scales up and how `behavior` controls how fast it scales down.
- ES · Por qué el HPA necesita metrics-server y **requests** de CPU (el porcentaje es sobre lo reservado).
- ES · Cómo escala para arriba y cómo `behavior` controla qué tan rápido baja.

## Steps · Pasos

1. Create the cluster and install metrics-server · Crear el cluster e instalar metrics-server:

   ```sh
   kind create cluster --name pop-the-hood
   kubectl apply -k manifests/metrics-server
   kubectl -n kube-system rollout status deployment/metrics-server
   ```

   **EN** · `--kubelet-insecure-tls` is added only because kind's certificates are self-signed. Don't use it in a real cluster.
   **ES** · `--kubelet-insecure-tls` se agrega solo porque los certificados de kind son autofirmados. No lo uses en un cluster real.

2. Deploy the app and the HPA, and wait about a minute for the first metrics · Desplegar la app y el HPA, y esperar un minuto a las primeras métricas:

   ```sh
   kubectl apply -f manifests/app/
   kubectl get hpa web -w      # TARGETS: cpu: 0%/50%
   ```

3. Bring the queue · Traer la cola:

   ```sh
   kubectl apply -f manifests/load.yaml
   kubectl get hpa web -w      # TARGETS goes up, then REPLICAS
   ```

4. Send the queue home and watch it close cashiers after 30 seconds · Mandar la cola a casa y ver cómo cierra cajas a los 30 segundos:

   ```sh
   kubectl delete -f manifests/load.yaml
   kubectl get hpa web -w
   ```

## Break it on purpose · Rompelo a propósito

**EN** · Remove `requests` from `manifests/app/01-web.yaml` and apply it again. What does `kubectl describe hpa web` say? Without requests there's no 100%, so there's no percentage.

**ES** · Sacá los `requests` de `manifests/app/01-web.yaml` y aplicalo de nuevo. ¿Qué dice `kubectl describe hpa web`? Sin requests no hay 100%, así que no hay porcentaje.

**Your turn · Te toca:** remove the `behavior` block. How long does it take to scale down now? (Default: 5 minutes.) · Sacá el bloque `behavior`. ¿Cuánto tarda ahora en bajar? (Por defecto: 5 minutos.)

## Clean up · Limpiar

```sh
kind delete cluster --name pop-the-hood
```

## What you learned · Qué aprendiste

- EN · HPA = metrics + requests + a target. Missing any of them, it doesn't scale.
- EN · Scaling up is fast; scaling down waits on purpose, so it doesn't flap.
- EN · The HPA adds pods, not nodes. If the cluster is full, the new pods stay `Pending`: that's the cluster autoscaler's job.
- ES · HPA = métricas + requests + un objetivo. Si falta uno, no escala.
- ES · Subir es rápido; bajar espera a propósito, para no estar abriendo y cerrando cajas.
- ES · El HPA agrega pods, no nodos. Si el cluster está lleno, los pods nuevos quedan `Pending`: eso es trabajo del cluster autoscaler.

**Docs:** [Horizontal Pod Autoscaling](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/) · [HPA walkthrough](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale-walkthrough/) · [metrics-server](https://github.com/kubernetes-sigs/metrics-server)

## Test · Prueba

`test.sh` installs metrics-server, applies the load and checks that the HPA asks for 2 or more pods. · `test.sh` instala metrics-server, aplica la carga y prueba que el HPA pide 2 o más pods.
