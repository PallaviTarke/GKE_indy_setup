# Vault's Role in Bevel vs Current Setup

## What HashiCorp Vault Does in Hyperledger Bevel

Hyperledger Bevel uses **HashiCorp Vault** as a centralized secret management system for the entire Hyperledger Indy network.

---

## Vault's Responsibilities in Bevel

### 1. 🔐 Cryptographic Key Storage

**What Vault stores**:
- **Node Verification Keys**: Each Indy validator node's verification key
- **Node BLS Keys**: BLS keys for consensus (multi-signature)
- **Steward Private Keys**: Keys for steward DIDs that control nodes
- **Trustee Private Keys**: Keys for trustee DIDs (full network control)

**Why it's important**:
- These keys control the entire blockchain
- If compromised, attacker can take over the network
- Vault encrypts them with AES-256-GCM
- Access is logged and auditable

### 2. 🔒 Kubernetes Secret Management

**What Vault stores**:
- All Kubernetes Secret values
- Database passwords
- API keys
- TLS certificates
- Wallet encryption keys

**How it works**:
```
Bevel → Vault → K8s Secret (via external-secrets operator)
```

Instead of storing secrets directly in K8s, Bevel:
1. Stores secrets in Vault
2. Uses External Secrets Operator to inject them into K8s
3. Secrets are encrypted at rest and in transit

### 3. 📜 TLS Certificate Management

**What Vault stores**:
- TLS certificates for HTTPS endpoints
- Ambassador/Ingress certificates
- Certificate private keys
- Certificate chains

**Features**:
- Automatic certificate rotation
- PKI (Public Key Infrastructure) engine
- Certificate expiry monitoring

### 4. 🔄 Dynamic Secret Generation

**Vault can generate**:
- Temporary database credentials
- Time-limited API tokens
- Rotating passwords
- One-time-use credentials

### 5. 📝 Audit Logging

**Vault logs**:
- Who accessed which secret
- When it was accessed
- From which IP/service
- What operations were performed

---

## Your Current Setup (Without Vault)

Let's compare what's handling each of Vault's responsibilities in your setup:

### 1. Cryptographic Key Storage

**Who does it**: ❌ **No centralized management**

| Key Type | Storage Location | Security Level |
|----------|-----------------|----------------|
| **Node Keys** | PersistentVolumes (`/var/lib/indy`) | ⚠️ Stored on disk |
| **Steward/Trustee Keys** | Not managed (manual via indy-cli) | ⚠️ Ad-hoc |
| **Agent Wallet Keys** | Kubernetes Secrets (base64) | ⚠️ Not encrypted |

**Current Flow**:
```
Indy Nodes → Generate keys → Store in local filesystem
```

**Issues**:
- ❌ Keys stored as plain files on disk
- ❌ No encryption at rest (unless PV is encrypted)
- ❌ No audit trail of key access
- ❌ No automatic rotation
- ❌ If PV is deleted, keys are lost

---

### 2. Kubernetes Secret Management

**Who does it**: ✅ **Kubernetes Secrets (built-in)**

**File**: `01-secrets.yaml`

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: trussinet-secrets
stringData:
  POSTGRES_PASSWORD: "trueindy9095"
  ISSUER_WALLET_KEY: "issuer123key"
  HOLDER_WALLET_KEY: "holder123key"
  # ... etc
```

**How it's stored in K8s**:
```
etcd (K8s database) → Base64 encoding (NOT encryption)
```

**Issues**:
- ❌ **Secrets are BASE64, not encrypted** (by default)
  - Anyone with etcd access can decode
  - `echo "dHJ1ZWluZHk5MDk1" | base64 -d` → reveals password
- ❌ Stored in Git (`01-secrets.yaml`)
- ❌ No audit logging
- ❌ No automatic rotation
- ❌ No access control (all pods in namespace can access)

**Current Flow**:
```
01-secrets.yaml → kubectl apply → etcd (base64) → Pods read as env vars
```

---

### 3. TLS Certificate Management

**Who does it**: ❌ **Not implemented**

**Current status**:
- ❌ No TLS/HTTPS (using HTTP)
- ❌ No certificates
- ❌ All traffic unencrypted
- ⚠️ If you add Ingress + cert-manager, then cert-manager handles it

---

### 4. Dynamic Secret Generation

**Who does it**: ❌ **Not available**

**Current status**:
- ❌ Static passwords (never change)
- ❌ No temporary credentials
- ❌ No automatic rotation
- ⚠️ Passwords like "issuer123key" are weak and static

---

### 5. Audit Logging

**Who does it**: ❌ **Not available**

**Current status**:
- ❌ No log of who accessed secrets
- ❌ No log of when secrets were read
- ❌ No compliance audit trail

---

## Side-by-Side Comparison

| Feature | Bevel (with Vault) | Your Current Setup |
|---------|-------------------|-------------------|
| **Secret Storage** | Vault (encrypted) | K8s Secrets (base64) |
| **Encryption at Rest** | ✅ AES-256-GCM | ❌ No (unless etcd encrypted) |
| **Node Key Management** | ✅ Vault | ❌ Local filesystem |
| **Access Control** | ✅ Role-based (Vault policies) | ⚠️ K8s RBAC only |
| **Audit Logging** | ✅ Full audit trail | ❌ None |
| **Secret Rotation** | ✅ Automatic | ❌ Manual only |
| **Dynamic Secrets** | ✅ Yes | ❌ No |
| **TLS Management** | ✅ Vault PKI | ❌ Not configured |
| **Compliance** | ✅ SOC2/PCI ready | ⚠️ Not production-ready |
| **Backup/Recovery** | ✅ Vault snapshots | ⚠️ Manual PV backups |
| **Cost** | 💰 Vault license/server | 💰 Free (K8s built-in) |

---

## Security Comparison

### Bevel (with Vault)

```
┌─────────────────────────────────────────┐
│           HashiCorp Vault               │
│  ┌─────────────────────────────────┐   │
│  │  Encrypted Storage (AES-256)    │   │
│  │  - Node keys                     │   │
│  │  - Steward keys                  │   │
│  │  - K8s secrets                   │   │
│  │  - TLS certificates              │   │
│  └─────────────────────────────────┘   │
│                                         │
│  Access Controls:                       │
│  ✅ AppRole authentication              │
│  ✅ Policy-based access                 │
│  ✅ Audit logging                       │
│  ✅ Automatic unsealing                 │
└─────────────────────────────────────────┘
         ↓ (encrypted)
    Kubernetes Pods
```

**Security layers**:
1. ✅ Vault authentication (AppRole, JWT)
2. ✅ Vault policies (who can access what)
3. ✅ Encryption at rest (AES-256-GCM)
4. ✅ Encryption in transit (TLS)
5. ✅ Audit logs (every access logged)
6. ✅ Secret versioning (can rollback)

---

### Your Current Setup

```
┌─────────────────────────────────────────┐
│         Kubernetes etcd                 │
│  ┌─────────────────────────────────┐   │
│  │  Base64 Encoding (NOT encrypted)│   │
│  │  POSTGRES_PASSWORD: dHJ1ZWlu... │   │
│  │  ISSUER_WALLET_KEY: aXNzdWVy... │   │
│  │  (decode with: echo X | base64 -d)│  │
│  └─────────────────────────────────┘   │
└─────────────────────────────────────────┘
         ↓ (plaintext in pod)
    Kubernetes Pods
    (env vars in plain text)
```

**Security layers**:
1. ⚠️ K8s RBAC (basic access control)
2. ❌ No encryption at rest (by default)
3. ❌ No audit logging
4. ❌ Secrets in Git (`01-secrets.yaml`)

---

## Where Your Secrets Actually Are

### 1. In Git Repository
**File**: `01-secrets.yaml`
```yaml
POSTGRES_PASSWORD: "trueindy9095"  # ← Anyone with repo access can see
```

### 2. In Kubernetes etcd
```bash
# Get the secret from K8s
kubectl get secret trussinet-secrets -n trussinet -o jsonpath='{.data.POSTGRES_PASSWORD}'
# Output: dHJ1ZWluZHk5MDk1

# Decode it (ANYONE with kubectl access can do this)
echo "dHJ1ZWluZHk5MDk1" | base64 -d
# Output: trueindy9095
```

### 3. In Pod Environment Variables
```bash
# Exec into any pod
kubectl exec -it -n trussinet issuer-agent-xxx -- env | grep PASSWORD
# Output: POSTGRES_PASSWORD=trueindy9095
```

### 4. In PersistentVolumes (Node Keys)
```bash
# Node keys stored as files
/var/lib/indy/node1/keys/
  - verification_key
  - signing_key
  - bls_key
```

---

## How to Improve Your Setup (Without Vault)

If you want better security WITHOUT implementing Vault:

### Option 1: Enable K8s Encryption at Rest

**Encrypt etcd** (where secrets are stored):

```yaml
# encryption-config.yaml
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
      - identity: {}
```

**Apply to GKE**:
```bash
gcloud container clusters update indy-test \
  --zone=asia-south1-a \
  --database-encryption-key=projects/PROJECT_ID/locations/LOCATION/keyRings/RING_NAME/cryptoKeys/KEY_NAME
```

---

### Option 2: Use Google Secret Manager

**Instead of K8s Secrets**, use Google Cloud Secret Manager:

```bash
# Store secret in Google Cloud
echo -n "trueindy9095" | gcloud secrets create postgres-password --data-file=-

# Use in K8s via External Secrets Operator
apiVersion: external-secrets.io/v1beta1
kind: ExternalSecret
metadata:
  name: postgres-secret
spec:
  secretStoreRef:
    name: gcp-backend
  target:
    name: postgres-credentials
  data:
  - secretKey: password
    remoteRef:
      key: postgres-password
```

**Benefits**:
- ✅ Encrypted at rest (Google manages encryption)
- ✅ Access logging (Cloud Audit Logs)
- ✅ IAM-based access control
- ✅ Secret versioning
- ✅ No secrets in Git

---

### Option 3: Use Sealed Secrets

**Encrypt secrets BEFORE committing to Git**:

```bash
# Install sealed-secrets controller
kubectl apply -f https://github.com/bitnami-labs/sealed-secrets/releases/download/v0.24.0/controller.yaml

# Create sealed secret (encrypted)
kubeseal --format yaml < 01-secrets.yaml > 01-sealed-secrets.yaml

# Commit 01-sealed-secrets.yaml to Git (safe - encrypted)
# Controller decrypts it in-cluster
```

**Benefits**:
- ✅ Safe to commit to Git (encrypted)
- ✅ Only cluster can decrypt
- ❌ Still not as good as Vault

---

## Should You Implement Vault?

### ✅ YES - Implement Vault if:
- Production environment
- Compliance requirements (SOC2, PCI, HIPAA)
- Need audit trails
- Multi-team environment
- Need secret rotation
- High security requirements

### ⚠️ MAYBE - Consider alternatives if:
- Development/testing only
- Small team
- Cost-sensitive
- Use Google Secret Manager instead

### ❌ NO - Current setup OK if:
- Personal project
- Testing only
- No sensitive data
- Short-lived deployment

---

## Summary

### What Vault Does in Bevel:
1. ✅ Centralized secret management
2. ✅ Encrypted key storage
3. ✅ Audit logging
4. ✅ Dynamic secrets
5. ✅ TLS certificate management
6. ✅ Secret rotation

### What Does This in Your Setup:
1. ⚠️ **Kubernetes Secrets** (base64, not encrypted)
2. ⚠️ **Local filesystem** (node keys)
3. ❌ **Nothing** (no audit logging)
4. ❌ **Nothing** (no dynamic secrets)
5. ❌ **Nothing** (no TLS)
6. ❌ **Nothing** (manual rotation only)

### Your Options:

| Option | Security | Complexity | Cost |
|--------|----------|-----------|------|
| **Current (K8s Secrets)** | ⚠️ Low | ✅ Simple | ✅ Free |
| **K8s Secrets + etcd encryption** | ⚠️ Medium | ⚠️ Medium | ✅ Free |
| **Google Secret Manager** | ✅ High | ⚠️ Medium | 💰 ~$6/month |
| **Sealed Secrets** | ⚠️ Medium | ⚠️ Medium | ✅ Free |
| **HashiCorp Vault** | ✅ Very High | ❌ Complex | 💰 $100+/month |

### Recommendation:

**For Production**: Use **Google Secret Manager** + **External Secrets Operator**
- Good security
- Integrated with GCP
- Audit logging via Cloud Audit Logs
- No additional infrastructure to manage

**For Development/Testing**: Keep current setup, but:
- ✅ Add `.env` to `.gitignore`
- ✅ Don't commit `01-secrets.yaml` with real values
- ✅ Use stronger passwords
- ✅ Enable GKE Application-layer Secrets Encryption
