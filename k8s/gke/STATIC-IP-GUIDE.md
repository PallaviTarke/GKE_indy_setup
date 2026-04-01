#!/bin/bash
# TruSSINet - Static IP Configuration Guide for GKE

## 🎯 Why You Need Static IPs for Indy Nodes

### The Problem
Hyperledger Indy genesis files contain **hardcoded IP addresses** of validator nodes:
```json
{
  "client_ip": "192.168.49.2",
  "client_port": 9801,
  "node_ip": "192.168.49.2",
  "node_port": 9701
}
```

If these IPs change, **clients cannot connect** to the ledger!

### Solutions Comparison

| Solution | Pros | Cons | Best For |
|----------|------|------|----------|
| **Static External IPs** | ✅ Stable forever<br>✅ External access<br>✅ Production-ready | ❌ Costs $7.20/month/IP<br>❌ Manual setup | **Production** |
| **Kubernetes DNS** | ✅ Free<br>✅ Automatic<br>✅ Stable | ❌ Internal only<br>❌ Requires DNS setup | **Private networks** |
| **ClusterIP** | ✅ Free<br>✅ Automatic | ❌ Can change<br>❌ Internal only | **Testing only** |

---

## 💰 Cost Breakdown

### Static IP Costs (GCP)
- **In-use static IP**: $0.01/hour = $7.20/month
- **Unused static IP**: $0.01/hour = $7.20/month (same cost!)
- **4 Indy nodes**: 4 × $7.20 = **$28.80/month**

### When to Use Static IPs

✅ **Use Static IPs if:**
- Clients connect from **outside Kubernetes**
- You need **public Indy ledger** access
- Running **production** deployment
- Need **stable addresses forever**

❌ **Skip Static IPs if:**
- All clients are **inside Kubernetes**
- Testing/development only
- Can use **DNS names** instead
- Want to **minimize costs**

---

## 🚀 Quick Start: Deploy with Static IPs

### Step 1: Reserve Static IPs (~2 minutes)

```bash
cd k8s
export PROJECT_ID="your-gcp-project"
export REGION="us-central1"

# Reserve 4 static IPs (one for each Indy node)
bash gke/reserve-static-ips.sh
```

**Output:**
```
Reserved Static IPs:
  Indy Node 1: 34.123.45.67
  Indy Node 2: 34.123.45.68
  Indy Node 3: 34.123.45.69
  Indy Node 4: 34.123.45.70

IP addresses saved to .reserved-ips.env
```

### Step 2: Update Service Manifests (~1 minute)

```bash
# Create service manifests with static IP annotations
bash gke/update-node-services-static-ip.sh
```

This creates new service files in `gke-manifests-static-ip/04-indy-nodes/` with:
```yaml
spec:
  type: LoadBalancer
  loadBalancerIP: 34.123.45.67  # Your reserved static IP
```

### Step 3: Regenerate Genesis Files (~1 minute)

```bash
# Generate new genesis files with static IPs
bash gke/regenerate-genesis-static-ip.sh
```

This creates `.genesis-gke-static/pool_transactions_genesis` with your static IPs.

### Step 4: Deploy to GKE (~5 minutes)

```bash
# Deploy namespace and storage
kubectl apply -f gke-manifests/00-namespace.yaml
kubectl apply -f gke-manifests/03-storage/

# Deploy PostgreSQL
kubectl apply -f gke-manifests/05-postgres/

# Deploy Indy nodes with static IPs
kubectl apply -f gke-manifests-static-ip/04-indy-nodes/

# Wait for nodes to get LoadBalancer IPs
kubectl get svc -n trussinet -w
```

### Step 5: Verify Static IPs Assigned (~1 minute)

```bash
# Check that services got the correct static IPs
kubectl get svc -n trussinet | grep indy-node

# Should show:
# indy-node1   LoadBalancer   10.x.x.x   34.123.45.67   9701:xxxxx/TCP,9801:xxxxx/TCP
# indy-node2   LoadBalancer   10.x.x.x   34.123.45.68   9702:xxxxx/TCP,9802:xxxxx/TCP
# indy-node3   LoadBalancer   10.x.x.x   34.123.45.69   9703:xxxxx/TCP,9803:xxxxx/TCP
# indy-node4   LoadBalancer   10.x.x.x   34.123.45.70   9704:xxxxx/TCP,9804:xxxxx/TCP
```

### Step 6: Deploy Agents and Services

```bash
# Create secrets
kubectl create secret generic trussinet-secrets \
  --from-literal=POSTGRES_USER=trueindypostgres \
  --from-literal=POSTGRES_PASSWORD=$(openssl rand -base64 24) \
  --from-literal=POSTGRES_DB=acapy_wallet \
  --from-literal=ISSUER_WALLET_KEY=$(openssl rand -base64 24) \
  --from-literal=ISSUER_ADMIN_API_KEY=$(openssl rand -base64 32) \
  --from-literal=ISSUER_JWT_SECRET=$(openssl rand -base64 32) \
  --from-literal=HOLDER_WALLET_KEY=$(openssl rand -base64 24) \
  --from-literal=HOLDER_ADMIN_API_KEY=$(openssl rand -base64 32) \
  --from-literal=HOLDER_JWT_SECRET=$(openssl rand -base64 32) \
  --from-literal=VERIFIER_WALLET_KEY=$(openssl rand -base64 24) \
  --from-literal=VERIFIER_ADMIN_API_KEY=$(openssl rand -base64 32) \
  --from-literal=PGADMIN_DEFAULT_EMAIL=admin@example.com \
  --from-literal=PGADMIN_DEFAULT_PASSWORD=$(openssl rand -base64 24) \
  --from-literal=INDY_LOG_LEVEL=INFO \
  -n trussinet

# Deploy remaining services
kubectl apply -f gke-manifests/02-configmaps/
kubectl apply -f gke-manifests/06-tails-server/
kubectl apply -f gke-manifests/07-agents/
kubectl apply -f gke-manifests/08-ledger-explorer/
kubectl apply -f gke-manifests/09-pgadmin/
kubectl apply -f gke-manifests/10-indy-cli/
```

---

## ✅ Testing Static IP Setup

### Test Node Connectivity

```bash
# Load your reserved IPs
source .reserved-ips.env

# Test each node's client port
for i in 1 2 3 4; do
  NODE_IP_VAR="NODE${i}_IP"
  NODE_IP=${!NODE_IP_VAR}
  PORT=$((9800 + i))

  echo "Testing node${i} at $NODE_IP:$PORT"
  nc -zv $NODE_IP $PORT 2>&1 | grep -q "succeeded" && echo "✓ Connected" || echo "✗ Failed"
done
```

### Test from Indy CLI

```bash
# Access Indy CLI
kubectl exec -it -n trussinet deploy/indy-cli -- bash

# Inside container
cat /var/lib/indy/genesis/indy4/pool_transactions_genesis

# Should show your static IPs:
# "client_ip":"34.123.45.67","client_port":9801
```

### Test Agent Connection

```bash
# Get agent LoadBalancer IP
ISSUER_IP=$(kubectl get svc issuer-agent -n trussinet -o jsonpath='{.status.loadBalancer.ingress[0].ip}')

# Test API
curl http://$ISSUER_IP:8031/status
```

---

## 📊 Monitoring and Troubleshooting

### Check LoadBalancer Status

```bash
# View all services
kubectl get svc -n trussinet

# Detailed service info
kubectl describe svc indy-node1 -n trussinet
```

### Common Issues

#### Issue 1: LoadBalancer IP Stuck in "Pending"

**Symptoms:**
```
indy-node1   LoadBalancer   10.x.x.x   <pending>   9701:xxxxx/TCP
```

**Solutions:**
```bash
# Check GCP quotas
gcloud compute project-info describe --project=$PROJECT_ID

# Verify static IP exists and is available
gcloud compute addresses list --regions=$REGION

# Check service events
kubectl describe svc indy-node1 -n trussinet | grep -A 10 Events
```

#### Issue 2: Wrong IP Assigned

**Symptoms:**
LoadBalancer gets an IP, but it's not your reserved static IP.

**Solutions:**
```bash
# Verify loadBalancerIP field in service
kubectl get svc indy-node1 -n trussinet -o yaml | grep loadBalancerIP

# Delete and recreate service
kubectl delete svc indy-node1 -n trussinet
kubectl apply -f gke-manifests-static-ip/04-indy-nodes/node1-service-static.yaml
```

#### Issue 3: Genesis File Mismatch

**Symptoms:**
Agents can't connect to ledger, timeout errors.

**Solutions:**
```bash
# Verify genesis files match static IPs
kubectl exec -n trussinet deploy/indy-cli -- cat /var/lib/indy/genesis/indy4/pool_transactions_genesis

# If mismatch, regenerate and update ConfigMap
bash gke/regenerate-genesis-static-ip.sh

# Restart agents to pick up new genesis
kubectl rollout restart deployment -n trussinet
```

---

## 🔄 Updating Static IPs

If you need to change static IPs later:

```bash
# 1. Reserve new static IPs
bash gke/reserve-static-ips.sh

# 2. Update service manifests
bash gke/update-node-services-static-ip.sh

# 3. Regenerate genesis files
bash gke/regenerate-genesis-static-ip.sh

# 4. Apply changes (will cause brief downtime)
kubectl apply -f gke-manifests-static-ip/04-indy-nodes/

# 5. Restart all agents to use new genesis
kubectl rollout restart deployment -n trussinet
```

---

## 💸 Cost Optimization

### Option 1: Delete When Not in Use

```bash
# Stop using static IPs (CAUTION: Will break existing genesis files!)
bash gke/delete-static-ips.sh

# Saves $28.80/month
```

### Option 2: Use DNS Instead (Advanced)

For internal-only deployments, use Kubernetes DNS:

```yaml
# Instead of static IPs, use DNS names in genesis:
"client_ip": "indy-node1.trussinet.svc.cluster.local"
```

**Pros:**
- Free
- Automatic DNS resolution

**Cons:**
- Only works inside Kubernetes
- Requires all clients to be in same cluster
- More complex setup

---

## 🗑️ Cleanup

### Delete Static IPs (Stop Billing)

```bash
# This will delete all reserved static IPs
bash gke/delete-static-ips.sh

# Confirmation required:
# Are you sure you want to continue? (yes/no): yes
```

### Complete Teardown

```bash
# Delete namespace (all resources)
kubectl delete namespace trussinet

# Delete static IPs
bash gke/delete-static-ips.sh

# Delete GKE cluster
gcloud container clusters delete trussinet-test --zone=$ZONE
```

---

## 📋 Checklist: Production Static IP Setup

Before going to production, ensure:

- [ ] Static IPs reserved in correct region
- [ ] Services correctly configured with `loadBalancerIP`
- [ ] Genesis files generated with static IPs
- [ ] ConfigMap updated with new genesis files
- [ ] All nodes successfully assigned static IPs
- [ ] Connectivity tested from external clients
- [ ] Agents can connect to ledger
- [ ] DIDs can be written/read from ledger
- [ ] Firewall rules configured (if needed)
- [ ] DNS records pointing to static IPs (if using domains)
- [ ] Monitoring configured for IP changes
- [ ] Backup of genesis files stored securely
- [ ] Documentation updated with static IPs

---

## 📚 Additional Resources

- [GCP Static IP Documentation](https://cloud.google.com/compute/docs/ip-addresses/reserve-static-external-ip-address)
- [GKE LoadBalancer Guide](https://cloud.google.com/kubernetes-engine/docs/concepts/service-load-balancer)
- [Hyperledger Indy Genesis Files](https://hyperledger-indy.readthedocs.io/projects/node/en/latest/setup.html)
- [Indy Network Architecture](https://github.com/hyperledger/indy-node/blob/main/docs/architecture.md)

---

**Total Setup Time**: ~15 minutes
**Monthly Cost**: $28.80 (for 4 static IPs)
**Maintenance**: Minimal (IPs don't change)
