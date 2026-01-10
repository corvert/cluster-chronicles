# Kibana Dashboards Guide

## Access Kibana

### Option 1: NodePort (Direct Access)
```bash
# Get Minikube IP
minikube ip
# Example: 192.168.58.2

# Access Kibana at:
http://192.168.58.2:30601
```

### Option 2: Port Forward (Localhost)
```bash
kubectl port-forward -n logging svc/kibana 5601:5601
# Access at: http://localhost:5601
```

## Initial Setup

### 1. Create Index Pattern (Data View)

1. Open Kibana
2. Go to **Stack Management** → **Data Views**
3. Click **Create data view**
4. Configure:
   - **Name**: Kubernetes Logs
   - **Index pattern**: `kubernetes-*`
   - **Timestamp field**: `@timestamp`
5. Click **Save data view to Kibana**

### 2. Verify Data

Go to **Discover** and you should see logs appearing.

## Dashboard Views

### 1. Cluster Logs Dashboard

**Purpose**: Overview of all cluster logs across all namespaces

**Setup in Discover**:
1. Go to **Discover**
2. Select index pattern: `kubernetes-*`
3. Time range: Last 15 minutes (or adjust as needed)
4. Add columns (click + next to fields):
   - `kubernetes.namespace_name`
   - `kubernetes.pod_name`
   - `kubernetes.container_name`
   - `log`

**Useful Queries**:
- All logs: `*`
- Specific namespace: `kubernetes.namespace_name: "default"`
- Multiple namespaces: `kubernetes.namespace_name: (default OR monitoring OR logging)`

**Visualizations to Create**:

**Logs by Namespace (Pie Chart)**:
1. Go to **Visualize Library** → **Create visualization**
2. Select **Pie**
3. Data source: `kubernetes-*`
4. Metrics: Count
5. Buckets: Split slices → Terms → `kubernetes.namespace_name.keyword`
6. Save as "Logs by Namespace"

**Log Timeline (Line Chart)**:
1. Create visualization → **Line**
2. Metrics: Count
3. Buckets: X-axis → Date Histogram → `@timestamp`
4. Save as "Cluster Log Timeline"

---

### 2. Application Logs Dashboard

**Purpose**: Monitor backend and frontend application logs

**Setup in Discover**:
1. Go to **Discover**
2. Select index pattern: `kubernetes-*`
3. Add KQL filter: `kubernetes.labels.app: "backend" OR kubernetes.labels.app: "frontend"`
4. Add columns:
   - `kubernetes.labels.app`
   - `kubernetes.pod_name`
   - `kubernetes.container_name`
   - `log`

**Useful Queries**:
- Backend only: `kubernetes.labels.app: "backend"`
- Frontend only: `kubernetes.labels.app: "frontend"`
- Errors: `log: *error* OR log: *ERROR* OR log: *exception*`
- HTTP requests: `log: *GET* OR log: *POST* OR log: *PUT* OR log: *DELETE*`

**Key Metrics to Track**:
- Request counts
- Error rates
- Response times (if logged)
- API endpoint usage

**Visualizations**:

**Application Logs Timeline**:
1. Create visualization → **Area**
2. Metrics: Count
3. Buckets: X-axis → Date Histogram → `@timestamp`
4. Buckets: Split series → Terms → `kubernetes.labels.app.keyword`
5. Apply filter: `kubernetes.labels.app: "backend" OR kubernetes.labels.app: "frontend"`

**Logs by Application**:
1. Create visualization → **Pie**
2. Metrics: Count
3. Buckets: Split slices → Terms → `kubernetes.labels.app.keyword`
4. Apply same filter

---

### 3. Pod and Container Logs Dashboard

**Purpose**: Detailed debugging of specific pods and containers

**Setup in Discover**:
1. Go to **Discover**
2. Select index pattern: `kubernetes-*`
3. Add columns:
   - `kubernetes.namespace_name`
   - `kubernetes.pod_name`
   - `kubernetes.container_name`
   - `stream` (stdout or stderr)
   - `log`

**Filtering Examples**:

**By Pod Name**:
```
kubernetes.pod_name: "backend-*"
```

**By Container**:
```
kubernetes.container_name: "backend"
```

**By Stream Type**:
```
stream: "stderr"
```

**Errors Only**:
```
stream: "stderr" OR log: *error* OR log: *ERROR* OR log: *fail*
```

**Specific Pod and Errors**:
```
kubernetes.pod_name: "backend-5678876bb9-smx8j" AND (stream: "stderr" OR log: *error*)
```

**Visualizations**:

**Top Pods by Log Volume (Bar Chart)**:
1. Create visualization → **Horizontal bar**
2. Metrics: Count
3. Buckets: Y-axis → Terms → `kubernetes.pod_name.keyword`
4. Sort by metric descending, show top 10

**Pods by Namespace (Table)**:
1. Create visualization → **Data table**
2. Metrics: Count
3. Buckets:
   - Split rows → Terms → `kubernetes.namespace_name.keyword`
   - Split rows → Terms → `kubernetes.pod_name.keyword`

**Stream Type Distribution (Pie)**:
1. Create visualization → **Pie**
2. Metrics: Count
3. Buckets: Split slices → Terms → `stream.keyword`

---

## Advanced Features

### Search Tips

1. **Wildcard Search**: Use `*` for wildcard
   ```
   log: *connection*
   ```

2. **Boolean Operators**: AND, OR, NOT
   ```
   log: (error OR warning) AND NOT timeout
   ```

3. **Field Exists**:
   ```
   kubernetes.labels.app: *
   ```

4. **Range Queries**:
   ```
   @timestamp >= "2026-01-10T00:00:00"
   ```

### Creating Dashboards

1. Go to **Dashboard** → **Create dashboard**
2. Click **Add panel**
3. Add saved visualizations or create new ones
4. Arrange and resize panels
5. Save dashboard with a name

### Recommended Dashboard Layout

**Cluster Overview Dashboard**:
- Row 1: Recent logs (full width)
- Row 2: Logs by namespace (left), Log levels over time (right)
- Row 3: Top pods by volume, Container errors

**Application Monitoring Dashboard**:
- Row 1: Application logs search
- Row 2: Backend vs Frontend timeline
- Row 3: Error rate by app, Request distribution

**Debugging Dashboard**:
- Row 1: Pod logs with filters
- Row 2: Pod table by namespace
- Row 3: Stream distribution, Top error pods

---

## Alerting (Optional)

You can set up alerts in Kibana:

1. Go to **Stack Management** → **Rules and Connectors**
2. Create rule
3. Set conditions (e.g., error count threshold)
4. Configure actions (email, webhook, etc.)

---

## Useful Fields Reference

| Field | Description |
|-------|-------------|
| `@timestamp` | Log timestamp |
| `log` | Actual log message |
| `stream` | stdout or stderr |
| `kubernetes.namespace_name` | Namespace |
| `kubernetes.pod_name` | Pod name |
| `kubernetes.container_name` | Container name |
| `kubernetes.labels.app` | Application label |
| `kubernetes.labels.*` | Other labels |
| `kubernetes.host` | Node hostname |

---

## Troubleshooting

### No Data Showing
1. Check index pattern exists: `kubernetes-*`
2. Verify time range (top right)
3. Check Elasticsearch has data:
   ```bash
   kubectl exec -n logging elasticsearch-0 -- curl -s http://localhost:9200/_cat/indices
   ```

### Logs Not Updating
1. Check Fluent Bit is running:
   ```bash
   kubectl get pods -n logging
   ```
2. Check Fluent Bit logs:
   ```bash
   kubectl logs -n logging daemonset/fluent-bit
   ```

### Performance Issues
1. Reduce time range
2. Use more specific filters
3. Limit columns displayed
4. Check Elasticsearch resource usage

---

## Sample Queries for Each Dashboard

### Cluster Logs
```kuery
# All system pods
kubernetes.namespace_name: (kube-system OR ingress-nginx)

# Recent errors across cluster
log: *error* AND @timestamp >= now-5m

# High-volume pods
# (Use aggregation in visualization)
```

### Application Logs
```kuery
# Backend errors
kubernetes.labels.app: "backend" AND (log: *error* OR stream: "stderr")

# Frontend access logs
kubernetes.labels.app: "frontend" AND log: *GET*

# Slow requests (if logged)
kubernetes.labels.app: * AND log: *duration* AND log: *ms*
```

### Pod/Container Logs
```kuery
# Specific pod
kubernetes.pod_name: "backend-5678876bb9-smx8j"

# Container restarts (check stderr)
stream: "stderr" AND log: (*restart* OR *killed* OR *OOMKilled*)

# All errors in default namespace
kubernetes.namespace_name: "default" AND (log: *error* OR log: *fail*)
```

---

## Export/Import Dashboards

### Export
1. Go to **Stack Management** → **Saved Objects**
2. Select dashboards/visualizations
3. Click **Export**

### Import
1. Go to **Stack Management** → **Saved Objects**
2. Click **Import**
3. Select exported `.ndjson` file
