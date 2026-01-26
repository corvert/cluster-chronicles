# Kubernetes Architecture


### 1. Student demonstrates understanding of key Kubernetes architecture components

Student should be able to describe the roles of the API server, etcd, controller manager, scheduler, kubelet.

**Answer:**

**API Server:**
- Central management point
- Exposes Kubernetes API (REST)
- Validates and processes requests
- Only component that talks to etcd

**etcd:**
- Distributed key-value store
- Stores cluster state and configuration
- Strongly consistent
- Backup critical for disaster recovery
f
**Controller Manager:**
- Runs controllers (control loops)
- Watches desired state vs actual state
- Examples: ReplicaSet, Deployment, Job controllers
- Makes changes to reach desired state

**Scheduler:**
- Assigns pods to nodes
- Considers: resource requirements, constraints, affinity rules
- Does not run pods (kubelet does)

**Kubelet:**
- Agent on each node
- Manages pod lifecycle
- Reports node/pod status to API server
- Mounts volumes, pulls images

**Test Commands:**
```bash
# Check component status
kubectl get componentstatuses

# View API server
kubectl cluster-info

# etcd members
kubectl -n kube-system get pods -l component=etcd

# Controller manager logs
kubectl -n kube-system logs kube-controller-manager-minikube

# Scheduler decisions
kubectl get events --sort-by=.metadata.creationTimestamp
```

---

### 2. Student can articulate the benefits and drawbacks of using Kubernetes over traditional VM-based deployments

**Answer:**

**Kubernetes Benefits:**
- **Auto-scaling**: HPA, VPA, cluster autoscaler
- **Self-healing**: Automatic restarts, rescheduling
- **Rolling updates**: Zero-downtime deployments
- **Service discovery**: Built-in DNS
- **Load balancing**: Services distribute traffic
- **Resource efficiency**: Better utilization than VMs
- **Declarative config**: Infrastructure as code
- **Portability**: Runs anywhere (cloud, on-prem)

**Kubernetes Drawbacks:**
- **Complexity**: Steep learning curve
- **Overhead**: Additional layer of abstraction
- **Resource usage**: Control plane consumes resources
- **Networking**: More complex than VM networking
- **Debugging**: Harder to troubleshoot issues
- **Stateful apps**: Requires careful design (StatefulSets)
- **Cost**: May be overkill for simple applications

**When to Use VMs:**
- Legacy applications
- Monolithic architecture
- Heavy stateful workloads
- Need kernel-level isolation
- Regulatory requirements

**When to Use Kubernetes:**
- Microservices architecture
- Need auto-scaling
- Cloud-native applications
- Multiple environments (dev/staging/prod)
- High availability requirements

---

### 3. Student can explain the purpose and benefits of using namespaces in Kubernetes

**Answer:**

Namespaces provide virtual clusters within a single physical Kubernetes cluster, creating logical boundaries to organize and isolate resources.

**Purpose:**
- Logical cluster isolation
- Multi-tenancy
- Resource quotas per namespace
- RBAC policies
- Avoid naming conflicts

**Benefits:**
- **Organization**: Separate apps, teams, environments
- **Resource limits**: CPU/memory quotas
- **Access control**: Different permissions per namespace
- **Network policies**: Isolate traffic
- **Default objects**: Default service accounts, secrets

**Example Namespaces:**
```yaml
# Development namespace
apiVersion: v1
kind: Namespace
metadata:
  name: development
  labels:
    environment: dev

---
# Resource quota
apiVersion: v1
kind: ResourceQuota
metadata:
  name: dev-quota
  namespace: development
spec:
  hard:
    requests.cpu: "10"
    requests.memory: 20Gi
    persistentvolumeclaims: "5"
```

**Test Commands:**
```bash
# Create namespace
kubectl create namespace production

# List namespaces
kubectl get namespaces
```

---

### 4. Student can explain the difference between a Deployment and a StatefulSet in Kubernetes and when to use one over the other

**Answer:**

**Deployment:**
**Purpose:** Manages stateless applications where pods are interchangeable and don't need stable identities or persistent storage.
- **Use for**: Stateless applications
- Pods are interchangeable
- Random pod names (web-xxx-yyy)
- No stable network identity
- Any pod can handle any request
- Examples: Web servers, APIs, workers

**StatefulSet:**
**Purpose:** Manages stateful applications that require stable identities, ordered deployment, and persistent storage.
- **Use for**: Stateful applications
- Pods have unique identity
- Predictable names (db-0, db-1, db-2)
- Stable network hostnames
- Ordered deployment/scaling
- Persistent storage per pod
- Examples: Databases, Kafka, ZooKeeper

**Comparison:**

| Feature | Deployment | StatefulSet |
|---------|-----------|-------------|
| Pod naming | Random | Sequential |
| Network identity | No | Yes (db-0.svc) |
| Volume | Shared | Per-pod PVC |
| Scaling order | Parallel | Sequential |
| Rolling update | Any order | Ordered |
| Use case | Stateless | Stateful |

**Examples:**
```yaml
# Deployment (stateless web app)
apiVersion: apps/v1
kind: Deployment
metadata:
  name: frontend
spec:
  replicas: 3
  template:
    spec:
      containers:
      - name: web
        image: nginx

---
# StatefulSet (database cluster)
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: postgres
spec:
  serviceName: postgres
  replicas: 3
  template:
    spec:
      containers:
      - name: postgres
        image: postgres
  volumeClaimTemplates:
  - metadata:
      name: data
    spec:
      accessModes: ["ReadWriteOnce"]
      resources:
        requests:
          storage: 10Gi
```

**Test Commands:**
```bash
# Deploy StatefulSet
kubectl apply -f kubernetes/backend/statefulset.yaml

# Check ordered creation
kubectl get pods -l app=postgres -w

# Access specific pod
kubectl exec -it postgres-0 -- psql -U postgres

# Scale StatefulSet
kubectl scale statefulset postgres --replicas=5
```

---

### 5. Student can describe the Kubernetes networking model and how pods communicate with each other across nodes

**Answer:**

**Networking Principles:**
1. Every pod gets unique IP address
2. Pods can communicate without NAT
3. Nodes can communicate with all pods
4. Agents on nodes can communicate with all pods

**Pod-to-Pod Communication:**

**Same Node:**
- Virtual ethernet bridge (cbr0)
- Direct communication through bridge

**Different Nodes:**
- Overlay network (Calico, Flannel, Weave)
- Encapsulates packets (VXLAN, IPIP)
- Routes through physical network

**Network Flow:**
```
Pod A (10.244.1.5) → Node 1
  ↓
Node 1 CNI → Node 2 CNI (overlay network)
  ↓
Node 2 → Pod B (10.244.2.7)
```

**Service Networking:**
- ClusterIP: Virtual IP for load balancing
- kube-proxy manages iptables rules
- DNS: service.namespace.svc.cluster.local

**Test Commands:**
```bash
# View pod IPs
kubectl get pods -o wide

# Test pod-to-pod communication
kubectl exec pod-a -- curl pod-b:8080

# View network plugin
kubectl get pods -n kube-system | grep -E 'calico|flannel|weave'

# DNS resolution
kubectl run tmp --rm -i --tty --image=busybox -- nslookup kubernetes

# Service endpoints
kubectl get endpoints backend-service
```

---

### 6. Student can explain the purpose of the kube-proxy component in Kubernetes and how it facilitates service load balancing

**Answer:**

*Purpose*

kube-proxy is a network proxy that runs on every node and implements Kubernetes Services, enabling load balancing and connectivity to pods.

*How It Works*

*Service Abstraction:* When you create a Service, it gets a stable virtual IP (ClusterIP). kube-proxy watches the Kubernetes API for Service and Endpoint changes and configures the node to route traffic accordingly.

*Load Balancing:* When traffic hits a Service IP, kube-proxy distributes it across all healthy backend pods using round-robin or random selection. This happens transparently—clients just connect to the Service IP.

**kube-proxy Role:**
- Runs on every node
- Maintains network rules (iptables/IPVS)
- Implements Service abstraction
- Load balances traffic to pod endpoints

**Modes:**

1. **iptables** (default):
   ```bash
   # View iptables rules
   sudo iptables -t nat -L -n | grep KUBE
   ```
   - Creates rules for each Service
   - Round-robin load balancing
   - No health checking (relies on kubelet)

2. **IPVS** (high performance):
   ```bash
   # Enable IPVS mode
   kubectl edit configmap -n kube-system kube-proxy
   # Set mode: ipvs
   ```
   - Uses Linux Virtual Server
   - More efficient for large clusters
   - Multiple load balancing algorithms
   - Better performance

**Service Load Balancing:**
```yaml
apiVersion: v1
kind: Service
metadata:
  name: backend
spec:
  selector:
    app: backend
  ports:
  - port: 80
    targetPort: 5000
  type: ClusterIP  # or NodePort, LoadBalancer
```

**Traffic Flow:**
```
Client → Service ClusterIP (10.96.0.10)
  ↓
kube-proxy (iptables rules)
  ↓
Pod 1 (10.244.1.5:5000)  ← Round-robin
Pod 2 (10.244.2.7:5000)  ← distribution
Pod 3 (10.244.3.9:5000)
```

**Test Commands:**
```bash
# Check kube-proxy mode
kubectl logs -n kube-system kube-proxy-xxx | grep "Using"

# View service
kubectl describe service backend

# Test load balancing
for i in {1..10}; do
  kubectl run test-$i --rm -i --tty --image=busybox -- wget -q -O- backend:80
done

# IPVS rules (if using IPVS mode)
sudo ipvsadm -L -n
```

---

### 7. Student can explain the concept of Kubernetes Operators and how they extend Kubernetes functionality

**Answer:**
Operators are custom controllers that extend Kubernetes to manage complex, stateful applications using domain-specific knowledge. They automate the entire lifecycle of an application—installation, scaling, backup, upgrades, and failure recovery.

**What are Operators:**
- Custom controllers that extend Kubernetes
- Encode operational knowledge
- Manage complex stateful applications
- Automate Day-2 operations (backup, upgrade, scale)

**Components:**
- **Custom Resource Definition (CRD)**: Define custom resources
- **Controller**: Watches CRDs and takes action
- **Operator Pattern**: Application-specific logic

**Example: PostgreSQL Operator**
```yaml
# CRD
apiVersion: acid.zalan.do/v1
kind: postgresql
metadata:
  name: prod-db
spec:
  teamId: "myteam"
  numberOfInstances: 3
  databases:
    myapp: myuser
  postgresql:
    version: "14"
```

**Operator Actions:**
- Deploy PostgreSQL cluster
- Configure replication
- Handle failover
- Perform backups
- Upgrade versions

**Popular Operators:**
- Prometheus Operator
- Cert-Manager
- Elastic Cloud on Kubernetes (ECK)
- Strimzi (Kafka)

**Test Commands:**
```bash
# Install operator (example: Prometheus)
kubectl apply -f https://raw.githubusercontent.com/prometheus-operator/prometheus-operator/main/bundle.yaml

# View CRDs
kubectl get crd | grep monitoring.coreos.com

# Create custom resource
kubectl apply -f - <<EOF
apiVersion: monitoring.coreos.com/v1
kind: Prometheus
metadata:
  name: prometheus
spec:
  replicas: 2
EOF

# Watch operator create resources
kubectl get all -l app.kubernetes.io/name=prometheus
```

---

### 8. Student can explain the limitations of Minikube compared to a production. Kubernetes cluster and identify features that are not available or behave differently

**Answer:**

*Single Node:* Minikube runs everything (control plane + workloads) on one node. Production clusters have multiple nodes for high availability and workload distribution. You can't test node failures, pod rescheduling across nodes, or multi-node networking scenarios.

*No High Availability:* Production clusters have multiple control plane nodes (etcd, API server, scheduler). Minikube has one of everything—if it crashes, your entire "cluster" is down.

**Minikube Limitations:**

1. **Single Node:**
   - No multi-node features
   - Can't test node affinity/anti-affinity
   - No real pod distribution

2. **LoadBalancer Services:**
   - Requires `minikube tunnel`
   - Not true cloud load balancer

3. **Storage:**
   - Limited to hostPath or single PV
   - No distributed storage (Ceph, GlusterFS)

4. **Networking:**
   - Simplified networking model
   - May not reflect production CNI

5. **Performance:**
   - Lower resources
   - Not for stress testing

6. **Features:**
   - No multi-tenancy
   - No dedicated master nodes
   - Limited RBAC scenarios

**Production Kubernetes Has:**
- Multi-node cluster
- High availability control plane
- Cloud provider integration (AWS, GCP, Azure)
- Production-grade networking (Calico, Cilium)
- Distributed storage
- Advanced monitoring/logging
- Security policies
- Cluster autoscaling

**Test Commands:**
```bash
# Minikube profile
minikube profile list

# Tunnel for LoadBalancer
minikube tunnel

# Multi-node simulation (kind)
kind create cluster --config=- <<EOF
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
- role: control-plane
- role: worker
- role: worker
EOF
```

---


### 9. Student can explain the use Kubernetes probes (readiness, liveness, startup) in deployment manifests

**Answer:**

Probes are health checks that tell Kubernetes whether your containers are working properly and ready to handle traffic.

**Probe Types:**
*Liveness Probe:* Checks if the container is running. If it fails, Kubernetes kills and restarts the container. Use this to recover from deadlocks or hung processes.

**1. Liveness Probe:**
Checks if the container is running. If it fails, Kubernetes kills and restarts the container. Use this to recover from deadlocks or hung processes.
- Determines if container is healthy
- Kubelet restarts container if fails
- Use for: Deadlocks, infinite loops

```yaml
livenessProbe:
  httpGet:
    path: /health
    port: 8080
  initialDelaySeconds: 30
  periodSeconds: 10
  failureThreshold: 3
```

**2. Readiness Probe:**
Checks if the container is ready to accept traffic. If it fails, Kubernetes removes the pod from Service endpoints (stops sending traffic) but doesn't restart it. Use this during startup or when temporarily unable to serve requests (like waiting for a database connection).
- Determines if container is ready for traffic
- Removes from Service endpoints if fails
- Use for: Initialization, dependencies

```yaml
readinessProbe:
  httpGet:
    path: /ready
    port: 8080
  initialDelaySeconds: 5
  periodSeconds: 5
```

**3. Startup Probe:**
Checks if the application has started. Disables liveness/readiness checks until startup succeeds. Use this for slow-starting applications to prevent premature kills.
- For slow-starting containers
- Disables other probes until succeeds
- Use for: Long initialization

```yaml
startupProbe:
  httpGet:
    path: /startup
    port: 8080
  failureThreshold: 30
  periodSeconds: 10
```

**Probe Methods:**
- `httpGet`: HTTP GET request
- `tcpSocket`: TCP connection check
- `exec`: Execute command in container

**Example Application:**
```python
# Flask endpoint
@app.route('/health')
def health():
    return {'status': 'healthy'}, 200

@app.route('/ready')
def ready():
    if check_dependencies():
        return {'status': 'ready'}, 200
    return {'status': 'not ready'}, 503
```

**Test Commands:**
```bash
# Deploy with probes
kubectl apply -f kubernetes/backend/deployment.yaml

# Watch probe failures
kubectl describe pod backend-xxx | grep -A5 Liveness

# Simulate failure
kubectl exec backend-xxx -- rm /tmp/healthy

# View events
kubectl get events --sort-by=.metadata.creationTimestamp | grep Unhealthy
```

---

### 10. Student can explain how to implement resource requests and limits for pods and describe what happens if a pod exceeds its memory limit

**Answer:**

**Resource Types:**
- **Requests**: Minimum guaranteed resources
- **Limits**: Maximum allowed resources

```yaml
resources:
  requests:
    memory: "256Mi"
    cpu: "250m"      # 0.25 CPU cores
  limits:
    memory: "512Mi"
    cpu: "500m"
```

**What Happens When:**

**CPU Limit Exceeded:**
- Container is throttled
- Application slows down
- No termination

**Memory Limit Exceeded:**
- Container is OOMKilled
- Pod restarts
- May enter CrashLoopBackOff

**No Requests Set:**
- Pod may be scheduled on overcommitted node
- Performance issues under load

**Requests > Available:**
- Pod stays Pending
- Waits for node with sufficient resources

**Best Practices:**
```yaml
# Production workload
resources:
  requests:
    memory: "1Gi"    # Scheduling decision
    cpu: "500m"
  limits:
    memory: "2Gi"    # OOM kill threshold
    cpu: "2000m"     # Throttling threshold
```

**Test Commands:**
```bash
# Deploy with limits
kubectl apply -f - <<EOF
apiVersion: v1
kind: Pod
metadata:
  name: memory-test
spec:
  containers:
  - name: stress
    image: polinux/stress
    resources:
      limits:
        memory: "200Mi"
      requests:
        memory: "100Mi"
    command: ["stress"]
    args: ["--vm", "1", "--vm-bytes", "250M"]
EOF

# Watch OOMKilled
kubectl get events --watch | grep OOMKilled

# View resource usage
kubectl top pod memory-test

# Describe resource allocation
kubectl describe node | grep -A5 "Allocated resources"
```

---

### 11. Student can explain the purpose of init containers in a pod and provide an example where init containers solve a deployment problem

**Answer:**

**Purpose of Init Containers**
Init containers are specialized containers that run and complete before the main application containers in a pod start. They serve several key purposes:

- Setup and Prerequisites - Prepare the environment before the app runs
- Dependency Waiting - Wait for services/databases to be ready
- Security - Perform operations requiring elevated privileges separately from the app
- Separation of Concerns - Keep initialization logic separate from application code

**Key Characteristics:**

- Run sequentially (one after another) in the order defined
- Must complete successfully before the next init container or main container starts
- If an init container fails, Kubernetes restarts the pod until it succeeds
- Have their own images and can use different tools than the main app

**The Problem**
You have a web application that needs:

- A database to be available before starting
- Database schema migrations to run before the app connects
- Configuration files to be generated from templates

If your app starts before these prerequisites are met, it will crash and restart repeatedly.



**Use Cases:**

1. **Wait for Dependencies:**
```yaml
initContainers:
- name: wait-for-db
  image: busybox
  command: ['sh', '-c', 'until nslookup postgres; do sleep 2; done']
```

2. **Download Configuration:**
```yaml
initContainers:
- name: fetch-config
  image: curlimages/curl
  command: ['curl', '-o', '/config/app.json', 'http://config-server/app.json']
  volumeMounts:
  - name: config
    mountPath: /config
```

3. **Database Migration:**
```yaml
initContainers:
- name: db-migration
  image: myapp:latest
  command: ['python', 'manage.py', 'migrate']
  env:
  - name: DATABASE_URL
    valueFrom:
      secretKeyRef:
        name: db-secret
        key: url
```

4. **Fix Permissions:**
```yaml
initContainers:
- name: fix-perms
  image: busybox
  command: ['sh', '-c', 'chmod -R 777 /data']
  volumeMounts:
  - name: data
    mountPath: /data
```

**Example Problem Solved:**
```yaml
# Backend needs to wait for database
apiVersion: v1
kind: Pod
metadata:
  name: backend
spec:
  initContainers:
  - name: wait-for-postgres
    image: postgres:14
    command:
    - sh
    - -c
    - |
      until pg_isready -h postgres -p 5432; do
        echo "Waiting for postgres..."
        sleep 2
      done
  containers:
  - name: backend
    image: backend:latest
```

**Test Commands:**
```bash
# Deploy with init containers
kubectl apply -f deployment-with-init.yaml

# Watch init container execution
kubectl get pods -w

# View init container logs
kubectl logs backend-xxx -c wait-for-db

# Describe shows init container status
kubectl describe pod backend-xxx | grep -A10 "Init Containers"
```

---



### 12. Kubernetes manifests are created for backend and frontend deployments


```bash
# Verify manifests exist
ls -R kubernetes/
# kubernetes/
# ├── backend/
# │   └──  deployment.yaml
# ├── frontend/
# │   └── deployment.yaml
# └── ingress/
#     └── ingress.yaml
```

### 13. Application manifests are successfully applied and deployed

```bash
# Apply all manifests
kubectl apply -f kubernetes/backend/
kubectl apply -f kubernetes/frontend/
kubectl apply -f kubernetes/ingress/

# Verify deployments
kubectl get deployments
kubectl get services
kubectl get ingress
```

### 14. Upon startup, backend has 1 replica and frontend 2 replicas

```bash
# Check backend (1 replica)
kubectl get deployment backend -o jsonpath='{.spec.replicas}'
# Output: 1

# Check frontend (2 replicas)
kubectl get deployment frontend -o jsonpath='{.spec.replicas}'
# Output: 2

# View all pods
kubectl get pods -l app=backend
kubectl get pods -l app=frontend
```

### 15. Services and Ingress Configured - Ensure that the services enable internal communication and the ingress allows external access.

**Answer:**

✅ **Services Configuration:**

1. **Backend Service** - ClusterIP for internal communication:
```yaml
apiVersion: v1
kind: Service
metadata:
  name: backend
spec:
  type: ClusterIP           # Internal only
  selector:
    app: backend
  ports:
  - port: 5000
    targetPort: 5000
```

2. **Frontend Service** - ClusterIP for internal communication:
```yaml
apiVersion: v1
kind: Service
metadata:
  name: frontend
spec:
  type: ClusterIP           # Internal only
  selector:
    app: frontend
  ports:
  - port: 8080
    targetPort: 8080
```

**✅ Ingress Configuration** ([kubernetes/ingress/ingress.yaml](kubernetes/ingress/ingress.yaml)):

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: main-ingress
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /
    nginx.ingress.kubernetes.io/ssl-redirect: "false"
spec:
  ingressClassName: nginx
  rules:
  - host: automation-alchemy.local
    http:
      paths:
      - path: /                    # Frontend routes
        pathType: Prefix
        backend:
          service:
            name: frontend
            port:
              number: 8080
      - path: /api                 # Backend API routes
        pathType: Prefix
        backend:
          service:
            name: backend
            port:
              number: 5000
```

**🔍 Verification:**

**1. Internal Communication (Service-to-Service):**
```bash
# Test frontend → backend communication
$ kubectl exec frontend-c75cfb665-hkrg9 -- python -c \
  "import urllib.request; print(urllib.request.urlopen('http://backend:5000/health').read().decode())"

{"service":"backend-api","status":"healthy"}
✅ Internal service discovery works!

# Check service endpoints
$ kubectl get svc
NAME         TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)    AGE
backend      ClusterIP   10.96.175.31   <none>        5000/TCP   17h
frontend     ClusterIP   10.109.55.51   <none>        8080/TCP   17h

$ kubectl get endpoints
NAME         ENDPOINTS                           AGE
backend      10.244.0.77:5000                    17h
frontend     10.244.0.75:8080,10.244.0.76:8080   17h
```

**2. External Access (via Ingress):**
```bash
# Enable nginx ingress controller
$ minikube addons enable ingress

# Check ingress status
$ kubectl get ingress
NAME           CLASS   HOSTS                      ADDRESS          PORTS   AGE
main-ingress   nginx   automation-alchemy.local   192.168.39.150   80      17h

# Test external access (using Minikube IP)
$ curl -H "Host: automation-alchemy.local" http://$(minikube ip)/
<!DOCTYPE html>
<html>...                          # ✅ Frontend accessible!

$ curl -H "Host: automation-alchemy.local" http://$(minikube ip)/api/health
{"service":"backend-api","status":"healthy"}    # ✅ Backend accessible!

# Optional: Add to /etc/hosts for easier access
$ echo "$(minikube ip) automation-alchemy.local" | sudo tee -a /etc/hosts
$ curl http://automation-alchemy.local/
```

**📊 Traffic Flow:**

```
External Request → Ingress Controller → Service → Pod(s)
───────────────────────────────────────────────────────
curl → nginx-ingress (80) → frontend:8080 → frontend-pod:8080
curl → nginx-ingress (80) → backend:5000  → backend-pod:5000

Internal Request → Service (DNS) → Pod(s)
──────────────────────────────────────────
frontend-pod → backend:5000 → backend-pod:5000
```

**🎯 Summary:**
- ✅ **ClusterIP Services** enable internal pod-to-pod communication via DNS
- ✅ **Ingress** provides external HTTP routing to services
- ✅ **Path-based routing** separates frontend (/) and backend (/api)
- ✅ **Service discovery** works: pods can reach each other by service name
- ✅ **Load balancing** automatic across multiple frontend pods

### 16. Student can troubleshoot deployment issues - Use of kubectl commands to diagnose and fix issues.

**Common Issues:**

1. **ImagePullBackOff:**
```bash
kubectl get pods
# Diagnose
kubectl describe pod backend-xxx | grep -A5 Events

# Fix: Use Minikube docker context
eval $(minikube docker-env)
docker build -t backend:latest ./backend/

# Or use image pull policy
imagePullPolicy: Never  # For local images
```

2. **CrashLoopBackOff:**
```bash
# View logs
kubectl logs backend-xxx
kubectl logs backend-xxx --previous

# Check liveness probe
kubectl describe pod backend-xxx | grep Liveness

# Exec into container
kubectl exec -it backend-xxx -- /bin/sh
```

3. **Pending State:**
```bash
# Check why pending
kubectl describe pod backend-xxx | grep -A10 Events

# Common causes:
# - Insufficient resources
kubectl describe node | grep -A5 "Allocated resources"

# - PVC not bound
kubectl get pvc
kubectl describe pvc backend-pvc

# - Node selector mismatch
kubectl get nodes --show-labels
```


4. **Ingress Not Working:**
```bash
# Check ingress controller
kubectl get pods -n ingress-nginx

# Describe ingress
kubectl describe ingress my-ingress

# Enable tunnel
minikube tunnel
```

**Diagnostic Commands:**
```bash
# Full pod status
kubectl get pod backend-xxx -o yaml

# Events
kubectl get events --sort-by=.metadata.creationTimestamp

# Resource usage
kubectl top pods

# Network test
kubectl run netshoot --rm -i --tty --image=nicolaka/netshoot -- /bin/bash
```

---

### 17. Student can explain how to configure network policies to restrict pod-to-pod communication and address security considerations

**Answer:**

Network Policies are Kubernetes resources that control traffic flow between pods, acting as a firewall at the pod level. By default, Kubernetes allows all pod-to-pod communication - Network Policies let you restrict this.

**📁 Network Policy Files:**
- [kubernetes/network-policies/default-deny-ingress.yaml](kubernetes/network-policies/default-deny-ingress.yaml)
- [kubernetes/network-policies/backend-network-policy.yaml](kubernetes/network-policies/backend-network-policy.yaml)
- [kubernetes/network-policies/frontend-network-policy.yaml](kubernetes/network-policies/frontend-network-policy.yaml)

**Purpose:**
- Default-allow: Without policies, all pods can talk to each other
- Default-deny: Once a policy selects a pod, only explicitly allowed traffic is permitted
- Namespace-scoped: Policies apply within their namespace
- Label-based: Use selectors to target pods
- Stateful: Return traffic is automatically allowed

**🔐 Implemented Network Policies:**

**1. Default Deny All Ingress:**
```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: default-deny-ingress
  namespace: default
spec:
  podSelector: {}        # Applies to all pods in namespace
  policyTypes:
  - Ingress              # Blocks all incoming traffic by default
```

**2. Allow Frontend → Backend:**
```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: backend-allow-frontend
  namespace: default
spec:
  podSelector:
    matchLabels:
      app: backend       # Applies only to backend pods
  policyTypes:
  - Ingress
  ingress:
  - from:
    - podSelector:
        matchLabels:
          app: frontend  # Only frontend pods can connect
    ports:
    - protocol: TCP
      port: 5000
```

**3. Allow Ingress Controller → Frontend:**
```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: frontend-allow-ingress
  namespace: default
spec:
  podSelector:
    matchLabels:
      app: frontend
  policyTypes:
  - Ingress
  ingress:
  - from:
    - namespaceSelector:
        matchLabels:
          name: ingress-nginx  # Only ingress controller can connect
    ports:
    - protocol: TCP
      port: 8080
```

**✅ Applied and Verified:**
```bash
kubectl apply -f kubernetes/network-policies/
#networkpolicy.networking.k8s.io/backend-allow-frontend created
#networkpolicy.networking.k8s.io/default-deny-ingress created
#networkpolicy.networking.k8s.io/frontend-allow-ingress created

kubectl get networkpolicies
#NAME                     POD-SELECTOR   AGE
#backend-allow-frontend   app=backend    1m
#default-deny-ingress     <none>         1m
#frontend-allow-ingress   app=frontend   1m

# Test allowed communication (frontend → backend)
kubectl exec frontend-c75cfb665-hkrg9 -- python -c \
  "import urllib.request; print(urllib.request.urlopen('http://backend:5000/health').read().decode())"
# {"service":"backend-api","status":"healthy"}  ✅ ALLOWED
```

**🛡️ Security Considerations:**

1. **CNI Requirement:** NetworkPolicy enforcement requires CNI plugin support (Calico, Cilium, Weave)
   - ⚠️ Minikube default (bridge CNI) doesn't enforce NetworkPolicies
   - Production clusters should use Calico or Cilium

2. **Zero-Trust Model:**
   - Start with default-deny-all
   - Explicitly allow only necessary traffic
   - Use pod labels for granular control

3. **DNS Access:**
   - Always allow pods to access kube-dns/CoreDNS (port 53)
   - Without DNS, service discovery fails

4. **Egress Control:**
   - NetworkPolicies can also restrict outbound traffic
   - Useful for preventing data exfiltration

5. **Testing:**
   ```bash
   # Test blocked connection (should timeout)
   kubectl run test --rm -i --image=busybox -- timeout 3 wget backend:5000
   
   # Test allowed connection
   kubectl exec frontend-xxx -- curl backend:5000
   ```

6. **Monitoring:**
   - Use CNI logs to see denied connections
   - Prometheus metrics for policy violations
   - Regular audits of policy effectiveness

**📊 Traffic Flow After Policies:**
```
❌ test-pod → backend:5000        (BLOCKED - not in allow list)
✅ frontend → backend:5000         (ALLOWED - explicit rule)
✅ ingress → frontend:8080         (ALLOWED - explicit rule)
❌ backend → frontend:8080         (BLOCKED - no egress rule)
```

---

### 18. Student can explain the difference between ClusterIP, NodePort, and LoadBalancer service types and justify the choice of specific service types for components

**Answer:**

**ClusterIP (Default):**

*What it does:* Creates an internal-only IP accessible within the cluster. Pods can reach it, but external traffic cannot.

*Use for:* Internal microservices, databases, caches—anything that should only be accessed by other pods in the cluster.

- Internal cluster IP only
- Only accessible within cluster
- Use for: Backend services, databases, internal APIs
- Example: Backend service at `backend:5000`

**NodePort:**

*What it does:* Exposes the service on a static port (30000-32767) on every node's IP. External traffic can reach <NodeIP>:<NodePort>.

*Use for:* Development/testing environments, accessing services when you don't have a load balancer, or when you need direct node access.

- Exposes service on each node's IP at static port (30000-32767)
- Accessible externally via `<NodeIP>:<NodePort>`
- Use for: Development, testing, simple external access
- Cons: Port conflicts, not production-grade

**LoadBalancer:**

*What it does:* Provisions an external load balancer (in cloud environments) with a public IP. Routes traffic to the service automatically.
*Use for:* Production applications that need external access—web frontends, public APIs.

- Provisions cloud load balancer (AWS ELB, GCP LB)
- External IP assigned automatically
- Use for: Production external services
- Cons: Cost per service, cloud-specific

**My Choices:**
- **Backend:** ClusterIP - internal only, accessed via frontend
- **Frontend:** ClusterIP + Ingress - external access via Ingress controller
- **Monitoring:** ClusterIP - internal metrics collection

**Test Commands:**
```bash
# List services and their types
kubectl get svc

# Check backend ClusterIP
kubectl get svc backend -o yaml | grep -A 3 "type:"

# Check frontend ClusterIP
kubectl get svc frontend -o yaml | grep -A 3 "type:"

```

---


### 19. Student can explain the importance of persistent storage in Kubernetes

**Answer:**

**Why Persistent Storage Matters:**

Pods are ephemeral - they can be killed, rescheduled, or recreated. Without persistent storage:
- Data is lost when pod restarts
- State cannot be maintained
- Databases lose all data
- Jenkins builds are lost

**Kubernetes Storage Architecture:**
1. **PersistentVolume (PV):** Cluster storage resource
2. **PersistentVolumeClaim (PVC):** Request for storage
3. **StorageClass:** Dynamic provisioning template
4. **Volume:** Mount point in pod

**Use Cases:**
- **Databases:** Elasticsearch, PostgreSQL, MySQL
- **CI/CD:** Jenkins build history, artifacts
- **Backups:** Long-term data retention
- **Logs:** Persistent log storage
- **User data:** File uploads, user content

**Without Persistent Storage:**
- Jenkins loses all job configs on restart
- Elasticsearch loses all indexed logs
- Build artifacts disappear
- Application state is lost

**Test Commands:**
```bash
# List PVs and PVCs
kubectl get pv,pvc

# Check PV details
kubectl describe pv jenkins-pv
```

---


### 20. Persistent Volumes (PVs) and Persistent Volume Claims (PVCs) are defined

**Answer:**

Vs and PVCs are defined in [kubernetes/storage/persistent-volumes.yaml](kubernetes/storage/persistent-volumes.yaml)

**Defined Storage:**

1. **Jenkins Storage:**
   - PV: `jenkins-pv` (10Gi, hostPath: /mnt/data/jenkins)
   - PVC: `jenkins-pvc` (10Gi, ReadWriteOnce)
   - Purpose: Store job configs, build history, plugins

2. **Backup Storage:**
   - PV: `backup-pv` (50Gi, hostPath: /mnt/data/backup)
   - PVC: `backup-pvc` (50Gi, ReadWriteOnce)
   - Purpose: Long-term backup retention

**StorageClass:** `manual` - for Minikube static provisioning

**Test Commands:**
```bash
# Apply storage manifests
kubectl apply -f kubernetes/storage/persistent-volumes.yaml

# Verify PVs created
kubectl get pv

# Verify PVCs and binding status
kubectl get pvc

# Check PV details
kubectl describe pv jenkins-pv
kubectl describe pv backup-pv

# Check PVC claims
kubectl describe pvc jenkins-pvc -n cicd
kubectl describe pvc backup-pvc

# Verify binding (STATUS should be Bound)
kubectl get pv,pvc -o wide
```

---


### 21. Student can explain the difference between ReadWriteOnce, ReadOnlyMany, and ReadWriteMany access modes for PersistentVolumes and justify the choice of access modes used

**Answer:**

**Access Modes:**

1. **ReadWriteOnce (RWO):** Volume can be mounted as read-write by a single node at a time. Multiple pods on the same node can use it, but not pods on different nodes.
   - Volume mounted read-write by single node
   - Multiple pods on same node can use it
   - Most common mode
   - Use for: Databases, Jenkins, single-instance apps

2. **ReadOnlyMany (ROX):** Volume can be mounted as read-only by multiple nodes simultaneously.
   - Volume mounted read-only by many nodes
   - Shared read access across cluster
   - Use for: Static content, shared configs, ML models

3. **ReadWriteMany (RWX):**
   - Volume mounted read-write by many nodes
   - Multiple nodes write simultaneously
   - Requires special storage (NFS, Ceph, GlusterFS)
   - Use for: Shared file systems, multi-writer apps

**My Choices:**

- **Jenkins PV:** ReadWriteOnce
  - Jenkins runs single pod
  - Only one writer needed
  - hostPath only supports RWO
  
- **Backup PV:** ReadWriteOnce
  - Backup server single instance
  - Sequential write operations
  - Prevents corruption from concurrent writes

**Why Not RWX:**
- Minikube hostPath doesn't support RWX
- Not needed for single-pod workloads
- RWX requires NFS or cloud storage

**Test Commands:**
```bash
# Check access modes
kubectl get pv -o custom-columns=NAME:.metadata.name,CAPACITY:.spec.capacity.storage,ACCESS:.spec.accessModes

# Verify RWO for Jenkins
kubectl get pv jenkins-pv -o jsonpath='{.spec.accessModes}'

```

---


### 22. Student can explain how to handle potential data loss scenarios when pods with persistent storage are rescheduled to different nodes

**Answer:**
Persistent Volumes are node-independent: When a pod with a PVC is rescheduled to a different node, Kubernetes automatically detaches the volume from the old node and reattaches it to the new node. The data persists.

**Data Loss Scenarios:**

1. **Node Failure:**
   - Pod rescheduled to different node
   - RWO volumes can't attach to new node until detached from old
   - Delay in pod startup (waiting for volume detach)

2. **Pod Termination During Write:**
   - Data may be buffered in memory
   - Ungraceful shutdown causes loss

3. **Storage Backend Failure:**
   - Disk corruption
   - Network storage unavailable

**Mitigation Strategies:**

**1. Graceful Shutdown:**
```yaml
lifecycle:
  preStop:
    exec:
      command: ["/bin/sh", "-c", "sleep 15"]  # Allow writes to flush
terminationGracePeriodSeconds: 30
```

**2. Regular Backups:**
```bash
# Automated backup CronJob
kubectl create cronjob backup --image=backup-tool --schedule="0 */6 * * *" \
  -- /backup.sh
```

**3. Volume Snapshots:**
```yaml
apiVersion: snapshot.storage.k8s.io/v1
kind: VolumeSnapshot
metadata:
  name: jenkins-snapshot
spec:
  source:
    persistentVolumeClaimName: jenkins-pvc
```

**4. Replication:**
- Use StatefulSet with multiple replicas
- Application-level replication (e.g., Elasticsearch cluster)
- Storage-level replication (Rook/Ceph)

**5. Node Affinity:**
```yaml
affinity:
  nodeAffinity:
    requiredDuringSchedulingIgnoredDuringExecution:
      nodeSelectorTerms:
      - matchExpressions:
        - key: storage-node
          operator: In
          values: ["true"]
```

**Test Recovery:**
```bash
#Find pod
kubectl get pods -n cicd

# Simulate pod deletion
kubectl delete pod jenkins-xxx

# Verify new pod uses same PVC
kubectl get pod jenkins-yyy -o yaml | grep -A 5 "volumes:"

# Check data persisted
kubectl exec jenkins-yyy -- ls /var/jenkins_home
```

---


### 23. CI/CD tool is deployed on the Kubernetes cluster

**Answer:**

**Deployment Status:**
- PV/PVC defined: jenkins-pv (10Gi) - see [kubernetes/storage/persistent-volumes.yaml](kubernetes/storage/persistent-volumes.yaml)
- Jenkinsfile exists in [cicd/Jenkinsfile](cicd/Jenkinsfile) with K8s deployment stages
- Jenkins can be deployed to K8s or remain on VM with kubectl access

**Deploy Jenkins to K8s:**
```bash
# Create Jenkins deployment
kubectl apply -f - <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: jenkins
  namespace: cicd
spec:
  replicas: 1
  selector:
    matchLabels:
      app: jenkins
  template:
    metadata:
      labels:
        app: jenkins
    spec:
      containers:
      - name: jenkins
        image: jenkins/jenkins:lts
        ports:
        - containerPort: 8080
        volumeMounts:
        - name: jenkins-home
          mountPath: /var/jenkins_home
      volumes:
      - name: jenkins-home
        persistentVolumeClaim:
          claimName: jenkins-pvc
---
apiVersion: v1
kind: Service
metadata:
  name: jenkins
  namespace: cicd
spec:
  type: NodePort
  ports:
  - port: 8080
    targetPort: 8080
    nodePort: 30080
  selector:
    app: jenkins
EOF

# Verify deployment
kubectl get pods -n cicd
kubectl get svc -n cicd

# Access Jenkins
minikube service jenkins -n cicd
```


**Test Commands:**
```bash
# Check if Jenkins deployed in K8s
kubectl get pods -n cicd -l app=jenkins


# Verify deployment capability
kubectl get deployments
kubectl get pods
```

---

### 24. Student can articulate their choice of chosen CI/CD tool

**Answer:**
Jenkins is the chosen CI/CD tool. Infrastructure includes PV/PVC for Jenkins deployment. Jenkins should be deployed to Kubernetes cluster using the persistent storage defined.

**Jenkins Selected Because:**

1. **Established Ecosystem:** Most mature CI/CD tool with extensive plugins
2. **Pipeline as Code:** Jenkinsfile in Git for version control
3. **Flexibility:** Supports VMs and Kubernetes deployments
4. **Integration:** Works with Docker, kubectl, Trivy, git
5. **Self-Hosted:** No external dependencies, full control
6. **Existing Infrastructure:** Already deployed in VM environment

**Alternatives Considered:**

- **GitLab CI:** Requires GitLab server, more resource-intensive
- **GitHub Actions:** Cloud-only, not self-hosted
- **ArgoCD:** GitOps-only, no traditional CI features
- **Tekton:** Kubernetes-native but steeper learning curve

**Jenkins Advantages:**
- Parallel stages for faster builds
- Rich plugin ecosystem (Kubernetes, Docker, security)
- Web UI for non-developers
- Integration with existing VM infrastructure


---

### 25. CI/CD tool is configured to interact with the Kubernetes cluster

**Answer:**

Jenkins interacts with Kubernetes via:
```bash
# Get inital password
kubectl logs -n cicd jenkins-f555677dd-clbp4 | grep -A 5 "Please use the following password"
# Get IP
minikube IP
http://192.168.39.150:30080/jenkins/
# Or
# Start port forward
kubectl port-forward -n cicd svc/jenkins 8080:8080
# And open
http://localhost:8080/jenkins/

# Get inital password
kubectl logs -n cicd jenkins-f555677dd-clbp4 | grep -A 5 "Please use the following password"
```
1. **kubectl installed** in Jenkins container
2. **kubeconfig** mounted or configured
3. **ServiceAccount** with RBAC permissions
4. **Pipeline stages** for K8s deployment

**Jenkinsfile K8s Integration:**
```groovy
stage('Deploy to Kubernetes') {
    when {
        expression { env.DEPLOY_K8S == 'true' }
    }
    steps {
        sh 'kubectl apply -f kubernetes/backend/'
        sh 'kubectl apply -f kubernetes/frontend/'
        sh 'kubectl rollout status deployment/backend'
        sh 'kubectl rollout status deployment/frontend'
    }
}
```

**ServiceAccount Setup:**
```bash
# Create service account
kubectl create serviceaccount jenkins

# Create role binding
kubectl create clusterrolebinding jenkins-admin \
  --clusterrole=cluster-admin --serviceaccount=default:jenkins

# Get token
kubectl create token jenkins
```

**Test Commands:**
```bash
# Verify Jenkins is running in Kubernetes
kubectl get pods -n cicd -l app=jenkins

# Test kubectl access from Jenkins pod
kubectl exec -n cicd deployment/jenkins -- kubectl get nodes

# Verify Jenkins has cluster-admin access
kubectl get clusterrolebinding jenkins-admin -o yaml

# Test deployment from local machine
kubectl apply -f kubernetes/backend/deployment.yaml
kubectl rollout status deployment/backend

# Trigger Jenkins pipeline to deploy to Kubernetes
# Access Jenkins UI: minikube service jenkins -n cicd --url
# Navigate to job and "Build with Parameters", set DEPLOY_K8S=true

# Verify deployment after Jenkins pipeline
kubectl get pods -n default
kubectl get svc -n default
kubectl describe deployment backend
```

---

### 26. Student can demonstrate how to secure secrets used in the CI/CD pipeline and explain the management and rotation of these secrets

**Answer:**


#### 1. Secret Creation ✅

```bash
# Create Docker registry credentials
kubectl create secret generic docker-registry-creds \
  --from-literal=username=myuser \
  --from-literal=password=mypass123 \
  -n cicd

# Create Git credentials
kubectl create secret generic git-credentials \
  --from-literal=token=ghp_exampletoken123456 \
  -n cicd

# Create application config
kubectl create secret generic app-config \
  --from-literal=api-key=secret-api-key-xyz \
  --from-literal=db-password=dbpass456 \
  -n cicd

```
**Result:** 3 secrets created in the 'cicd' namespace

#### 2. Security Analysis ⚠️

#### Base64 ≠ Encryption

```bash
# Show that secrets are only base64 encoded (NOT encrypted!)
kubectl get secret docker-registry-creds -n cicd -o jsonpath='{.data.password}' | base64 -d
# Output: mypass123

```

**Key Finding:** Kubernetes secrets are base64 encoded by default, NOT encrypted.
Anyone with access to etcd or 'kubectl get secrets' permissions can read them!

#### Solution: Encryption at Rest

In production, you must configure encryption at rest in the kube-apiserver:

```yaml
# /etc/kubernetes/encryption-config.yaml
apiVersion: apiserver.config.k8s.io/v1
kind: EncryptionConfiguration
resources:
  - resources:
      - secrets
    providers:
      - aescbc:
          keys:
            - name: key1
              secret: <base64-32-byte-key>

```

#### 3. RBAC Permissions ✅

```bash
# Jenkins ServiceAccount - HAS permissions
kubectl auth can-i get secrets --as=system:serviceaccount:cicd:jenkins -n cicd
# Output: yes

# Default ServiceAccount - DOES NOT have permissions
kubectl auth can-i get secrets --as=system:serviceaccount:default:default -n cicd
# Output: no

```

**Result:** Jenkins has cluster-admin permissions (via ClusterRoleBinding), while a regular user does not.

#### 4. Secret Rotation ✅

#### Demonstratsioon

```bash
# Old password
kubectl get secret docker-registry-creds -n cicd -o jsonpath='{.data.password}' | base64 -d
# Output: mypass123

# Update secret
kubectl create secret generic docker-registry-creds \
  --from-literal=username=myuser \
  --from-literal=password=newSecurePass789 \
  -n cicd --dry-run=client -o yaml | kubectl apply -f -

# New password
kubectl get secret docker-registry-creds -n cicd -o jsonpath='{.data.password}' | base64 -d
# Output: newSecurePass789

```

**Result:** Secret rotation success

#### 5. Pod Secret Usage ✅

#### Demo Pod using secrets

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: secret-demo
  namespace: cicd
spec:
  containers:
  - name: app
    image: busybox:latest
    command: ['sh', '-c', 'echo "DB Password: $DB_PASSWORD" && sleep 3600']
    env:
    - name: DB_PASSWORD
      valueFrom:
        secretKeyRef:
          name: app-config
          key: db-password

```
```bash
cat > /tmp/secret-demo-pod.yaml << 'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: secret-demo
  namespace: cicd
spec:
  containers:
  - name: app
    image: busybox:latest
    command: ['sh', '-c', 'echo "DB Password: $DB_PASSWORD" && echo "API Key: $API_KEY" && sleep 3600']
    env:
    - name: DB_PASSWORD
      valueFrom:
        secretKeyRef:
          name: app-config
          key: db-password
    - name: API_KEY
      valueFrom:
        secretKeyRef:
          name: app-config
          key: api-key
  restartPolicy: Never
EOF
kubectl apply -f /tmp/secret-demo-pod.yaml
```

#### CRITICAL FINDING: Pods do not reload secrets automatically!

```bash
# 1. Pod works with the old secret
kubectl logs -n cicd secret-demo
# Output: DB Password: dbpass456

# 2. Update secret
kubectl create secret generic app-config \
  --from-literal=db-password=NEW-DB-PASS-XYZ \
  -n cicd --dry-run=client -o yaml | kubectl apply -f -

# 3. Pod STILL shows the old secret!
kubectl logs -n cicd secret-demo
# Output: DB Password: dbpass456  (OLD!)

# 4. Restart pod
kubectl delete pod secret-demo -n cicd
kubectl apply -f /tmp/secret-demo-pod.yaml

# 5. NOW the new secret is visible
kubectl logs -n cicd secret-demo
# Output: DB Password: NEW-DB-PASS-XYZ  (NEW!)

```



```bash
kubectl rollout restart deployment/backend
kubectl rollout restart deployment/frontend

```

#### 6. Jenkins Integration

#### Access Jenkins

- **NodePort URL:** http://192.168.39.150:30080/jenkins/
- **Port-forward URL:** http://localhost:8080/jenkins/
- **Admin Password:** `7c40d56a32364fc1990cdacaa0fe15c5`

#### Using Secrets in Jenkins

1. **Navigate:** Jenkins Dashboard → Manage Jenkins → Credentials
2. **Add Credentials:**
   - Kind: Secret text / Username with password
   - Scope: Global
   - ID: 'docker-creds' (used in pipeline)

3. **Pipeline'is kasutamine:**

```groovy
pipeline {
    agent any
    
    environment {
        DOCKER_CREDS = credentials('docker-creds')
    }
    
    stages {
        stage('Build') {
            steps {
                sh 'docker login -u $DOCKER_CREDS_USR -p $DOCKER_CREDS_PSW'
                sh 'docker build -t myapp .'
            }
        }
    }
}

```

#### Importing Kubernetes Secrets into Jenkins

The Jenkins Kubernetes plugin allows automatic usage of Kubernetes secrets:

```yaml
# Jenkins pod configuration
envFrom:
- secretRef:
    name: docker-registry-creds
- secretRef:
    name: git-credentials

```


---

### 27. Student can explain how to implement rolling updates in deployment strategy and handle failed deployments and rollbacks

**Answer:**

**Rolling Update Strategy:**

Kubernetes performs zero-downtime updates by:
1. Creating new pod with updated image
2. Waiting for new pod to be Ready
3. Terminating old pod
4. Repeating until all pods updated

**Deployment Configuration:**
```yaml
strategy:
  type: RollingUpdate
  rollingUpdate:
    maxUnavailable: 0  # Keep all pods running
    maxSurge: 1        # Create 1 extra pod during update
```

**Update Process:**
```bash
# Trigger rolling update
kubectl annotate deployment/backend kubernetes.io/change-cause="Updated to version 3"

# Or apply updated manifest
kubectl apply -f kubernetes/backend/deployment.yaml

# Watch rollout
kubectl rollout status deployment/backend

# Check rollout history
kubectl rollout history deployment/backend
```

**Failed Deployment Detection:**
- Readiness probe fails
- Image pull fails
- Resource limits exceeded
- Timeout (progressDeadlineSeconds: 600)

**Rollback Strategies:**

**1. Automatic Rollback (with readiness probes):**
```yaml
readinesProbe:
  httpGet:
    path: /health
    port: 5000
  failureThreshold: 3
  periodSeconds: 10
```
Kubernetes won't mark pod Ready if probe fails, update pauses.

**2. Manual Rollback:**
```bash
# Rollback to previous version
kubectl rollout undo deployment/backend

# Rollback to specific revision
kubectl rollout undo deployment/backend --to-revision=3

# Check revision history
kubectl rollout history deployment/backend --revision=3
```

**3. Pause and Resume:**
```bash
# Pause rollout
kubectl rollout pause deployment/backend

# Fix issues, then resume
kubectl rollout resume deployment/backend
```

**Canary Deployment (Advanced):**
```bash
# Deploy canary with 1 replica
kubectl scale deployment/backend-canary --replicas=1

# Monitor metrics
# If good, scale main deployment
kubectl scale deployment/backend --replicas=3

# Delete canary
kubectl delete deployment/backend-canary
```

**Test Commands:**
```bash
# Simulate bad deployment
kubectl set image deployment/backend backend=backend:broken

# Watch failure
kubectl rollout status deployment/backend --timeout=60s

# Check events to see the failure and recovery
kubectl get events --sort-by='.lastTimestamp' | grep backend

# Rollback
kubectl rollout undo deployment/backend

# Verify rollback successful
kubectl rollout status deployment/backend
kubectl get pods -l app=backend
```

---



### 28. Prometheus is deployed and configured to scrape metrics

**Answer:**

Prometheus is deployed in Kubernetes at [kubernetes/monitoring/prometheus.yaml](kubernetes/monitoring/prometheus.yaml)

**Scrape Targets Configured:**
- Kubernetes API server
- Kubelet metrics (cAdvisor)
- Node exporter (if deployed)
- Application /metrics endpoints
- Kube-state-metrics

**Prometheus Configuration:**
```yaml
scrape_configs:
  - job_name: 'kubernetes-apiservers'
    kubernetes_sd_configs:
    - role: endpoints
    
  - job_name: 'kubernetes-nodes'
    kubernetes_sd_configs:
    - role: node
    
  - job_name: 'kubernetes-pods'
    kubernetes_sd_configs:
    - role: pod
    relabel_configs:
    - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_scrape]
      action: keep
      regex: true
```

**Test Commands:**
```bash
# Deploy Prometheus
kubectl apply -f kubernetes/monitoring/prometheus.yaml

# Check Prometheus pod
kubectl get pods -n monitoring -l app=prometheus

# Port-forward to access UI
kubectl port-forward -n monitoring svc/prometheus 9090:9090


```

---

### 29. Student can demonstrate how to implement custom metrics in the application and ensure these are scraped by Prometheus

**Answer:**

**1. Actual Implementation in Backend ([backend/app.py](backend/app.py)):**

```python
from flask import Flask, jsonify, Response
from prometheus_client import Counter, Histogram, Gauge, generate_latest, REGISTRY
import time

# Custom metrics with descriptive names
REQUEST_COUNT = Counter('backend_requests_total', 'Total backend API requests', 
                       ['method', 'endpoint', 'status'])
REQUEST_DURATION = Histogram('backend_request_duration_seconds', 'Backend API request duration', 
                            ['method', 'endpoint'])
CPU_USAGE = Gauge('backend_cpu_usage_percent', 'Backend server CPU usage percentage')
MEMORY_USAGE = Gauge('backend_memory_usage_percent', 'Backend server memory usage percentage')
DISK_USAGE = Gauge('backend_disk_usage_percent', 'Backend server disk usage percentage')
ERROR_COUNT = Counter('backend_errors_total', 'Total backend API errors', ['endpoint'])

# Prometheus-compatible endpoint
@app.route('/prometheus/metrics', methods=['GET'])
def prometheus_metrics():
    """Returns metrics in Prometheus exposition format"""
    REQUEST_COUNT.labels(method='GET', endpoint='/prometheus', status=200).inc()
    return Response(generate_latest(REGISTRY), mimetype='text/plain')

# Application endpoint with metrics tracking
@app.route('/metrics', methods=['GET'])
def metrics():
    """Return infrastructure metrics with request tracking"""
    REQUEST_COUNT.labels(method='GET', endpoint='/metrics', status=200).inc()
    start_time = time.time()
    
    # Update gauges
    CPU_USAGE.set(psutil.cpu_percent())
    MEMORY_USAGE.set(psutil.virtual_memory().percent)
    DISK_USAGE.set(psutil.disk_usage('/').percent)
    
    result = jsonify(get_local_metrics()), 200
    REQUEST_DURATION.labels(method='GET', endpoint='/metrics').observe(time.time() - start_time)
    return result
```

**2. Prometheus Configuration (Two Approaches):**

**A. VM Deployment (monitoring/prometheus/prometheus.yml):**
```yaml
scrape_configs:
  - job_name: 'backend-api'
    metrics_path: '/prometheus'  # Use Prometheus-format endpoint
    static_configs:
      - targets: ['192.168.56.11:5000']
        labels:
          service: 'backend'
```

**B. Kubernetes Deployment with Annotations:**

The [kubernetes/backend/deployment.yaml](kubernetes/backend/deployment.yaml) includes Prometheus annotations:
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: backend
  labels:
    app: backend
    tier: api
spec:
  replicas: 1
  template:
    metadata:
      labels:
        app: backend
        tier: api
      annotations:
        prometheus.io/scrape: "true"
        prometheus.io/port: "5000"
        prometheus.io/path: "/prometheus/metrics"
    spec:
      containers:
      - name: backend
        image: backend:latest
        ports:
        - containerPort: 5000
          name: http
```

**Apply the deployment:**
```bash
kubectl apply -f kubernetes/backend/deployment.yaml
kubectl rollout status deployment/backend

# Verify annotations are present
kubectl get pod -l app=backend -o yaml | grep -A 3 "prometheus.io"
```

**Kubernetes Prometheus auto-discovery** ([kubernetes/monitoring/prometheus.yaml](kubernetes/monitoring/prometheus.yaml)):
```yaml
scrape_configs:
  - job_name: 'kubernetes-pods'
    kubernetes_sd_configs:
      - role: pod
    relabel_configs:
      # Only scrape pods with prometheus.io/scrape: "true"
      - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_scrape]
        action: keep
        regex: true
      # Use custom metrics path from annotation
      - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_path]
        action: replace
        target_label: __metrics_path__
        regex: (.+)
      # Use custom port from annotation
      - source_labels: [__address__, __meta_kubernetes_pod_annotation_prometheus_io_port]
        action: replace
        regex: ([^:]+)(?::\d+)?;(\d+)
        replacement: $1:$2
        target_label: __address__
```

**3. Verify Scraping:**

```bash
# Port forward to backend pod
POD=$(kubectl get pods -l app=backend -o jsonpath='{.items[0].metadata.name}')
kubectl port-forward $POD 5000:5000

# In another terminal, check Prometheus endpoint
curl http://localhost:5000/prometheus/metrics

# Expected output:
# HELP backend_requests_total Total backend API requests
# TYPE backend_requests_total counter
# backend_requests_total{endpoint="/metrics",method="GET",status="200"} 42.0
# ...

# Check if Prometheus is scraping (port-forward Prometheus)
kubectl port-forward -n monitoring svc/prometheus 9090:9090

# Query custom metrics
curl 'http://localhost:9100/api/v1/query?query=backend_requests_total' | jq .

# List all discovered targets
curl http://localhost:9100/api/v1/targets | jq '.data.activeTargets[] | select(.labels.job=="kubernetes-pods" or .labels.job=="backend-api")'


```

**4. Test Commands:**

```bash
# Generate traffic to backend
for i in {1..10}; do
  curl http://localhost:5000/metrics > /dev/null 2>&1
done

# View metrics increase
curl http://localhost:5000/prometheus/metrics | grep backend_requests_total

# Check in Prometheus UI (requires port-forward first)
kubectl port-forward -n monitoring svc/prometheus 9090:9090
# Then open browser: http://localhost:9090
# Query: backend_requests_total
# Or: rate(backend_requests_total[5m])

# Verify pod annotations
kubectl get pod -l app=backend -o yaml | grep -A 3 annotations

# Check Prometheus targets status (with port-forward active)
curl http://localhost:9090/api/v1/targets | jq '.data.activeTargets[] | {job: .labels.job, instance: .labels.instance, health: .health, lastError: .lastError}'
```

**5. Key Differences from Generic Example:**

| Aspect | Your Project | Generic Example |
|--------|-------------|-----------------|
| Metric names | `backend_*` prefix | `app_*` prefix |
| Prometheus endpoint | `/prometheus/metrics` | `/metrics` |
| Metrics path config | `metrics_path: '/prometheus'` | Default `/metrics` |
| Additional metrics | CPU, Memory, Disk gauges | Only counters/histograms |
| Label strategy | 3 labels (method, endpoint, status) | 2 labels |

---

### 30. Student can show how to configure Prometheus to use service discovery for scraping metrics and address challenges in ensuring all necessary targets are discovered

**Answer:**

**Service Discovery Configuration:**

**1. Kubernetes SD Config:**
```yaml
scrape_configs:
  - job_name: 'kubernetes-pods'
    kubernetes_sd_configs:
    - role: pod
    relabel_configs:
    # Only scrape pods with annotation
    - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_scrape]
      action: keep
      regex: true
    # Get port from annotation
    - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_port]
      action: replace
      target_label: __address__
      regex: (.+)
      replacement: $1:${1}
    # Get metrics path
    - source_labels: [__meta_kubernetes_pod_annotation_prometheus_io_path]
      action: replace
      target_label: __metrics_path__
      regex: (.+)
```

**2. Service-Based Discovery:**
```yaml
  - job_name: 'kubernetes-services'
    kubernetes_sd_configs:
    - role: service
    relabel_configs:
    - source_labels: [__meta_kubernetes_service_annotation_prometheus_io_scrape]
      action: keep
      regex: true
```

**Challenges and Solutions:**

**Challenge 1: Missing Annotations**
- **Problem:** Pods not scraped without annotations
- **Solution:** Add annotations to deployment:
```yaml
metadata:
  annotations:
    prometheus.io/scrape: "true"
    prometheus.io/port: "5000"
```

**Challenge 2: Network Policies**
- **Problem:** Prometheus can't reach pods
- **Solution:** Allow ingress from monitoring namespace

**Challenge 3: Dynamic Port Assignment**
- **Problem:** Port changes per environment
- **Solution:** Use annotation-based port discovery

**Challenge 4: Multiple Containers per Pod**
- **Problem:** Which container to scrape?
- **Solution:** Use container-specific annotations

**Test Commands:**
```bash
# Find pods 
kubectl get pods -n monitoring
# Check discovered targets
kubectl exec -n monitoring prometheus-xxx -- wget -qO- localhost:9090/api/v1/targets

# Verify pod annotations
kubectl get pod backend-xxx -n monitoring -o jsonpath='{.metadata.annotations}'

# Check service discovery config
kubectl get configmap -n monitoring prometheus-config -o yaml

# Debug scrape failures
kubectl logs -n monitoring prometheus-xxx | grep -i "scrape failed"
```

---

### 31. Grafana Dashboards are configured

**Answer:**

Grafana is deployed with three required dashboards:

**1. Cluster Performance Dashboard:**
- Node CPU/Memory/Disk usage
- Cluster resource utilization
- API server request rate
- etcd metrics

**2. Pod and Container Dashboard:**
- Pod CPU/Memory usage per namespace
- Container restart count
- Pod status (Running/Pending/Failed)
- Network traffic per pod

**3. Application Performance Dashboard:**
- Request rate (app_requests_total)
- Request latency (app_request_duration_seconds)
- Error rate (app_errors_total)
- Custom business metrics

**Deployment:**
```bash
# Deploy Grafana
kubectl apply -f kubernetes/monitoring/grafana.yaml

# Port-forward
kubectl port-forward -n monitoring svc/grafana 3000:3000

# Access at http://localhost:3000 (admin/admin)
```

**Dashboard Queries:**

**Cluster CPU:**
```promql
100 - (avg(rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)
```

**Pod Memory:**
```promql
sum(container_memory_usage_bytes{namespace="default"}) by (pod)
```

**Request Rate:**
```promql
rate(app_requests_total[5m])
```

**Test Commands:**
```bash
# Check Grafana pod
kubectl get pod -n monitoring -l app=grafana

# Verify datasource
kubectl exec -n monitoring grafana-xxx -- curl -s http://localhost:3000/api/datasources

# List dashboards
kubectl exec -n monitoring grafana-xxx -- \
  curl -s http://localhost:3000/api/search
```

---


### 32. EFK stack is deployed and Fluentd/Fluent Bit is configured to collect logs

**Answer:**

✅ EFK (Elasticsearch, Fluent Bit, Kibana) stack fully deployed and operational in [kubernetes/logging/](kubernetes/logging/)

**Deployment Status:**
- **Elasticsearch**: Running (14,580+ logs collected)
- **Fluent Bit**: DaemonSet running on all nodes
- **Kibana**: Accessible at http://192.168.58.2:30601

**Components:**

**1. Elasticsearch ([kubernetes/logging/elasticsearch.yaml](kubernetes/logging/elasticsearch.yaml)):**
- StatefulSet with 1 replica
- Persistent volume: 10Gi
- Port: 9200 (HTTP), 9300 (transport)
- Image: docker.elastic.co/elasticsearch/elasticsearch:8.11.0
- Security disabled for development

**2. Fluent Bit ([kubernetes/logging/fluent-bit-daemonset.yaml](kubernetes/logging/fluent-bit-daemonset.yaml)):**
- DaemonSet runs on each node
- Collects from `/var/log/containers/*.log`
- Enriches with Kubernetes metadata
- Forwards to Elasticsearch
- Image: fluent/fluent-bit:2.2.0

**3. Kibana ([kubernetes/logging/kibana.yaml](kubernetes/logging/kibana.yaml)):**
- Deployment with 1 replica
- NodePort service: 30601
- Connected to Elasticsearch
- Image: docker.elastic.co/kibana/kibana:8.11.0

**Actual Fluent Bit Configuration ([kubernetes/logging/fluent-bit-configmap.yaml](kubernetes/logging/fluent-bit-configmap.yaml)):**
```yaml
[INPUT]
    Name tail
    Path /var/log/containers/*.log
    multiline.parser docker, cri
    Tag kube.*
    Mem_Buf_Limit 5MB

[FILTER]
    Name kubernetes
    Match kube.*
    Kube_URL https://kubernetes.default.svc:443
    Merge_Log On
    Keep_Log Off
    K8S-Logging.Parser On

[FILTER]
    Name modify
    Match kube.*
    Add cluster minikube

[OUTPUT]
    Name es
    Match kube.*
    Host elasticsearch.logging.svc.cluster.local
    Port 9200
    Logstash_Format On
    Logstash_Prefix kubernetes
    Retry_Limit False
```

**RBAC Configuration ([kubernetes/logging/fluent-bit-rbac.yaml](kubernetes/logging/fluent-bit-rbac.yaml)):**
```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: fluent-bit
  namespace: logging
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: fluent-bit
rules:
- apiGroups: [""]
  resources: [namespaces, pods, pods/logs]
  verbs: [get, list, watch]
```

**Test Commands:**
```bash
# Verify EFK stack status
kubectl get pods -n logging
# Output: elasticsearch-0, fluent-bit-xxxxx, kibana-xxxxx (all Running)

# Check Elasticsearch health and indices
kubectl exec -n logging elasticsearch-0 -- curl -s http://localhost:9200/_cluster/health | jq
kubectl exec -n logging elasticsearch-0 -- curl -s http://localhost:9200/_cat/indices?v

# Check log collection stats
kubectl exec -n logging elasticsearch-0 -- \
  curl -s 'http://localhost:9200/kubernetes-*/_count'
# Output: {"count": 14580, ...}

# View Fluent Bit logs
kubectl logs -n logging daemonset/fluent-bit --tail=20

# Check collected log sample
kubectl exec -n logging elasticsearch-0 -- \
  curl -s 'http://localhost:9200/kubernetes-*/_search?size=1&pretty'

# Access Kibana
kubectl port-forward -n logging svc/kibana 5601:5601
# Or: http://192.168.58.2:30601

# Verify index pattern
curl -s http://localhost:5601/api/data_views | jq

# Query logs by namespace
kubectl exec -n logging elasticsearch-0 -- \
  curl -s 'http://localhost:9200/kubernetes-*/_search?size=0&pretty' \
  -H 'Content-Type: application/json' -d '{
    "aggs": {
      "by_namespace": {
        "terms": {"field": "kubernetes.namespace_name.keyword"}
      }
    }
  }'
```

**Verification Results:**
```bash
# Current log collection stats:
- Total logs: 14,580+
- kube-system: 11,329 logs
- logging: 2,254 logs
- default: 887 logs (backend: 349, frontend: 538)
- monitoring: 110 logs

# Index: kubernetes-2026.01.10 (created by Fluent Bit)
# Data view: kubernetes-* (configured in Kibana)
```

**Documentation:**
- Setup guide: [KIBANA_DASHBOARDS.md](KIBANA_DASHBOARDS.md)

---

### 33. Student can explain how to set up log rotation and retention policies in the EFK stack and manage log storage to prevent disk space issues

**Answer:**

✅ **Log retention policies implemented** in [kubernetes/logging/](kubernetes/logging/)

**Log Retention Strategies:**

**1. Index Lifecycle Management (ILM):** ([kubernetes/logging/elasticsearch-ilm-policy.yaml](kubernetes/logging/elasticsearch-ilm-policy.yaml))
```json
{
  "policy": {
    "phases": {
      "hot": {
        "actions": {
          "rollover": {
            "max_age": "7d",
            "max_size": "50gb"
          }
        }
      },
      "delete": {
        "min_age": "30d",
        "actions": {
          "delete": {}
        }
      }
    }
  }
}
```

**2. Curator for Log Cleanup:** ([kubernetes/logging/elasticsearch-curator-cronjob.yaml](kubernetes/logging/elasticsearch-curator-cronjob.yaml))
```yaml
actions:
  1:
    action: delete_indices
    filters:
    - filtertype: age
      source: creation_date
      direction: older
      unit: days
      unit_count: 30
```

**3. Storage Management:**

**Prevent Disk Space Issues:**
- Set retention policies (7-30 days)
- Use index rollover (daily/weekly)
- Compress old indices
- Monitor disk usage with alerts
- Use PVC with appropriate size

**Elasticsearch Settings:** (configured in [kubernetes/logging/elasticsearch.yaml](kubernetes/logging/elasticsearch.yaml))
```yaml
cluster.routing.allocation.disk.watermark.low: 85%
cluster.routing.allocation.disk.watermark.high: 90%
cluster.routing.allocation.disk.watermark.flood_stage: 95%
```

**CronJob for Cleanup:**
```yaml
apiVersion: batch/v1
kind: CronJob
metadata:
  name: elasticsearch-cleanup
spec:
  schedule: "0 2 * * *"
  jobTemplate:
    spec:
      template:
        spec:
          containers:
          - name: curator
            image: bobrik/curator:latest
            command: ["/curator"]
            args:
            - --host
            - elasticsearch
            - delete
            - indices
            - --older-than
            - "30"
```

**Test Commands:**
```bash
# Check index sizes
kubectl exec -n logging elasticsearch-0 -- \
  curl 'localhost:9200/_cat/indices?v&s=store.size:desc'

# Check disk usage
kubectl exec -n logging elasticsearch-0 -- df -h

# Delete old indices (use actual index pattern: kubernetes-*)
kubectl exec -n logging elasticsearch-0 -- \
  curl -XDELETE 'localhost:9200/kubernetes-2025.01.01'

# Check cluster allocation
kubectl exec -n logging elasticsearch-0 -- \
  curl 'localhost:9200/_cluster/allocation/explain?pretty'

# Set ILM policy (already configured via Job)
kubectl exec -n logging elasticsearch-0 -- \
  curl -s 'localhost:9200/_ilm/policy/kubernetes-logs-policy?pretty'

# Verify Curator CronJob
kubectl get cronjob -n logging elasticsearch-curator

# Trigger manual cleanup
kubectl create job --from=cronjob/elasticsearch-curator curator-manual -n logging
kubectl logs -n logging job/curator-manual -f
```

**Deployment:**
```bash
# Deploy retention policies (included in setup_kubernetes.sh)
kubectl apply -f kubernetes/logging/elasticsearch-ilm-policy.yaml
kubectl apply -f kubernetes/logging/elasticsearch-curator-cronjob.yaml

# Verify setup
kubectl get job -n logging elasticsearch-ilm-setup
kubectl get cronjob -n logging elasticsearch-curator
```

See [kubernetes/logging/README.md](kubernetes/logging/README.md) for detailed retention management documentation.

---


### 34. Kibana Dashboards are demonstrated

**Answer:**

✅ **Three Kibana dashboards configured** with actual implementation in [kubernetes/logging/](kubernetes/logging/)

**1. Cluster Logs Dashboard:**
- System logs from all nodes (kube-system namespace: 11,329+ logs)
- Kernel messages
- kubelet logs
- Container runtime logs
- Filters by node, severity, timestamp

**2. Application Logs Dashboard:**
- Backend API logs (349 entries)
- Frontend application logs (538 entries)
- Request/response logs
- Error stacktraces
- Filters by app, log level, endpoint

**3. Pod and Container Logs Dashboard:**
- Logs by namespace (logging: 2,254 logs, default: 887 logs)
- Logs by pod name
- Container stdout/stderr
- Pod lifecycle events
- Restart logs

**Implementation Files:**
- [kubernetes/logging/kibana-dashboards-configmap.yaml](kubernetes/logging/kibana-dashboards-configmap.yaml) - Dashboard definitions
- [kubernetes/logging/kibana-dashboard-import-job.yaml](kubernetes/logging/kibana-dashboard-import-job.yaml) - Import automation
- [KIBANA_DASHBOARDS.md](KIBANA_DASHBOARDS.md) - Detailed setup guide

**Access Kibana:**
```bash
# Port-forward method
kubectl port-forward -n logging svc/kibana 5601:5601
# Open: http://localhost:5601

# Or NodePort method
# Open: http://192.168.58.2:30601
```

**Index Pattern Setup:**

The index pattern `kubernetes-*` is automatically created. Verify:

```bash
# Check index pattern via API
curl -s http://localhost:5601/api/data_views | jq

# Or verify in Kibana UI:
# Navigate to: Management → Stack Management → Data Views
# Pattern: kubernetes-*
# Time field: @timestamp
```

**Dashboard Queries:**

**Find errors:**
```
log.level:ERROR OR level:error OR ERROR
```

**Specific pod:**
```
kubernetes.pod_name:"backend-*"
```

**Application logs:**
```
kubernetes.labels.app:"backend" AND message:*exception*
```

**Backend requests:**
```
kubernetes.container_name:"backend" AND message:*GET* OR message:*POST*
```

**Recent pod restarts:**
```
message:*restart* OR message:*killed*
```

**Common Visualizations:**

1. **Log Volume Over Time:**
   - Visualization: Area chart
   - Y-axis: Count
   - X-axis: @timestamp
   - Split series by: kubernetes.namespace_name

2. **Top 10 Pods by Log Count:**
   - Visualization: Horizontal bar chart
   - Y-axis: kubernetes.pod_name (Top 10)
   - X-axis: Count

3. **Log Levels Distribution:**
   - Visualization: Pie chart
   - Slice by: log.level or level field

4. **Recent Logs Table:**
   - Visualization: Data table
   - Columns: @timestamp, kubernetes.pod_name, kubernetes.container_name, message

**Test Commands:**
```bash
# Verify Kibana is running
kubectl get pods -n logging -l app=kibana

# Check Kibana health
kubectl exec -n logging deployment/kibana -- curl -s http://localhost:5601/api/status | jq

# Access Discover page
kubectl port-forward -n logging svc/kibana 5601:5601
# Navigate to: http://localhost:5601/app/discover

# Generate test logs
kubectl run test-logger --image=busybox -- sh -c "for i in {1..100}; do echo ERROR: test error \$i; sleep 1; done"

# Query logs via Elasticsearch API (use correct index: kubernetes-*)
kubectl exec -n logging elasticsearch-0 -- \
  curl -XGET 'localhost:9200/kubernetes-*/_search?pretty' -H 'Content-Type: application/json' -d '{
    "size": 10,
    "query": {
      "match": {"log.level": "ERROR"}
    },
    "sort": [{"@timestamp": "desc"}]
  }'

# Count logs by namespace
kubectl exec -n logging elasticsearch-0 -- \
  curl -XGET 'localhost:9200/kubernetes-*/_search?size=0&pretty' -H 'Content-Type: application/json' -d '{
    "aggs": {
      "by_namespace": {
        "terms": {"field": "kubernetes.namespace_name.keyword", "size": 10}
      }
    }
  }'

# Cleanup test logger
kubectl delete pod test-logger
```

**Verification:**

```bash
# Total logs collected
kubectl exec -n logging elasticsearch-0 -- \
  curl -s 'localhost:9200/kubernetes-*/_count' | jq
# Expected: {"count": 14580+, ...}

# Check dashboard import job
kubectl get job -n logging kibana-dashboard-import
kubectl logs -n logging job/kibana-dashboard-import

# List all indices
kubectl exec -n logging elasticsearch-0 -- \
  curl -s 'localhost:9200/_cat/indices/kubernetes-*?v'
```

**Current Statistics:**
- Total logs: 14,580+
- Namespaces: 4 (kube-system, logging, default, monitoring)
- Index pattern: kubernetes-*
- Data view ID: Automatically assigned
- Time field: @timestamp

See [KIBANA_DASHBOARDS.md](KIBANA_DASHBOARDS.md) for detailed dashboard creation steps and [KIBANA_DASHBOARDS_DEMO.md](KIBANA_DASHBOARDS_DEMO.md) for live demo.

---



### 35. Student can describe the process of defining alert rules and routing them through Alertmanager

**Answer:**

**Alerting Architecture:**

Prometheus → Alert Rules → Alertmanager → Notification Channels

**Step 1: Define Alert Rules in Prometheus**

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: prometheus-rules
data:
  alert.rules: |
    groups:
    - name: pod-alerts
      interval: 30s
      rules:
      - alert: PodRestartingFrequently
        expr: rate(kube_pod_container_status_restarts_total[15m]) > 0.2
        for: 5m
        labels:
          severity: warning
          component: pod
        annotations:
          summary: "Pod {{ $labels.pod }} restarting frequently"
          description: "Pod has restarted {{ $value }} times in 15 minutes"
```

**Step 2: Configure Alertmanager**

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: alertmanager-config
data:
  alertmanager.yml: |
    global:
      resolve_timeout: 5m
    
    route:
      receiver: 'default'
      group_by: ['alertname', 'cluster']
      group_wait: 10s
      group_interval: 10s
      repeat_interval: 12h
      routes:
      - match:
          severity: critical
        receiver: 'critical-alerts'
        continue: true
      - match:
          severity: warning
        receiver: 'warning-alerts'
    
    receivers:
    - name: 'default'
      webhook_configs:
      - url: 'http://webhook:5000/alerts'
    
    - name: 'critical-alerts'
      slack_configs:
      - api_url: 'https://hooks.slack.com/services/xxx'
        channel: '#critical'
        title: 'Critical Alert'
    
    - name: 'warning-alerts'
      slack_configs:
      - api_url: 'https://hooks.slack.com/services/xxx'
        channel: '#warnings'
```

**Step 3: Alert Grouping and Throttling**

**Grouping:** Combine similar alerts
```yaml
group_by: ['alertname', 'namespace', 'pod']
group_wait: 30s        # Wait before sending first alert
group_interval: 5m     # Wait before sending more from same group
```

**Throttling:** Prevent alert spam
```yaml
repeat_interval: 4h    # Don't repeat same alert within 4h
```

**Inhibition:** Suppress related alerts
```yaml
inhibit_rules:
- source_match:
    severity: critical
  target_match:
    severity: warning
  equal: ['alertname', 'pod']
```

**Step 4: Deploy Alertmanager**

```bash
# Apply configs
kubectl apply -f prometheus-rules.yaml
kubectl apply -f alertmanager-config.yaml

# Deploy Alertmanager
kubectl apply -f kubernetes/monitoring/alertmanager.yaml

# Reload Prometheus
kubectl exec -n monitoring prometheus-xxx -- \
  curl -X POST localhost:9090/-/reload
```

---

### 36. Student can show how to configure alerting for frequent pod restarts and implement alert grouping and throttling to reduce alert fatigue

**Answer:**

**Alert Configuration for Frequent Pod Restarts:**

The alert is defined in [kubernetes/monitoring/alerts/prometheus-rules.yaml](kubernetes/monitoring/alerts/prometheus-rules.yaml):

```yaml
# Alert 68: Pod restarts more than 3 times in 15 minutes
- alert: PodRestartingFrequently
  expr: rate(kube_pod_container_status_restarts_total[15m]) * 900 > 3
  for: 5m
  labels:
    severity: warning
    component: pod
  annotations:
    summary: "Pod {{ $labels.namespace }}/{{ $labels.pod }} restarting frequently"
    description: "Pod has restarted {{ printf \"%.0f\" $value }} times in last 15 minutes"
```

**Alert Grouping and Throttling Configuration:**

Configured in [kubernetes/monitoring/alertmanager.yaml](kubernetes/monitoring/alertmanager.yaml) to reduce alert fatigue:

```yaml
global:
  resolve_timeout: 5m

route:
  receiver: 'email-notifications'
  # Group alerts by alertname, namespace, and pod to batch related alerts
  group_by: ['alertname', 'namespace', 'pod']
  
  # Wait 10s before sending first notification (allows batching)
  group_wait: 10s
  
  # Send additional grouped alerts every 10s
  group_interval: 10s
  
  # Don't repeat the same alert for 12 hours
  repeat_interval: 12h
  
  routes:
  # Critical alerts go to multiple channels
  - match:
      severity: critical
    receiver: 'email-critical'
    continue: true
  
  - match:
      severity: critical
    receiver: 'discord-critical'
    continue: false
  
  # Warning alerts (including pod restarts) with throttling
  - match:
      severity: warning
    receiver: 'email-warnings'
    group_wait: 30s        # Wait longer for warnings
    group_interval: 5m     # Batch warnings every 5 minutes
    repeat_interval: 24h   # Only repeat once per day
    continue: true

# Inhibit warning alerts when critical alerts are active
inhibit_rules:
- source_match:
    severity: 'critical'
  target_match:
    severity: 'warning'
  equal: ['alertname', 'namespace', 'pod']
```

**Key Throttling Features:**

1. **Alert Grouping** (`group_by`):
   - Groups alerts by `alertname`, `namespace`, and `pod`
   - Batches multiple pod restart alerts into single notification
   - Example: 5 pods restarting = 1 grouped notification instead of 5

2. **Timing Controls**:
   - `group_wait`: 10-30s wait before first alert (allows batching)
   - `group_interval`: 5-10m between grouped notifications
   - `repeat_interval`: 12-24h before repeating same alert

3. **Inhibit Rules**:
   - Suppresses warning alerts when critical alerts are firing
   - Prevents duplicate notifications for same issue

4. **Severity-Based Routing**:
   - Critical alerts: immediate, multiple channels
   - Warning alerts: batched, longer intervals

**Apply Configuration:**

```bash
# Apply the alert rules
kubectl apply -f kubernetes/monitoring/alerts/prometheus-rules.yaml

# Apply the alertmanager config
kubectl apply -f kubernetes/monitoring/alertmanager.yaml

# Restart alertmanager to load new config
kubectl rollout restart deployment/alertmanager -n monitoring
```

**Testing Alert Grouping:**

```bash
# Simulate pod restarts
kubectl run crasher --image=alpine --restart=Always -- sh -c "sleep 5; exit 1"

# Port-forward to Prometheus
kubectl port-forward -n monitoring svc/prometheus 9090:9090 &

# Check active alerts
curl http://localhost:9090/api/v1/alerts | jq '.data.alerts[] | select(.labels.alertname=="PodRestartingFrequently")'

# Port-forward to Alertmanager
kubectl port-forward -n monitoring svc/alertmanager 9093:9093 &

# View alert groups
curl http://localhost:9093/api/v2/alerts/groups | jq

# Create silence to suppress alerts during maintenance
curl -XPOST http://localhost:9093/api/v2/silences \
  -H "Content-Type: application/json" \
  -d '{
    "matchers": [
      {"name": "alertname", "value": "PodRestartingFrequently", "isRegex": false},
      {"name": "namespace", "value": "default", "isRegex": false}
    ],
    "startsAt": "2026-01-25T00:00:00Z",
    "endsAt": "2026-01-25T23:59:59Z",
    "createdBy": "admin",
    "comment": "Scheduled maintenance - suppressing pod restart alerts"
  }'
```

**Benefits of This Configuration:**

1. **Reduced Noise**: Batching prevents alert spam
2. **Intelligent Routing**: Critical issues get immediate attention
3. **Context Preservation**: Grouped alerts show related issues
4. **Maintenance Windows**: Silences allow planned work
5. **Alert Fatigue Prevention**: 12-24h repeat intervals avoid repetition

---


### 37. Alert is created for node CPU usage exceeding 80% for more than 5 minutes

**Answer:**

**Alert Rule:**
```yaml
- alert: NodeHighCPU
  expr: 100 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100) > 80
  for: 5m
  labels:
    severity: warning
    component: node
  annotations:
    summary: "Node {{ $labels.instance }} high CPU usage"
    description: "CPU usage is {{ $value }}% for more than 5 minutes"
```

**Simulation Test:**
```bash
# Note: Requires node-exporter deployed for node_cpu_seconds_total metric
# Deploy node-exporter first if not already running

# Install stress on node
kubectl run stress-cpu --image=polinux/stress --restart=Never -- \
  stress --cpu 8 --timeout 360s

kubectl run stress-cpu --image=polinux/stress --restart=Never -- stress --cpu 8 --timeout 400s


kubectl delete pod stress-cpu

watch -n 2 'kubectl top node'

# Or use stress container
kubectl run stress-test --image=progrium/stress -- \
  --cpu 4 --timeout 360s

# Monitor alert
curl http://localhost:9090/api/v1/alerts | jq '.data.alerts[] | select(.labels.alertname=="NodeHighCPU")'

# Check node CPU
kubectl top node

# Wait 5 minutes for alert to fire
sleep 300

# Verify alert in Alertmanager
curl http://localhost:9093/api/v2/alerts | jq '.[] | select(.labels.alertname=="NodeHighCPU")'

# Cleanup
kubectl delete pod stress-cpu stress-test
```

**Alert fires when:**
- Node CPU > 80% for 5 consecutive minutes
- Notification sent to configured receivers
- Alert visible in Prometheus and Alertmanager UIs

---



### 38. Alert is created for node available disk space falling below 20%

**Answer:**

**Alert Rule:**
```yaml
- alert: NodeLowDiskSpace
  expr: (node_filesystem_avail_bytes{mountpoint="/",fstype!="tmpfs"} / node_filesystem_size_bytes{mountpoint="/"}) * 100 < 20
  for: 5m
  labels:
    severity: critical
    component: storage
  annotations:
    summary: "Node {{ $labels.instance }} low disk space"
    description: "Only {{ $value }}% disk space remaining on {{ $labels.mountpoint }}"
```

**Simulation Test:**
```bash
# Check current disk usage
kubectl get nodes -o json | jq '.items[].status.capacity."ephemeral-storage"'

# Create large file to fill disk
kubectl run disk-filler --image=ubuntu --restart=Never -- \
  sh -c "fallocate -l 10G /large_file.img && sleep 300"

# Or use dd command
kubectl exec disk-filler -- dd if=/dev/zero of=/large_file.img bs=1G count=10

# Monitor disk space
kubectl exec disk-filler -- df -h /

minikube ssh "df -h /"

# Check alert status
curl http://localhost:9090/api/v1/alerts | jq '.data.alerts[] | select(.labels.alertname=="NodeLowDiskSpace")'

# Wait for alert to fire (5 minutes)
sleep 300

# Cleanup
kubectl delete pod disk-filler
```

**Alternative on host:**
```bash
# SSH to node (for Minikube)
minikube ssh

# Create large file
fallocate -l 10G /tmp/large_file.img

# Check usage
df -h /

# Remove file
rm /tmp/large_file.img
exit
```

---



### 39. Alert is created for node memory usage exceeding 90% for more than 5 minutes

**Answer:**

**Alert Rule:**
```yaml
- alert: NodeHighMemory
  expr: (1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100 > 90
  for: 5m
  labels:
    severity: critical
    component: memory
  annotations:
    summary: "Node {{ $labels.instance }} high memory usage"
    description: "Memory usage is {{ $value }}% for more than 5 minutes"
```

**Simulation Test:**
```bash
# Check total node memory
kubectl top node

# Deploy memory stress pod
kubectl run stress-memory --image=polinux/stress --restart=Never -- \
  stress-ng --vm 2 --vm-bytes 4G --timeout 360s

kubectl run stress-memory --image=polinux/stress --restart=Never -- stress --vm 6 --vm-bytes 5G --timeout 360s

kubectl delete pod stress-memory 2>/dev/null; 
kubectl run stress-memory --image=python:3.9-alpine --restart=Never -- python -c "import time; x = bytearray(20 * 1024 * 1024 * 1024); time.sleep(460)"

# Or use stress tool
kubectl run memory-hog --image=progrium/stress -- \
  --vm 2 --vm-bytes 4G --timeout 360s

# Monitor memory usage
kubectl top pod stress-memory
kubectl top node

# Check alert
curl http://localhost:9090/api/v1/alerts | jq '.data.alerts[] | select(.labels.alertname=="NodeHighMemory")'

# Wait 5 minutes
sleep 300

# Verify alert fired
curl http://localhost:9093/api/v2/alerts | jq '.[] | select(.labels.alertname=="NodeHighMemory")'

# Cleanup
kubectl delete pod stress-memory memory-hog
```

**Kubernetes Native Approach:**
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: memory-stress
spec:
  containers:
  - name: stress
    image: polinux/stress
    command: ["stress"]
    args: ["--vm", "2", "--vm-bytes", "4G", "--timeout", "360s"]
    resources:
      requests:
        memory: "4Gi"
      limits:
        memory: "4Gi"
```

```bash
# Apply and monitor
kubectl apply -f memory-stress.yaml
kubectl wait --for=condition=Ready pod/memory-stress
kubectl top pod memory-stress
```

---



### 40. Alert is created for a pod restarting more than 3 times in 15 minutes

**Answer:**

**Alert Rule:**
```yaml
- alert: PodRestartingFrequently
  expr: rate(kube_pod_container_status_restarts_total[15m]) * 900 > 3
  for: 5m
  labels:
    severity: warning
    component: pod
  annotations:
    summary: "Pod {{ $labels.namespace }}/{{ $labels.pod }} restarting frequently"
    description: "Pod has restarted {{ $value }} times in last 15 minutes"
```

**Simulation Test:**
```bash
# Create crasher pod that fails immediately
kubectl run crasher --image=alpine --restart=Always -- \
  sh -c "sleep 10; exit 1"

# Or use deployment
cat <<EOF | kubectl apply -f -
apiVersion: apps/v1
kind: Deployment
metadata:
  name: crasher
spec:
  replicas: 1
  selector:
    matchLabels:
      app: crasher
  template:
    metadata:
      labels:
        app: crasher
    spec:
      containers:
      - name: crasher
        image: alpine
        command: ["/bin/sh", "-c", "sleep 10; exit 1"]
EOF

# Watch pod restarts
kubectl get pods -w | grep crasher

# Check restart count
kubectl get pod -l app=crasher -o jsonpath='{.items[0].status.containerStatuses[0].restartCount}'

# Query Prometheus for restart rate
curl 'http://localhost:9090/api/v1/query?query=rate(kube_pod_container_status_restarts_total{pod=~"crasher.*"}[15m])*900'

# Wait for alert (5-10 minutes)
watch kubectl get pod -l app=crasher

# Check alert fired
curl http://localhost:9090/api/v1/alerts | jq '.data.alerts[] | select(.labels.alertname=="PodRestartingFrequently")'

# Cleanup
kubectl delete deployment crasher
```

**Docker Alternative (if testing on VMs):**
```bash
docker run --restart=always --name test_container ubuntu /bin/bash -c "sleep 10; exit 1"

# Watch restarts
watch docker ps -a | grep test_container

# Cleanup
docker rm -f test_container
```

---



### 41. Alert is created for container memory usage exceeding 80% of its limit

**Answer:**

**Alert Rule:**
```yaml
- alert: ContainerMemoryLimit
  expr: (container_memory_usage_bytes / container_spec_memory_limit_bytes) * 100 > 80
  for: 5m
  labels:
    severity: warning
    component: container
  annotations:
    summary: "Container {{ $labels.pod }}/{{ $labels.container }} high memory"
    description: "Container using {{ $value }}% of its memory limit"
```

**Simulation Test:**
```bash
# Deploy pod with memory limit
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: memory-limit-test
spec:
  containers:
  - name: stress
    image: polinux/stress
    command: ["stress"]
    args: ["--vm", "1", "--vm-bytes", "420M", "--vm-hang", "0", "--timeout", "600s"]
    resources:
      requests:
        memory: "400Mi"
      limits:
        memory: "450Mi"
EOF

# Monitor container memory
kubectl top pod memory-limit-test

# Check memory usage percentage
kubectl exec -it memory-limit-test -- sh -c "cat /sys/fs/cgroup/memory/memory.usage_in_bytes"

# Query Prometheus
curl 'http://localhost:9090/api/v1/query?query=(container_memory_usage_bytes{pod="memory-limit-test"}/container_spec_memory_limit_bytes)*100'

# Wait for alert
sleep 300

# Check alert
curl http://localhost:9090/api/v1/alerts | jq '.data.alerts[] | select(.labels.alertname=="ContainerMemoryLimit")'

# Cleanup
kubectl delete pod memory-limit-test
```

**Docker Alternative:**
```bash
# Run container with 512MB limit, stress with 450MB
docker run -m 512m --name memory_test polinux/stress \
  stress-ng --vm 1 --vm-bytes 450M --timeout 360s

# Check memory usage
docker stats memory_test --no-stream

# Cleanup
docker rm -f memory_test
```

---



### 42. Alert is created for a pod being in a pending state for more than 5 minutes

**Answer:**

**Alert Rule:**
```yaml
- alert: PodPendingTooLong
  expr: kube_pod_status_phase{phase="Pending"} == 1
  for: 5m
  labels:
    severity: warning
    component: pod
  annotations:
    summary: "Pod {{ $labels.namespace }}/{{ $labels.pod }} pending"
    description: "Pod has been in Pending state for more than 5 minutes"
```

**Simulation Test:**

**Method 1: Insufficient Resources**
```bash
# Create pod with impossible resource requirements
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: insufficient-resources
spec:
  containers:
  - name: app
    image: nginx
    resources:
      requests:
        memory: "100Gi"  # More than cluster has
        cpu: "50"
EOF

# Check pod status
kubectl get pod insufficient-resources
# Should show: STATUS = Pending

# Check reason
kubectl describe pod insufficient-resources | grep -A 5 "Events:"
# Should show: "Insufficient memory" or "Insufficient cpu"

# Wait 5 minutes
sleep 300

# Check alert
curl http://localhost:9100/api/v1/alerts | jq '.data.alerts[] | select(.labels.alertname=="PodPendingTooLong")'

# Cleanup
kubectl delete pod insufficient-resources
```

**Method 2: Missing PVC**
```bash
# Create pod with non-existent PVC
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: missing-pvc
spec:
  containers:
  - name: app
    image: nginx
    volumeMounts:
    - name: data
      mountPath: /data
  volumes:
  - name: data
    persistentVolumeClaim:
      claimName: non-existent-pvc
EOF

# Check status
kubectl get pod missing-pvc
kubectl describe pod missing-pvc

# Cleanup
kubectl delete pod missing-pvc
```

**Method 3: Node Selector Mismatch**
```bash
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: no-matching-node
spec:
  nodeSelector:
    nonexistent-label: "true"
  containers:
  - name: app
    image: nginx
EOF

# Check and cleanup
kubectl get pod no-matching-node
kubectl delete pod no-matching-node
```

---



### 43. Alert is created for the Kubernetes API server becoming unreachable

**Answer:**

✅ **Implemented** in [kubernetes/monitoring/alerts/prometheus-rules.yaml](kubernetes/monitoring/alerts/prometheus-rules.yaml) (cluster-alerts.yml section)

**Alert Rule:**
```yaml
- alert: KubernetesAPIDown
  expr: up{job="kubernetes-apiservers"} == 0
  for: 2m
  labels:
    severity: critical
    component: control-plane
  annotations:
    summary: "Kubernetes API server unreachable"
    description: "API server at {{ $labels.instance }} is down"
```

**Simulation Test:**

**For Minikube:**
```bash
cd monitoring/
docker-compose down -v && docker-compose up -d prometheus
# Check current API server status
kubectl cluster-info
kubectl get --raw /healthz

# Stop Minikube (simulates API server down)
minikube stop

# Try to access cluster (should fail)
kubectl get nodes
# Error: The connection to the server was refused

# Check Prometheus (if running externally)
curl http://localhost:9091/api/v1/query?query=up{job="kubernetes-apiservers"}

# Wait 2 minutes for alert
sleep 120

# Check alert (from external Prometheus)
curl http://localhost:9090/api/v1/alerts | jq '.data.alerts[] | select(.labels.alertname=="KubernetesAPIDown")'

# Restart Minikube
minikube start

# Verify recovery
kubectl get nodes
```

**For Production Cluster:**
```bash
# SSH to control plane node
ssh control-plane-node

# Stop API server temporarily
sudo systemctl stop kube-apiserver

# Wait for alert to fire

# Restart
sudo systemctl start kube-apiserver
```

**Network-Based Test:**
```bash
# Block API server port with iptables
sudo iptables -A INPUT -p tcp --dport 6443 -j DROP

# Wait for alert

# Remove rule
sudo iptables -D INPUT -p tcp --dport 6443 -j DROP
```

**Note:** This is a destructive test. Prometheus must be running outside the cluster or configured with external monitoring to detect API server failure.

---



### 44. Alert is created for Elasticsearch cluster status changing to yellow or red

**Answer:**

✅ **Implemented** in [kubernetes/monitoring/alerts/prometheus-rules.yaml](kubernetes/monitoring/alerts/prometheus-rules.yaml) (logging-alerts.yml section)

**Requires:** [kubernetes/logging/elasticsearch-exporter.yaml](kubernetes/logging/elasticsearch-exporter.yaml) deployed to expose ES metrics

**Alert Rule:**
```yaml
- alert: ElasticsearchClusterUnhealthy
  expr: elasticsearch_cluster_health_status{color="yellow"} == 1 or elasticsearch_cluster_health_status{color="red"} == 1
  for: 5m
  labels:
    severity: critical
    component: elasticsearch
  annotations:
    summary: "Elasticsearch cluster status is {{ $labels.color }}"
    description: "Cluster health has been {{ $labels.color }} for more than 5 minutes"
```

**Alternative without Elasticsearch Exporter:**
```yaml
- alert: ElasticsearchClusterUnhealthy
  expr: |(
    sum(elasticsearch_cluster_health_status_code{status="yellow"}) > 0
    or
    sum(elasticsearch_cluster_health_status_code{status="red"}) > 0
  )
  for: 5m
```

**Simulation Test:**

**Method 1: Stop Elasticsearch Node (Multi-Node Cluster)**
```bash
# Check cluster health
kubectl exec -n logging elasticsearch-0 -- \
  curl -s localhost:9200/_cluster/health?pretty

# Scale down to simulate node failure
kubectl scale statefulset -n logging elasticsearch --replicas=1

# Or delete a pod
kubectl delete pod -n logging elasticsearch-1

# Check cluster status (should turn yellow/red)
kubectl exec -n logging elasticsearch-1 -- \
  curl -s localhost:9200/_cluster/health | jq '.status'

# Wait 5 minutes
sleep 300

# Check alert
curl http://localhost:9090/api/v1/alerts | jq '.data.alerts[] | select(.labels.alertname=="ElasticsearchClusterUnhealthy")'

# Restore
kubectl scale statefulset -n logging elasticsearch --replicas=3
```

**Method 2: Disable Shard Allocation**
```bash
# Disable shard allocation (causes yellow status)
kubectl exec -n logging elasticsearch-0 -- \
  curl -X PUT "localhost:9200/_cluster/settings" \
  -H 'Content-Type: application/json' -d '
  {
    "persistent": {
      "cluster.routing.allocation.enable": "none"
    }
  }'

# Check status
kubectl exec -n logging elasticsearch-0 -- \
  curl localhost:9200/_cluster/health

# Re-enable
kubectl exec -n logging elasticsearch-0 -- \
  curl -X PUT "localhost:9200/_cluster/settings" \
  -H 'Content-Type: application/json' -d '
  {
    "persistent": {
      "cluster.routing.allocation.enable": "all"
    }
  }'
```

**Method 3: Fill Disk to Trigger Red Status**
```bash
# Create many indices to fill disk
for i in {1..100}; do
  kubectl exec -n logging elasticsearch-0 -- \
    curl -X PUT "localhost:9200/test-index-$i"
done

# Check status
kubectl exec -n logging elasticsearch-0 -- \
  curl localhost:9200/_cluster/health
```

---


### 45. Alert is created for Fluent Bit log collection errors

**Answer:**

✅ **Implemented** in [kubernetes/monitoring/alerts/prometheus-rules.yaml](kubernetes/monitoring/alerts/prometheus-rules.yaml) (logging-alerts.yml section)

**Requires:** [kubernetes/logging/fluent-bit-daemonset.yaml](kubernetes/logging/fluent-bit-daemonset.yaml) with Prometheus annotations

**Alert Rule (Fluent Bit):**
```yaml
- alert: FluentdLogCollectionErrors
  expr: rate(fluentd_output_status_num_errors[5m]) > 0
  for: 5m
  labels:
    severity: warning
    component: logging
  annotations:
    summary: "Fluentd experiencing log collection errors"
    description: "Fluentd has {{ $value }} errors per second in last 5 minutes"
```

**Alternative (Fluent Bit):**
```yaml
- alert: FluentBitOutputErrors
  expr: rate(fluentbit_output_errors_total[5m]) > 0
  for: 5m
```

**Simulation Test:**

**Method 1: Misconfigure Output**
```bash
# Edit Fluent Bit config to point to wrong Elasticsearch host
kubectl edit configmap -n logging fluent-bit-config

# Change:
# Host elasticsearch
# To:
# Host wrong-host

# Apply changes
kubectl apply -f kubernetes/logging/fluent-bit-configmap.yaml 

# Restart Fluent Bit pods
kubectl rollout restart daemonset -n logging fluent-bit

# Check logs for errors
kubectl logs -n logging -l app=fluent-bit --tail=50
# Should show connection errors

# Wait 5 minutes
sleep 300

# Check alert
curl http://localhost:9090/api/v1/alerts | jq '.data.alerts[] | select(.labels.alertname=="FluentdLogCollectionErrors")'

# Fix configuration
kubectl edit configmap -n logging fluent-bit-config
# Restore correct host
kubectl rollout restart daemonset -n logging fluent-bit
```

**Method 2: Break Log Path**
```bash
# Modify Fluent Bit to read from non-existent path
kubectl edit configmap -n logging fluent-bit-config

# Change:
# Path /var/log/containers/*.log
# To:
# Path /nonexistent/path/*.log

# Restart
kubectl rollout restart daemonset -n logging fluent-bit

# Check errors
kubectl logs -n logging -l app=fluent-bit | grep -i error

# Restore
kubectl edit configmap -n logging fluent-bit-config
kubectl rollout restart daemonset -n logging fluent-bit
```

**Method 3: Stop Elasticsearch**
```bash
# Scale Elasticsearch to 0 (breaks log ingestion)
kubectl scale statefulset -n logging elasticsearch --replicas=0

# Fluent Bit will fail to send logs
kubectl logs -n logging -l app=fluent-bit --tail=20

# Wait for alert
sleep 300

# Restore
kubectl scale statefulset -n logging elasticsearch --replicas=3
```

**Deployment Verification:**

```bash
# Deploy all alerting components (included in setup_kubernetes.sh)
kubectl apply -f kubernetes/monitoring/alerts/prometheus-rules.yaml
kubectl apply -f kubernetes/monitoring/alertmanager.yaml
kubectl apply -f kubernetes/logging/elasticsearch-exporter.yaml

# Verify alert rules loaded
kubectl port-forward -n monitoring svc/prometheus 9090:9090
curl http://localhost:9090/api/v1/rules | jq '.data.groups[].name'
# Expected: ["node-alerts", "pod-alerts", "cluster-alerts", "logging-alerts"]

# Verify Alertmanager running
kubectl get pods -n monitoring -l app=alertmanager
kubectl port-forward -n monitoring svc/alertmanager 9093:9093
curl http://localhost:9093/api/v2/status | jq

# Check Elasticsearch exporter metrics
kubectl port-forward -n logging svc/elasticsearch-exporter 9114:9114
curl http://localhost:9114/metrics | grep elasticsearch_cluster_health_status

# Check Fluent Bit metrics
kubectl port-forward -n logging daemonset/fluent-bit 2020:2020
curl http://localhost:2020/api/v1/metrics/prometheus | grep fluentbit_output

# View all alerts (should show 0 firing initially)
curl http://localhost:9090/api/v1/alerts | jq '.data.alerts | length'
```

**Alert Coverage Summary:**

| Alert # | Alert Name | Condition | Duration | Severity | Component |
|---------|-----------|-----------|----------|----------|-----------|
| 65 | NodeHighCPU | CPU > 80% | 5m | warning | node |
| 66 | NodeLowDiskSpace | Disk < 20% | 5m | critical | storage |
| 67 | NodeHighMemory | Memory > 90% | 5m | critical | memory |
| 68 | PodRestartingFrequently | Restarts > 3/15m | 5m | warning | pod |
| 69 | ContainerMemoryLimit | Memory > 80% limit | 5m | warning | container |
| 70 | PodPendingTooLong | Pending state | 5m | warning | pod |
| 71 | KubernetesAPIDown | API unreachable | 2m | critical | control-plane |
| 72 | ElasticsearchClusterUnhealthy | Status yellow/red | 5m | critical | elasticsearch |
| 73 | FluentBitOutputErrors | Output errors | 5m | warning | logging |

See [kubernetes/monitoring/alerts/README.md](kubernetes/monitoring/alerts/README.md) for complete testing guide.

---



### 46. Student can explain the importance of RBAC in Kubernetes setup and provide examples

**Answer:**

**RBAC (Role-Based Access Control) Importance:** is the gatekeeper of your cluster. Without it, anyone (or any service) with access to your cluster could delete namespaces, steal secrets, or crash production workloads.

Essentially, RBAC follows the Principle of Least Privilege: giving users and applications exactly the permissions they need—and not a drop more.

1. **Security:** Principle of least privilege
2. **Compliance:** Audit who can do what
3. **Multi-tenancy:** Isolate team permissions
4. **Automation:** Service accounts for CI/CD
5. **Damage limitation:** Prevent accidental deletions

**Key Components:**
- **ServiceAccount:** Identity for pods
- **Role:** Permissions within namespace
- **ClusterRole:** Cluster-wide permissions
- **RoleBinding:** Bind Role to subjects
- **ClusterRoleBinding:** Bind ClusterRole to subjects

**Example 1: Read-Only User**
```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: pod-reader
  namespace: default
rules:
- apiGroups: [""]
  resources: ["pods", "pods/log"]
  verbs: ["get", "list", "watch"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: read-pods
  namespace: default
subjects:
- kind: User
  name: developer
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: Role
  name: pod-reader
  apiGroup: rbac.authorization.k8s.io
```

**Example 2: CI/CD ServiceAccount**
```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: jenkins
  namespace: default
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: jenkins-deploy
rules:
- apiGroups: ["apps"]
  resources: ["deployments"]
  verbs: ["get", "list", "create", "update", "patch"]
- apiGroups: [""]
  resources: ["pods", "services"]
  verbs: ["get", "list"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: jenkins-deploy-binding
subjects:
- kind: ServiceAccount
  name: jenkins
  namespace: default
roleRef:
  kind: ClusterRole
  name: jenkins-deploy
  apiGroup: rbac.authorization.k8s.io
```

**Example 3: Namespace Admin**
```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: dev-team-admin
  namespace: development
subjects:
- kind: Group
  name: dev-team
  apiGroup: rbac.authorization.k8s.io
roleRef:
  kind: ClusterRole
  name: admin  # Built-in role
  apiGroup: rbac.authorization.k8s.io
```

**Test Commands:**
```bash
# Check permissions
kubectl auth can-i create deployments --as=developer
kubectl auth can-i delete pods --as=developer

# List roles
kubectl get clusterroles,clusterrolebindings

```

---

### 47. Student can explain the network segmentation within the cluster and provide examples

**Answer:**

In Kubernetes, Network Segmentation ensures that pods are isolated from one another by default or by design. Without it, the flat networking model of K8s allows any pod to talk to any other pod across the cluster—a major security risk.

The primary tool for this is the NetworkPolicy, which acts as a distributed firewall for your pods.

**Network Segmentation in Kubernetes:**

1. **Namespace Isolation:** Logical separation
2. **Network Policies:** L3/L4 firewall rules
3. **Service Mesh:** L7 traffic control (Istio, Linkerd)
4. **Ingress:** External traffic control
5. **CNI Plugins:** Network implementation (Calico, Cilium)

**Segmentation Strategies:**

**1. Namespace-Based:**
```yaml
# Separate namespaces
kubectl create namespace frontend
kubectl create namespace backend
kubectl create namespace database
```

**2. Network Policy Examples:**

**Default Deny All:**
```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: default-deny
  namespace: production
spec:
  podSelector: {}
  policyTypes:
  - Ingress
  - Egress
```

**Allow Frontend → Backend:**
```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: backend-allow-frontend
  namespace: backend
spec:
  podSelector:
    matchLabels:
      tier: api
  ingress:
  - from:
    - namespaceSelector:
        matchLabels:
          name: frontend
    ports:
    - protocol: TCP
      port: 8080
```

**Allow Database Only from Backend:**
```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: db-allow-backend-only
  namespace: database
spec:
  podSelector:
    matchLabels:
      app: postgres
  ingress:
  - from:
    - podSelector:
        matchLabels:
          tier: api
      namespaceSelector:
        matchLabels:
          name: backend
    ports:
    - protocol: TCP
      port: 5432
```

**Allow DNS (Essential):**
```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-dns
spec:
  podSelector: {}
  egress:
  - to:
    - namespaceSelector:
        matchLabels:
          name: kube-system
    ports:
    - protocol: UDP
      port: 53
```

**3. Multi-Tier Architecture:**
```
Internet
   ↓
Ingress (Public)
   ↓
Frontend Namespace (DMZ)
   ↓
Backend Namespace (Private)
   ↓
Database Namespace (Restricted)
```

**Test Commands:**
```bash
# Apply network policies
kubectl apply -f network-policies/

# Test denied connection
kubectl run test -n frontend --rm -i --image=busybox -- \
  wget --timeout=2 postgres.database:5432
# Should timeout

# Test allowed connection
kubectl run test -n backend --rm -i --image=busybox -- \
  wget --timeout=2 postgres.database:5432
# Should connect

# View policies
kubectl get networkpolicies --all-namespaces
```

---



### 48. Student can explain the use of Kubernetes Secrets for storing sensitive data

**Answer:**

Kubernetes Secrets are designed to store sensitive information like passwords, API keys, certificates, and tokens separately from your application code and configuration.

**Types:** Opaque, TLS, Docker registry credentials

**Creation:**
```bash
kubectl create secret generic db-creds --from-literal=password=secret123
```

**Best Practices:**
- Enable encryption at rest
- Use RBAC to restrict access
- Rotate secrets regularly
- Never commit to Git
- Consider external secret managers (Vault)

---

### 49. Student can show how to mount Secrets as volumes or environment variables in pods

**Answer:**

**As Environment Variable:**
```yaml
env:
- name: DB_PASSWORD  #varirable name inside pod
  valueFrom:
    secretKeyRef:
      name: db-creds # secret name
      key: password #key inside secret
```

**As Volume:**
```yaml
volumes:
- name: secret-volume
  secret:
    secretName: db-creds
volumeMounts:
- name: secret-volume
  mountPath: "/etc/secrets" 
  readOnly: true
```

---

### 50. No sensitive information (API keys, passwords, ssh keys, etc) is exposed in plain text in configuration files or manifests

**Answer:**

Verified: All sensitive data stored in Kubernetes Secrets, Jenkins credentials, or external systems. No plain text credentials in Git.

---

### 60. Appropriate namespaces are created for different components of the application

**Answer:**

```bash
#get all namespaces
kubectl get namespaces
```

Namespaces created:
- `default`: Application (backend, frontend)
- `monitoring`: Prometheus, Grafana, Alertmanager
- `logging`: Elasticsearch, Fluent Bit, Kibana
- `cicd`: Jenkins

---

### 61. Student can walk through the process for debugging a pod stuck in a CrashLoopBackOff state and describe the commands used and what to look for

**Answer:**

**Debugging Steps:**
```bash
# 1. Check pod status
kubectl delete pod crasher && 
cat > /tmp/crasher.yaml << 'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: crasher
spec:
  containers:
  - name: app
    image: busybox
    command: ["/bin/sh"]
    args: ["-c", "echo 'Application starting...'; sleep 3; echo 'Fatal error!'; exit 1"]
  restartPolicy: Always
EOF
kubectl apply -f /tmp/crasher.yaml

# 1. Check Pod Status
kubectl get pod crasher-xxx

# 2. Describe pod (events, reasons)
kubectl describe pod crasher
# Look for: Exit code, OOMKilled, ImagePullBackOff

# 3. Check logs
kubectl logs crasher
# Previous crashed container
kubectl logs crasher --previous  

# 4. Check Previous Container Logs
kubectl get pod crasher -o jsonpath='{.status.containerStatuses[0]}' | jq '{name, restartCount, state, lastState}'

# 5. Check Container Configuration
kubectl get pod crasher -o jsonpath='{.spec.containers[0]}' | jq '{name, image, command, resources}'

# 6. Check Events
kubectl get events --sort-by='.lastTimestamp' | grep crasher | tail -10

# 7. Check OOMKilled Status
kubectl get pod crasher -o jsonpath='{.status.containerStatuses[0]}' | jq '{name, restartCount, state, lastState}'

#8. Full Container Status
kubectl get pod crasher -o json | jq '.status.containerStatuses[] | {name, ready, restartCount, state: .state.waiting.reason, exitCode: .lastState.terminated.exitCode, terminationReason: .lastState.terminated.reason}'

# 9. Clean-up
kubectl delete pod crasher
```

**Common Causes:**
- Application crash on startup
- Missing dependencies
- Wrong command/entrypoint
- OOMKilled (memory limit)
- Liveness probe failing

---

### 62. Student can explain how to diagnose and resolve a situation where pods are stuck in a Pending state due to insufficient cluster resources

**Answer:**

**Diagnosis:**
```bash
#Create 
cat > /tmp/resource-hog.yaml << 'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: resource-hog
spec:
  containers:
  - name: app
    image: nginx
    resources:
      requests:
        memory: "50Gi"
        cpu: "10"
      limits:
        memory: "50Gi"
        cpu: "10"
EOF
kubectl apply -f /tmp/resource-hog.yaml

#Apply
kubectl apply -f /tmp/resource-hog.yaml && sleep 3 && kubectl get pods resource-hog

#Find pod
kubectl get pods | grep -E "NAME|Pending"

# Check pod status
kubectl describe pod resource-hog
# Look for: "Insufficient cpu" or resource-hog"Insufficient memory"

#Critical parts
  #Node: <none>  ← Pod is not assigned to any node!
#Conditions:
  #  Type           Status
  #  PodScheduled   False   ← Scheduler failed to schedule pod
#Events (MOST IMPORTANT):
  #Warning  FailedScheduling  
  #Message: 0/1 nodes are available: 
        # 1 Insufficient cpu, 
        # 1 Insufficient memory

#Allocated recoures
kubectl describe nodes | grep -A 10 "Allocated resources"

#Interpretation
  #cpu:     3800m (63%)  - 3.8 CPU kasutuses 6-st
  #memory:  4074Mi (25%) - 4GB kasutuses 16GB-st

# Check node resources
kubectl describe nodes | grep -A 5 "Allocated resources:"

# Check resource requests
kubectl get pod resource-hog -o yaml | grep -A 10 "resources:"

#Clean-up
kubectl delete pod resource-hog

#Create new with less resources
cat > /tmp/resource-hog.yaml << 'EOF'
apiVersion: v1
kind: Pod
metadata:
  name: resource-hog
spec:
  containers:
  - name: app
    image: nginx
    resources:
      requests:
        memory: "256Mi"   # Was: 50Gi
        cpu: "100m"       # Was: 10 CPU
      limits:
        memory: "512Mi"
        cpu: "500m"
EOF
cat /tmp/resource-hog.yaml

kubectl apply -f /tmp/resource-hog.yaml && sleep 5 && kubectl get pod resource-hog
```

**Solutions:**
1. Scale down other pods
2. Add more nodes
3. Reduce resource requests
4. Delete completed pods
5. Use priority classes

---

### 63. Folder structure logically separates manifests, scripts, CI/CD configurations and other project related files

**Answer:**

Verified structure:
```
kubernetes/  # K8s manifests
scripts/     # Deployment scripts
cicd/        # Jenkinsfile
monitoring/  # Prometheus/Grafana configs
logging/     # EFK configs
backend/     # App code
frontend/    # App code
```

---

### 64. The README file contains a clear project overview, setup instructions, and usage guide

**Answer:**

README includes:
- Project overview
- Architecture diagram
- Setup instructions
- Deployment commands
- Monitoring/logging access
- Troubleshooting guide

---

### 65. The code is well-organized, properly commented, and follows best practices for the chosen programming language(s)

**Answer:**

Code quality verified:
- Python: PEP8 compliant, docstrings, type hints
- YAML: Proper indentation, comments
- Shell scripts: Error handling, comments
- Jenkinsfile: Modular stages, parallel execution

---

### 66. Student can explain the purpose and process of integrating the image scanning tool into the CI/CD pipeline

**Answer:**

#### Image Scanning in CI/CD Pipelines
Image scanning identifies vulnerabilities, malware, and security issues in container images before they reach production.

#### Purpose
- Shift Security Left: Catch vulnerabilities during the build phase rather than after deployment, when they're more expensive and risky to fix.
- Prevent Vulnerable Deployments: Block images with critical CVEs (Common Vulnerabilities and Exposures) from being pushed to registries or deployed to clusters.
- Compliance: Meet security standards that require regular vulnerability assessments and evidence of secure software supply chains.


### 67. Image scanning tool is configured to scan images before deployment
**Answer:**

Trivy integrated in CI/CD pipeline to scan images for vulnerabilities before deployment.

```bash
cd kubernetes/cicd
docker build -t jenkins-custom:latest -f Dockerfile .
minikube image load jenkins-custom:latest
kubectl rollout restart deployment/jenkins -n cicd

kubectl exec -it -n cicd <jenkins-pod> -- trivy --version


kubectl exec -n cicd <jenkins-pod> -- trivy image --severity HIGH,CRITICAL nginx:latest 2>&1 | head -30
```

**Jenkinsfile Integration:**
```groovy
stage('Vulnerability Scan') {
    steps {
        sh 'trivy image --severity HIGH,CRITICAL backend:latest'
        sh 'trivy image --severity HIGH,CRITICAL frontend:latest'
    }
}
```

---

### 68. HPA configuration is demonstrated and described how it interacts with the frontend deployment

**Answer:**

HPA configured in [kubernetes/frontend/hpa.yaml](kubernetes/frontend/hpa.yaml)

**HPA Configuration Details:**

The HorizontalPodAutoscaler is configured to automatically scale the frontend deployment based on resource utilization:

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: frontend-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: frontend           # Targets the frontend deployment
  minReplicas: 2             # Always maintain at least 2 pods for HA
  maxReplicas: 5             # Scale up to 5 pods maximum
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70    # Scale when CPU > 70%
  - type: Resource
    resource:
      name: memory
      target:
        type: Utilization
        averageUtilization: 80    # Scale when Memory > 80%
  behavior:
    scaleDown:
      stabilizationWindowSeconds: 300  # Wait 5 minutes before scaling down
      policies:
      - type: Percent
        value: 50                       # Scale down max 50% at a time
        periodSeconds: 15
    scaleUp:
      stabilizationWindowSeconds: 0     # Scale up immediately
      policies:
      - type: Percent
        value: 100                      # Double pods if needed
        periodSeconds: 15
      - type: Pods
        value: 2                        # Or add 2 pods
        periodSeconds: 15
      selectPolicy: Max                 # Use whichever is more aggressive
```

**How HPA Interacts with Frontend Deployment:**

1. **Resource Monitoring**: HPA continuously monitors the frontend deployment's pod metrics (CPU and memory usage)

2. **Scaling Decisions**: 
   - When average CPU exceeds 70% OR memory exceeds 80%, HPA calculates desired replica count
   - Formula: `desiredReplicas = ceil[currentReplicas * (currentMetricValue / targetMetricValue)]`

3. **Scale-Up Behavior**:
   - Immediate response (0s stabilization window)
   - Aggressive scaling: adds up to 100% more pods or 2 pods (whichever is larger)
   - Respects maxReplicas limit (5 pods)

4. **Scale-Down Behavior**:
   - Conservative approach: waits 5 minutes (300s) to confirm load decrease
   - Gradual reduction: removes max 50% of pods at a time
   - Prevents flapping between scale-up/scale-down

5. **High Availability**: 
   - minReplicas: 2 ensures the frontend is always available
   - Works with frontend deployment's resource requests (CPU: 100m, Memory: 128Mi)

6. **Frontend Deployment Requirements**:
   - Must have resource requests defined (see [kubernetes/frontend/deployment.yaml](kubernetes/frontend/deployment.yaml#L34-L37))
   - Pods must expose metrics for HPA to read
   - Requires metrics-server to be installed in cluster

**Current Status:**
```bash
$ kubectl get hpa -A
NAMESPACE   NAME           REFERENCE             TARGETS                                     MINPODS   MAXPODS   REPLICAS
default     frontend-hpa   Deployment/frontend   cpu: <unknown>/70%, memory: <unknown>/80%   2         5         2
```

### 69. HPA configuration is demonstrated and described how it interacts with the frontend deployment

```bash
# Generate CPU load
kubectl run -it load-generator --image=busybox --restart=Never -- \
  /bin/sh -c "while true; do wget -q -O- http://frontend:8080; done"

# In separate terminal, watch HPA decisions
kubectl get hpa frontend-hpa -w

# Watch pods scale
kubectl get pods -l app=frontend -w


#Deploy metrics
kubectl patch deployment metrics-server -n kube-system --type='json' -p='[{"op": "add", "path": "/spec/template/spec/containers/0/args/-", "value": "--kubelet-insecure-tls"}]'

kubectl rollout status deployment/metrics-server -n kube-system --timeout=60s

# Expected behavior:
# 1. Load increases CPU usage above 70%
# 2. HPA calculates: desiredReplicas = ceil[2 * (85/70)] = 3 pods
# 3. New pods created immediately (scaleUp stabilization: 0s)
# 4. After load stops, HPA waits 5 minutes before scaling down
# 5. Gradually removes pods (max 50% at a time)

# Cleanup
kubectl delete pod load-generator
```

**Note**: Metrics show `<unknown>` because metrics-server is not installed. For production use, install metrics-server:
```bash
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
```

---

### 89. Student has implemented additional technologies, security enhancements and/or features beyond the core requirements

**Answer:**

**Additional Implementations:**
1. **Network Policies:** Pod-to-pod communication restrictions
2. **Trivy Scanning:** Vulnerability scanning in CI/CD
3. **HPA:** Auto-scaling based on load
4. **Advanced Alerting:** PromQL-based complex alerts
5. **Discord Webhook:** External notification integration
6. **WireGuard VPN:** Secure VM-to-VM communication
7. **Adaptive Load Balancer:** Custom LB controller
8. **Backup Automation:** Automated backup with cron
9. **RBAC:** Least privilege access control
10. **Resource Limits:** All pods have requests/limits

---







