# EFK Stack with Log Retention

This directory contains the complete EFK (Elasticsearch, Fluent Bit, Kibana) stack deployment with automated log rotation and retention policies.

## Components

### Core Stack
- **Elasticsearch**: Log storage and indexing (StatefulSet with 10Gi PVC)
- **Fluent Bit**: Log collection agent (DaemonSet on all nodes)
- **Kibana**: Log visualization interface (NodePort 30601)

### Log Retention & Management
- **ILM Policy**: Index Lifecycle Management for automatic rollover and deletion
- **Curator CronJob**: Daily cleanup job for old indices

## Log Retention Policy

### Index Lifecycle Management (ILM)

**Hot Phase (0-7 days):**
- Active indices receiving new logs
- Rollover after 7 days or 50GB
- High priority for searches

**Warm Phase (7-30 days):**
- Read-only indices
- Forcemerge to 1 segment (compression)
- Lower search priority

**Delete Phase (30+ days):**
- Automatic deletion of old indices
- Frees up disk space

### Curator Jobs

Runs daily at 2 AM:
1. **Delete indices older than 30 days**
2. **Forcemerge indices older than 2 days** (optimize storage)

## Deployment

### Initial Setup

```bash
# Deploy namespace and core components
kubectl apply -f namespace.yaml
kubectl apply -f elasticsearch.yaml
kubectl apply -f fluent-bit-rbac.yaml
kubectl apply -f fluent-bit-configmap.yaml
kubectl apply -f fluent-bit-daemonset.yaml
kubectl apply -f kibana.yaml

# Wait for Elasticsearch to be ready
kubectl wait --for=condition=ready pod -l app=elasticsearch -n logging --timeout=300s

# Apply retention policies
kubectl apply -f elasticsearch-ilm-policy.yaml
kubectl apply -f elasticsearch-curator-cronjob.yaml

# Optional: Setup Kibana dashboards
kubectl apply -f kibana-dashboards-configmap.yaml
kubectl apply -f kibana-dashboard-import-job.yaml
```

### Verify Setup

```bash
# Check all pods
kubectl get pods -n logging

# Verify ILM policy
kubectl exec -n logging elasticsearch-0 -- \
  curl -s 'localhost:9200/_ilm/policy/kubernetes-logs-policy?pretty'

# Check indices
kubectl exec -n logging elasticsearch-0 -- \
  curl -s 'localhost:9200/_cat/indices?v'

# View Curator CronJob
kubectl get cronjob -n logging

# Check last Curator run
kubectl get jobs -n logging | grep curator
```

## Disk Space Management

### Watermark Settings

Elasticsearch stops allocating shards when:
- **Low watermark**: 85% disk usage
- **High watermark**: 90% disk usage (relocates shards)
- **Flood stage**: 95% disk usage (read-only indices)

### Monitor Disk Usage

```bash
# Check Elasticsearch disk usage
kubectl exec -n logging elasticsearch-0 -- df -h /usr/share/elasticsearch/data

# Check cluster allocation
kubectl exec -n logging elasticsearch-0 -- \
  curl -s 'localhost:9200/_cluster/allocation/explain?pretty'

# Check index sizes
kubectl exec -n logging elasticsearch-0 -- \
  curl -s 'localhost:9200/_cat/indices?v&s=store.size:desc'
```

## Manual Operations

### Delete Old Indices Manually

```bash
# List indices by date
kubectl exec -n logging elasticsearch-0 -- \
  curl -s 'localhost:9200/_cat/indices/kubernetes-*?v&s=index'

# Delete specific index
kubectl exec -n logging elasticsearch-0 -- \
  curl -X DELETE 'localhost:9200/kubernetes-2025.12.01'

# Delete indices older than specific date (bash loop)
for date in 2025.11.{01..30}; do
  kubectl exec -n logging elasticsearch-0 -- \
    curl -X DELETE "localhost:9200/kubernetes-$date"
done
```

### Trigger Curator Manually

```bash
# Create job from CronJob
kubectl create job --from=cronjob/elasticsearch-curator curator-manual-run -n logging

# Watch job execution
kubectl logs -n logging job/curator-manual-run -f

# Check job status
kubectl get job curator-manual-run -n logging
```

### Modify Retention Period

Edit the Curator ConfigMap:

```bash
kubectl edit configmap curator-config -n logging

# Change unit_count in actions.yml:
# unit_count: 30  # Change to 15 for 15-day retention

# Delete existing CronJob and recreate
kubectl delete cronjob elasticsearch-curator -n logging
kubectl apply -f elasticsearch-curator-cronjob.yaml
```

## Troubleshooting

### Curator Job Fails

```bash
# Check logs
kubectl logs -n logging -l app=elasticsearch-curator --tail=100

# Common issues:
# 1. Elasticsearch not reachable
kubectl exec -n logging elasticsearch-0 -- curl localhost:9200/_cluster/health

# 2. No indices to delete (expected if all recent)
# This is normal, curator will show "No indices matched"
```

### ILM Not Working

```bash
# Check ILM policy exists
kubectl exec -n logging elasticsearch-0 -- \
  curl -s 'localhost:9200/_ilm/policy?pretty'

# Check index template
kubectl exec -n logging elasticsearch-0 -- \
  curl -s 'localhost:9200/_index_template/kubernetes-logs-template?pretty'

# Check ILM status
kubectl exec -n logging elasticsearch-0 -- \
  curl -s 'localhost:9200/_ilm/status?pretty'

# Manually trigger ILM
kubectl exec -n logging elasticsearch-0 -- \
  curl -X POST 'localhost:9200/_ilm/start'
```

### Disk Space Critical

```bash
# Emergency: Delete oldest indices
kubectl exec -n logging elasticsearch-0 -- \
  curl -X DELETE 'localhost:9200/kubernetes-*' \
  -H 'Content-Type: application/json' \
  -d '{
    "query": {
      "range": {
        "@timestamp": {
          "lt": "now-15d"
        }
      }
    }
  }'

# Check freed space
kubectl exec -n logging elasticsearch-0 -- df -h
```

## Best Practices

1. **Monitor disk usage regularly** via Prometheus alerts
2. **Adjust retention based on requirements** (30 days is default)
3. **Test curator jobs** before production
4. **Keep 3-7 days of hot data** for fast queries
5. **Review ILM policies quarterly** as log volume changes
6. **Backup critical logs** before deletion

## Related Documentation

- [KIBANA_DASHBOARDS.md](../../KIBANA_DASHBOARDS.md) - Dashboard setup guide
- [KIBANA_DASHBOARDS_DEMO.md](../../KIBANA_DASHBOARDS_DEMO.md) - Live demo and metrics
- [answers.md](../../answers.md) - Section 62 for detailed retention explanation
