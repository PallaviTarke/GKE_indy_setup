# Domain Mapping vs LoadBalancer IPs

## Current Setup (LoadBalancer IPs)

```
http://34.180.33.241:8031  (Issuer)
http://34.47.210.81:8041   (Holder)
http://34.180.8.75:8051    (Verifier)
http://34.47.139.92        (pgAdmin)
http://34.93.169.135:9000  (Explorer)
```

**Issues**:
- ❌ Hard to remember IP addresses
- ❌ No HTTPS/TLS encryption
- ❌ No centralized routing
- ❌ Each service gets separate external IP (costs $$)
- ❌ No path-based routing
- ❌ Difficult to implement API gateway features

---

## With Domain Mapping (Recommended for Production)

```
https://issuer.trussinet.com/api/doc
https://holder.trussinet.com/api/doc
https://verifier.trussinet.com/api/doc
https://pgadmin.trussinet.com
https://explorer.trussinet.com
```

**Benefits**:
- ✅ Easy to remember URLs
- ✅ HTTPS/TLS encryption (secure)
- ✅ Single external IP (cheaper - only one LoadBalancer)
- ✅ Centralized routing via Ingress
- ✅ Can add rate limiting, authentication
- ✅ Professional appearance

---

## How Domain Mapping Works

### Architecture

```
Internet
   ↓
DNS (trussinet.com → 35.200.1.1)
   ↓
GCP LoadBalancer (35.200.1.1)
   ↓
Ingress Controller (nginx/traefik)
   ↓
Routes based on subdomain/path:
   - issuer.trussinet.com → issuer-agent:8031
   - holder.trussinet.com → holder-agent:8041
   - verifier.trussinet.com → verifier-agent:8051
   - pgadmin.trussinet.com → pgadmin:80
   - explorer.trussinet.com → ledger-explorer:9000
```

### Implementation Steps

#### Step 1: Install Ingress Controller

```bash
# Install nginx-ingress controller
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update

helm install nginx-ingress ingress-nginx/ingress-nginx \
  --namespace ingress-nginx \
  --create-namespace \
  --set controller.service.type=LoadBalancer
```

**This creates ONE LoadBalancer** instead of 5 separate ones.

#### Step 2: Get Ingress External IP

```bash
kubectl get svc -n ingress-nginx nginx-ingress-ingress-nginx-controller
```

Output:
```
NAME                                    TYPE           EXTERNAL-IP
nginx-ingress-ingress-nginx-controller  LoadBalancer   35.200.1.1
```

#### Step 3: Configure DNS

**If you own a domain** (e.g., trussinet.com):

Add DNS A records pointing to the Ingress IP:

```
issuer.trussinet.com     → 35.200.1.1
holder.trussinet.com     → 35.200.1.1
verifier.trussinet.com   → 35.200.1.1
pgadmin.trussinet.com    → 35.200.1.1
explorer.trussinet.com   → 35.200.1.1
```

**If you DON'T own a domain**, use:
- **nip.io** (free wildcard DNS):
  ```
  issuer.35.200.1.1.nip.io
  holder.35.200.1.1.nip.io
  ```

#### Step 4: Create Ingress Resources

**File**: `ingress.yaml`

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: trussinet-ingress
  namespace: trussinet
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /
    cert-manager.io/cluster-issuer: letsencrypt-prod  # For HTTPS
spec:
  ingressClassName: nginx
  tls:
  - hosts:
    - issuer.trussinet.com
    - holder.trussinet.com
    - verifier.trussinet.com
    - pgadmin.trussinet.com
    - explorer.trussinet.com
    secretName: trussinet-tls
  rules:
  # Issuer Agent
  - host: issuer.trussinet.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: issuer-agent
            port:
              number: 8031

  # Holder Agent
  - host: holder.trussinet.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: holder-agent
            port:
              number: 8041

  # Verifier Agent
  - host: verifier.trussinet.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: verifier-agent
            port:
              number: 8051

  # pgAdmin
  - host: pgadmin.trussinet.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: pgadmin
            port:
              number: 80

  # Ledger Explorer
  - host: explorer.trussinet.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: ledger-explorer
            port:
              number: 9000
```

#### Step 5: Install cert-manager (for HTTPS)

```bash
# Install cert-manager for automatic SSL certificates
kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.14.0/cert-manager.yaml

# Create Let's Encrypt issuer
cat <<EOF | kubectl apply -f -
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: your-email@example.com
    privateKeySecretRef:
      name: letsencrypt-prod
    solvers:
    - http01:
        ingress:
          class: nginx
EOF
```

#### Step 6: Update Agent Endpoints

After domain mapping, update agent configurations to use new endpoints:

**In deployments** (for DIDComm endpoints):
```yaml
env:
  - name: ISSUER_ENDPOINT
    value: "https://issuer.trussinet.com"
  - name: HOLDER_ENDPOINT
    value: "https://holder.trussinet.com"
  - name: VERIFIER_ENDPOINT
    value: "https://verifier.trussinet.com"
```

#### Step 7: Change Services to ClusterIP

Since Ingress handles external access, change services from LoadBalancer to ClusterIP:

```yaml
apiVersion: v1
kind: Service
metadata:
  name: issuer-agent
spec:
  type: ClusterIP  # Changed from LoadBalancer
  ports:
    - name: admin
      port: 8031
      targetPort: 8031
```

**This saves money** - no need for 5 separate LoadBalancers!

---

## Cost Comparison

### Current Setup (LoadBalancer)
- 5 LoadBalancers × $18/month = **$90/month**

### With Ingress (Domain Mapping)
- 1 LoadBalancer × $18/month = **$18/month**
- **Savings: $72/month** 💰

---

## Feature Comparison

| Feature | LoadBalancer IPs | Domain + Ingress |
|---------|-----------------|------------------|
| HTTPS/TLS | ❌ No | ✅ Auto (Let's Encrypt) |
| Custom Domains | ❌ No | ✅ Yes |
| Single Entry Point | ❌ No | ✅ Yes |
| Path-based Routing | ❌ No | ✅ Yes |
| Rate Limiting | ❌ No | ✅ Yes (Ingress annotations) |
| Authentication | ❌ No | ✅ Yes (oauth2-proxy) |
| Cost | 💰 $90/mo | 💰 $18/mo |
| Easy URLs | ❌ No | ✅ Yes |
| Production Ready | ⚠️ Dev only | ✅ Yes |

---

## Recommended Setup

### Development/Testing
✅ **Use LoadBalancer** (current setup)
- Quick and simple
- No DNS configuration needed
- Good for testing

### Production
✅ **Use Domain + Ingress**
- Professional appearance
- Secure (HTTPS)
- Cost-effective
- Scalable
- Add features like rate limiting, WAF, etc.

---

## Quick Migration Steps

If you want to switch to domain mapping:

```bash
# 1. Install ingress-nginx
helm install nginx-ingress ingress-nginx/ingress-nginx \
  --namespace ingress-nginx --create-namespace \
  --set controller.service.type=LoadBalancer

# 2. Get external IP
kubectl get svc -n ingress-nginx

# 3. Update DNS (or use nip.io)
# issuer.<IP>.nip.io

# 4. Create ingress resource
kubectl apply -f ingress.yaml

# 5. Change services to ClusterIP
kubectl patch svc issuer-agent -n trussinet -p '{"spec":{"type":"ClusterIP"}}'
kubectl patch svc holder-agent -n trussinet -p '{"spec":{"type":"ClusterIP"}}'
kubectl patch svc verifier-agent -n trussinet -p '{"spec":{"type":"ClusterIP"}}'
kubectl patch svc pgadmin -n trussinet -p '{"spec":{"type":"ClusterIP"}}'
kubectl patch svc ledger-explorer -n trussinet -p '{"spec":{"type":"ClusterIP"}}'

# 6. Access via domains
# https://issuer.<IP>.nip.io/api/doc
```

---

## Example with nip.io (No Domain Required)

Get your Ingress IP (e.g., 35.200.1.1), then access:

```
http://issuer.35.200.1.1.nip.io/api/doc
http://holder.35.200.1.1.nip.io/api/doc
http://verifier.35.200.1.1.nip.io/api/doc
http://pgadmin.35.200.1.1.nip.io
http://explorer.35.200.1.1.nip.io
```

**nip.io** automatically resolves `*.35.200.1.1.nip.io` → `35.200.1.1`

---

## Summary

**For your current testing**: Keep LoadBalancer setup ✅

**For production deployment**: Switch to Domain + Ingress for:
- ✅ HTTPS/TLS security
- ✅ Professional URLs
- ✅ Cost savings ($72/month)
- ✅ Better scalability
- ✅ Advanced features (rate limiting, WAF, etc.)
