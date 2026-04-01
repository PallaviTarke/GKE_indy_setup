# TruScholar.io - Final URLs

## ✅ Domain Mapping Complete!

All services are now accessible via **HTTPS** with valid SSL certificates from Let's Encrypt.

---

## 🌐 Production URLs

### ACA-Py Agent Swagger UIs

| Agent | Swagger UI |
|-------|-----------|
| **Issuer** | https://issuer.truscholar.io/api/doc |
| **Holder** | https://holder.truscholar.io/api/doc |
| **Verifier** | https://verifier.truscholar.io/api/doc |

### Infrastructure Services

| Service | URL |
|---------|-----|
| **Ledger Explorer** | https://explorer.truscholar.io |
| **pgAdmin** | https://pgadmin.truscholar.io |

### API Endpoints (for DIDComm)

| Service | Admin API | DIDComm Endpoint |
|---------|-----------|------------------|
| **Issuer** | https://issuer.truscholar.io | https://issuer.truscholar.io |
| **Holder** | https://holder.truscholar.io | https://holder.truscholar.io |
| **Verifier** | https://verifier.truscholar.io | https://verifier.truscholar.io |

---

## 🔑 Credentials

### pgAdmin Login
- **URL**: https://pgadmin.truscholar.io
- **Email**: `admin@example.com`
- **Password**: `PgAdmin2024Secure!`

### PostgreSQL Connection (from pgAdmin)
- **Host**: `postgres.trussinet.svc.cluster.local`
- **Port**: `5432`
- **Database**: `acapy_wallet`
- **Username**: `trueindypostgres`
- **Password**: `trueindy9095`

### Agent Wallet Keys
- **Issuer**: `issuer123key`
- **Holder**: `holder123key`
- **Verifier**: `verifier123key`

---

## 📊 What Changed

### Before (LoadBalancer)
```
❌ http://34.180.33.241:8031 (Issuer)
❌ http://34.47.210.81:8041 (Holder)
❌ http://34.180.8.75:8051 (Verifier)
❌ http://34.47.139.92 (pgAdmin)
❌ http://34.93.169.135:9000 (Explorer)

Cost: 5 LoadBalancers × $18/month = $90/month
```

### After (Ingress + Domain)
```
✅ https://issuer.truscholar.io
✅ https://holder.truscholar.io
✅ https://verifier.truscholar.io
✅ https://pgadmin.truscholar.io
✅ https://explorer.truscholar.io

Cost: 1 LoadBalancer × $18/month = $18/month
💰 Savings: $72/month ($864/year)
```

---

## 🎯 Features Enabled

✅ **HTTPS/TLS Security** - All traffic encrypted with Let's Encrypt SSL
✅ **Professional URLs** - No IP addresses, easy to share
✅ **Auto-renewal** - Certificates automatically renew before expiry
✅ **Cost Savings** - $72/month saved vs LoadBalancer approach
✅ **Single Entry Point** - One Ingress IP instead of 5
✅ **Production Ready** - Suitable for production deployments

---

## 🧪 Quick Test

### Test HTTPS Access
```bash
curl https://issuer.truscholar.io/status
curl https://holder.truscholar.io/status
curl https://verifier.truscholar.io/status
```

Expected response:
```json
{"version": "1.3.3", ...}
```

### Open in Browser

Just click any of these links:
- https://issuer.truscholar.io/api/doc
- https://holder.truscholar.io/api/doc
- https://verifier.truscholar.io/api/doc
- https://explorer.truscholar.io
- https://pgadmin.truscholar.io

You should see:
- ✅ Green padlock (secure connection)
- ✅ Valid SSL certificate
- ✅ No browser warnings

---

## 📝 DNS Configuration (Route53)

### Current Records

| Record Name | Type | Value | TTL |
|-------------|------|-------|-----|
| `issuer.truscholar.io` | A | `34.93.123.73` | 300 |
| `holder.truscholar.io` | A | `34.93.123.73` | 300 |
| `verifier.truscholar.io` | A | `34.93.123.73` | 300 |
| `pgadmin.truscholar.io` | A | `34.93.123.73` | 300 |
| `explorer.truscholar.io` | A | `34.93.123.73` | 300 |

**Ingress IP**: `34.93.123.73`

---

## 🔧 Infrastructure Details

### Kubernetes Components

| Component | Status |
|-----------|--------|
| **Namespace** | `trussinet` |
| **Ingress Controller** | `nginx-ingress` (v1.10.0) |
| **Certificate Manager** | `cert-manager` (v1.14.0) |
| **Certificate Issuer** | `letsencrypt-prod` |
| **SSL Certificate** | `truscholar-tls` (Ready) |

### Services (ClusterIP)

All services changed from `LoadBalancer` to `ClusterIP`:
- `issuer-agent:8031`
- `holder-agent:8041`
- `verifier-agent:8051`
- `pgadmin:80`
- `ledger-explorer:9000`

External access now handled by Ingress controller.

---

## 🚀 What's Working

✅ **4-Node Indy Blockchain** - Running and synchronized
✅ **3 ACA-Py Agents** - v1.3.3 with BBS+ support
✅ **PostgreSQL Database** - Wallet storage with pgAdmin UI
✅ **Ledger Explorer** - VON Network browser
✅ **Trustee Registered** - Full network control enabled
✅ **Domain Mapping** - HTTPS with Let's Encrypt
✅ **Cost Optimized** - $72/month savings

---

## 📚 Related Documentation

- [DOMAIN_SETUP_TRUSCHOLAR.md](DOMAIN_SETUP_TRUSCHOLAR.md) - Complete setup guide
- [ACCESS_GUIDE.md](ACCESS_GUIDE.md) - Access guide for testing
- [TESTING_URLS.md](TESTING_URLS.md) - Testing URLs (old IPs)
- [.env](.env) - Environment variables (updated with new URLs)

---

## 🎉 Summary

Your TruSSINet deployment is now fully configured with:

1. **Professional domain**: truscholar.io subdomains
2. **HTTPS security**: Let's Encrypt SSL certificates
3. **Cost efficiency**: $72/month savings
4. **Production ready**: Suitable for real-world use

All services are accessible and secure! 🚀
