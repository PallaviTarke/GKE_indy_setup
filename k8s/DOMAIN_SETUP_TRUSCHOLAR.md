# TruScholar.io Domain Setup - Complete Guide

## Current Status

✅ **Nginx Ingress Controller**: Installed
✅ **cert-manager**: Installed for automatic HTTPS
✅ **Let's Encrypt Issuer**: Configured (production)
✅ **Ingress Resources**: Created
✅ **Services**: Converted to ClusterIP (saving $72/month!)
⏳ **DNS Configuration**: REQUIRED - Add records in Route53
⏳ **SSL Certificates**: Waiting for DNS verification

---

## Ingress External IP

```
34.93.123.73
```

This is the ONLY external IP you need now (instead of 5 separate IPs).

---

## Step 1: Configure DNS in AWS Route53

### Go to AWS Console

1. Open **Route53** → **Hosted Zones**
2. Click on **truscholar.io**
3. Click **"Create record"**

### Add These A Records

| Record Name | Type | Value | TTL |
|-------------|------|-------|-----|
| `issuer` | A | `34.93.123.73` | 300 |
| `holder` | A | `34.93.123.73` | 300 |
| `verifier` | A | `34.93.123.73` | 300 |
| `pgadmin` | A | `34.93.123.73` | 300 |
| `explorer` | A | `34.93.123.73` | 300 |

### Quick Add (All at Once)

You can also use "Quick create" and add all records together:

```
issuer.truscholar.io        A    34.93.123.73    300
holder.truscholar.io        A    34.93.123.73    300
verifier.truscholar.io      A    34.93.123.73    300
pgadmin.truscholar.io       A    34.93.123.73    300
explorer.truscholar.io      A    34.93.123.73    300
```

---

## Step 2: Wait for DNS Propagation

After adding records:
- **Minimum wait**: 5 minutes (TTL = 300 seconds)
- **Typical**: 5-15 minutes
- **Maximum**: 1 hour

### Test DNS Propagation

```bash
# Test if DNS is working
nslookup issuer.truscholar.io
nslookup holder.truscholar.io
nslookup verifier.truscholar.io
nslookup pgadmin.truscholar.io
nslookup explorer.truscholar.io

# Should all return: 34.93.123.73
```

Or use online tools:
- https://dnschecker.org/#A/issuer.truscholar.io
- https://www.whatsmydns.net/

---

## Step 3: Automatic HTTPS Certificate

Once DNS is configured, **cert-manager will automatically**:

1. ✅ Detect the Ingress
2. ✅ Request SSL certificates from Let's Encrypt
3. ✅ Verify domain ownership via HTTP-01 challenge
4. ✅ Install certificates
5. ✅ Auto-renew before expiry

**No manual action needed!** Just wait 5-10 minutes after DNS is live.

### Check Certificate Status

```bash
# Check certificate
kubectl get certificate -n trussinet

# Should show:
# NAME             READY   SECRET           AGE
# truscholar-tls   True    truscholar-tls   10m
```

### View Certificate Details

```bash
kubectl describe certificate truscholar-tls -n trussinet
```

---

## Your New URLs (After DNS is configured)

### Swagger UIs (API Testing)

| Service | URL |
|---------|-----|
| **Issuer Agent** | https://issuer.truscholar.io/api/doc |
| **Holder Agent** | https://holder.truscholar.io/api/doc |
| **Verifier Agent** | https://verifier.truscholar.io/api/doc |

### Infrastructure

| Service | URL |
|---------|-----|
| **Ledger Explorer** | https://explorer.truscholar.io |
| **pgAdmin** | https://pgadmin.truscholar.io |

### API Endpoints

| Service | Admin API | DIDComm |
|---------|-----------|---------|
| **Issuer** | https://issuer.truscholar.io | https://issuer.truscholar.io:8030 |
| **Holder** | https://holder.truscholar.io | https://holder.truscholar.io:8040 |
| **Verifier** | https://verifier.truscholar.io | https://verifier.truscholar.io:8050 |

---

## Cost Savings

### Before (LoadBalancer)
```
5 LoadBalancers × $18/month = $90/month
```

### After (Ingress)
```
1 LoadBalancer × $18/month = $18/month
```

**💰 Savings: $72/month ($864/year)**

---

## Update Agent Endpoints

After DNS and HTTPS are working, update agent configurations to use new endpoints.

### Update Agent Deployments

Edit these files to use HTTPS endpoints:

**`gke-manifests/04-agents/issuer-agent/issuer-deployment.yaml`**
```yaml
env:
  - name: ISSUER_ENDPOINT
    value: "https://issuer.truscholar.io"
```

**`gke-manifests/04-agents/holder-agent/holder-deployment.yaml`**
```yaml
env:
  - name: HOLDER_ENDPOINT
    value: "https://holder.truscholar.io"
```

**`gke-manifests/04-agents/verifier-agent/verifier-deployment.yaml`**
```yaml
env:
  - name: VERIFIER_ENDPOINT
    value: "https://verifier.truscholar.io"
```

Then redeploy:
```bash
kubectl rollout restart deployment -n trussinet issuer-agent
kubectl rollout restart deployment -n trussinet holder-agent
kubectl rollout restart deployment -n trussinet verifier-agent
```

---

## Verification Steps

### 1. Test HTTP Redirect to HTTPS

After DNS propagation:
```bash
curl -I http://issuer.truscholar.io
# Should return: HTTP/1.1 308 Permanent Redirect
# Location: https://issuer.truscholar.io
```

### 2. Test HTTPS Access

```bash
curl https://issuer.truscholar.io/status
# Should return: {"version": "1.3.3", ...}
```

### 3. Test in Browser

Open in browser:
- https://issuer.truscholar.io/api/doc
- https://explorer.truscholar.io
- https://pgadmin.truscholar.io

You should see:
- ✅ Green padlock (secure HTTPS)
- ✅ Valid SSL certificate
- ✅ No browser warnings

---

## Troubleshooting

### DNS Not Resolving

**Check:**
```bash
nslookup issuer.truscholar.io
```

**If still showing old IP or not resolving:**
- Wait 5-15 minutes for DNS propagation
- Check Route53 records are correct
- Clear local DNS cache: `ipconfig /flushdns` (Windows)

### Certificate Not Ready

**Check status:**
```bash
kubectl describe certificate truscholar-tls -n trussinet
```

**Common issues:**
- ❌ DNS not configured yet → Add Route53 records
- ❌ DNS not propagated → Wait 5-15 minutes
- ❌ Firewall blocking port 80 → Check GCP firewall rules

**View cert-manager logs:**
```bash
kubectl logs -n cert-manager -l app=cert-manager --tail=50
```

### HTTP-01 Challenge Failing

cert-manager needs to verify domain ownership via HTTP (port 80).

**Check challenge:**
```bash
kubectl get challenges -n trussinet
```

**If stuck:**
```bash
# Delete and recreate certificate
kubectl delete certificate truscholar-tls -n trussinet
kubectl delete secret truscholar-tls -n trussinet

# Ingress will automatically recreate it
kubectl delete ingress trussinet-ingress -n trussinet
kubectl apply -f gke-manifests/09-ingress/ingress.yaml
```

### 503 Service Unavailable

**Possible causes:**
- Ingress not ready: `kubectl get ingress -n trussinet`
- Pods not running: `kubectl get pods -n trussinet`
- Services misconfigured: `kubectl get svc -n trussinet`

---

## Rollback (If Needed)

If you need to rollback to LoadBalancer IPs:

```bash
# Change services back to LoadBalancer
kubectl patch svc issuer-agent -n trussinet -p '{"spec":{"type":"LoadBalancer"}}'
kubectl patch svc holder-agent -n trussinet -p '{"spec":{"type":"LoadBalancer"}}'
kubectl patch svc verifier-agent -n trussinet -p '{"spec":{"type":"LoadBalancer"}}'
kubectl patch svc pgadmin -n trussinet -p '{"spec":{"type":"LoadBalancer"}}'
kubectl patch svc ledger-explorer -n trussinet -p '{"spec":{"type":"LoadBalancer"}}'

# Delete ingress
kubectl delete ingress trussinet-ingress -n trussinet
```

---

## Next Steps

1. ✅ Add DNS records in Route53 (Step 1 above)
2. ⏳ Wait 5-15 minutes for DNS propagation
3. ✅ Verify HTTPS is working (green padlock in browser)
4. ✅ Update agent endpoint configurations
5. ✅ Test credential workflows with new URLs

---

## Summary

**What Changed:**
- ❌ Old: 5 separate IPs (http://34.180.33.241:8031, etc.)
- ✅ New: 1 domain with subdomains (https://issuer.truscholar.io)

**Benefits:**
- ✅ Professional URLs (truscholar.io)
- ✅ HTTPS/TLS security (Let's Encrypt)
- ✅ Cost savings ($72/month)
- ✅ Easier to remember and share
- ✅ Automatic certificate renewal
- ✅ Better for production use

**Required Action:**
- 🔴 **ADD DNS RECORDS IN ROUTE53** (see Step 1)

Everything else is automatic!
