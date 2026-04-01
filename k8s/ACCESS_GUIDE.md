# TruSSINet - Access Guide for Testing

## 🌐 Service URLs

### ACA-Py Agent Swagger UIs

| Agent | Swagger UI | Admin API | Inbound (DIDComm) |
|-------|-----------|-----------|-------------------|
| **Issuer** | http://34.180.33.241:8031/api/doc | http://34.180.33.241:8031 | http://34.180.33.241:8030 |
| **Holder** | http://34.47.210.81:8041/api/doc | http://34.47.210.81:8041 | http://34.47.210.81:8040 |
| **Verifier** | http://34.180.8.75:8051/api/doc | http://34.180.8.75:8051 | http://34.180.8.75:8050 |

### Infrastructure Services

| Service | URL | Purpose |
|---------|-----|---------|
| **pgAdmin** | http://34.47.139.92 | PostgreSQL database management UI |
| **Ledger Explorer** | http://34.93.169.135:9000 | Hyperledger Indy ledger browser |

---

## 🔑 Credentials

### pgAdmin (Database UI)

**URL**: http://34.47.139.92

**Login Credentials**:
- **Email**: `admin@example.com`
- **Password**: `PgAdmin2024Secure!`

**After Login - Add PostgreSQL Server**:
1. Click "Add New Server"
2. **General Tab**:
   - Name: `TruSSINet PostgreSQL`
3. **Connection Tab**:
   - Host: `postgres.trussinet.svc.cluster.local`
   - Port: `5432`
   - Database: `acapy_wallet`
   - Username: `trueindypostgres`
   - Password: `trueindy9095`
4. Click "Save"

### PostgreSQL Direct Connection

**From within cluster** (e.g., from indy-cli pod):
```bash
psql -h postgres -U trueindypostgres -d acapy_wallet
# Password: trueindy9095
```

**Connection String**:
```
postgresql://trueindypostgres:trueindy9095@postgres:5432/acapy_wallet
```

---

## 📊 Agent Admin API Keys

⚠️ **Currently using `--admin-insecure-mode`** - No API keys required for testing

If you want to enable API key authentication:

| Agent | API Key |
|-------|---------|
| Issuer | `a3b7c9d2e4f6081234abcdef56789012` |
| Holder | `MyVeryStrongJWTSecretKey1234567890` |
| Verifier | `c3b7c9d2e4f6081234abcdef56789012` |

To use API keys, remove `--admin-insecure-mode` from deployments and add:
```bash
curl -H "X-API-KEY: a3b7c9d2e4f6081234abcdef56789012" http://34.180.33.241:8031/status
```

---

## 🧪 Quick Testing Guide

### 1. Test Agent Connectivity

**Check all agents are running**:
```bash
# Issuer
curl http://34.180.33.241:8031/status

# Holder
curl http://34.47.210.81:8041/status

# Verifier
curl http://34.180.8.75:8051/status
```

Expected response: `{"version": "1.3.3", ...}`

### 2. Open Swagger UI

Just open in browser:
- Issuer: http://34.180.33.241:8031/api/doc
- Holder: http://34.47.210.81:8041/api/doc
- Verifier: http://34.180.8.75:8051/api/doc

### 3. Create a DID (Using Swagger)

1. Open **Issuer Swagger**: http://34.180.33.241:8031/api/doc
2. Scroll to **`wallet`** section
3. Find **`POST /wallet/did/create`**
4. Click **"Try it out"**
5. Paste:
   ```json
   {
     "method": "sov",
     "options": {
       "key_type": "ed25519"
     }
   }
   ```
6. Click **"Execute"**
7. Copy the `did` and `verkey` from response

### 4. Register DID on Ledger

1. In same Swagger UI, find **`POST /ledger/register-nym`**
2. Click **"Try it out"**
3. Paste (replace with your DID and verkey):
   ```json
   {
     "did": "YOUR_DID_HERE",
     "verkey": "YOUR_VERKEY_HERE",
     "alias": "Test Issuer",
     "role": "ENDORSER"
   }
   ```
4. Click **"Execute"**

### 5. Access Database via pgAdmin

1. **Open**: http://34.47.139.92
2. **Login**: admin@example.com / PgAdmin2024Secure!
3. **Add Server** (see credentials above)
4. **Browse**:
   - Server → TruSSINet PostgreSQL → Databases → acapy_wallet → Schemas → public → Tables

**Tables you'll see**:
- `items` - Wallet items (DIDs, keys, credentials)
- `tags_encrypted` - Encrypted tags
- `tags_plaintext` - Plaintext tags

### 6. View Ledger (Coming Soon - Explorer Deploying)

Once deployed, the Ledger Explorer will allow you to:
- Browse all transactions on the Indy ledger
- See DIDs, schemas, credential definitions
- Register new DIDs via web UI

---

## 🔧 Internal Service Discovery

**From pods within the cluster**, use internal DNS:

```bash
# Agent services
http://issuer-agent:8031
http://holder-agent:8041
http://verifier-agent:8051

# Infrastructure
http://postgres:5432
http://pgadmin:80
http://ledger-explorer:9000  # Once deployed
```

**Full FQDN**:
```
issuer-agent.trussinet.svc.cluster.local:8031
holder-agent.trussinet.svc.cluster.local:8041
verifier-agent.trussinet.svc.cluster.local:8051
postgres.trussinet.svc.cluster.local:5432
```

---

## 📝 Environment Variables

All secrets are stored in Kubernetes Secret: `trussinet-secrets`

**View all secret keys**:
```bash
kubectl describe secret -n trussinet trussinet-secrets
```

**Get specific value**:
```bash
kubectl get secret -n trussinet trussinet-secrets -o jsonpath='{.data.POSTGRES_PASSWORD}' | base64 -d
```

**Edit secrets**:
```bash
kubectl edit secret -n trussinet trussinet-secrets
```

---

## 🚀 Common Operations

### Restart an Agent

```bash
kubectl rollout restart deployment -n trussinet issuer-agent
kubectl rollout restart deployment -n trussinet holder-agent
kubectl rollout restart deployment -n trussinet verifier-agent
```

### View Logs

```bash
# Issuer logs
kubectl logs -n trussinet -l app=issuer-agent --tail=50

# Holder logs
kubectl logs -n trussinet -l app=holder-agent --tail=50

# Verifier logs
kubectl logs -n trussinet -l app=verifier-agent --tail=50

# PostgreSQL logs
kubectl logs -n trussinet postgres-0 --tail=50

# Follow logs
kubectl logs -n trussinet -l app=issuer-agent -f
```

### Check Pod Status

```bash
kubectl get pods -n trussinet
```

### Access Indy CLI

```bash
# Get indy-cli pod name
kubectl get pods -n trussinet | grep indy-cli

# Shell into it
kubectl exec -it -n trussinet indy-cli-<pod-id> -- bash

# Test curl to agents
curl http://issuer-agent:8031/status
```

---

## 🔐 Security Notes

### Current Setup (Development):
- ✅ Agents using `--admin-insecure-mode` (no auth required)
- ✅ External IPs publicly accessible
- ✅ Secrets in plain text in 01-secrets.yaml

### For Production:
1. **Enable API Key authentication**:
   - Remove `--admin-insecure-mode` from deployments
   - Use `X-API-KEY` header in all requests

2. **Use HTTPS/TLS**:
   - Deploy Ingress with cert-manager
   - Use Let's Encrypt for SSL certificates

3. **Restrict access**:
   - Configure GCP firewall rules
   - Use VPN or bastion host
   - Whitelist specific IP addresses

4. **Secure secrets**:
   - Use Google Secret Manager
   - Enable Workload Identity
   - Rotate credentials regularly

5. **Network policies**:
   - Implement Kubernetes Network Policies
   - Restrict pod-to-pod communication

---

## 📞 Troubleshooting

### Agent not responding?
```bash
# Check pod status
kubectl get pods -n trussinet

# Check logs
kubectl logs -n trussinet <pod-name> --tail=100

# Describe pod for events
kubectl describe pod -n trussinet <pod-name>
```

### Can't access external IP?
```bash
# Check service has external IP
kubectl get svc -n trussinet

# Check GCP firewall rules
gcloud compute firewall-rules list

# Test from indy-cli pod first
kubectl exec -it -n trussinet <indy-cli-pod> -- curl http://issuer-agent:8031/status
```

### pgAdmin won't connect to PostgreSQL?
- Use internal hostname: `postgres.trussinet.svc.cluster.local`
- NOT: `localhost` or external IP
- Port: `5432`
- Database: `acapy_wallet`

---

## 📚 Related Files

- **Environment Variables**: `.env`
- **Secrets**: `01-secrets.yaml`
- **Swagger Access**: `SWAGGER_ACCESS.md`
- **Verification Guide**: `VERIFICATION_GUIDE.md`
- **Comparison with GitHub Repo**: `COMPARISON_GITHUB_vs_CURRENT.md`
