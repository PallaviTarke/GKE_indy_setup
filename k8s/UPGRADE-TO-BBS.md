# TruSSINet - Upgrade to BBS+ Signatures

**Upgrade Guide: Adding BBS+ Support to ACA-Py Agents**

---

## 🎯 What Changed

### 1. **New Base Image**
- **Old**: `bcgovimages/aries-cloudagent:py3.12_1.2.0`
- **New**: `ghcr.io/openwallet-foundation/acapy-agent:py3.12-1.2-lts`

### 2. **Added BBS+ Dependencies**
All agents now include:
```dockerfile
RUN pip install 'aries-cloudagent[bbs]' pyld aiohttp
```

### 3. **New DIDComm MIME Type**
Added flag to all agents:
```
--emit-new-didcomm-mime-type
```

### 4. **Updated Image Tags**
- **Old**: `v1.0`
- **New**: `v2.0-bbs`

---

## 📦 Files Modified

### Created:
- ✅ `agents/issuer/Dockerfile` - Custom Dockerfile with BBS+
- ✅ `agents/holder/Dockerfile` - Custom Dockerfile with BBS+
- ✅ `agents/verifier/Dockerfile` - Custom Dockerfile with BBS+

### Updated:
- ✅ `gke/build-and-push-gcr.sh` - Build script to use custom Dockerfiles
- ✅ `gke-manifests/07-agents/issuer-deployment.yaml`
  - Image: `gcr.io/project-pallavi-tarke/issuer-agent:v2.0-bbs`
  - Added: `--emit-new-didcomm-mime-type`
- ✅ `gke-manifests/07-agents/holder-deployment.yaml`
  - Image: `gcr.io/project-pallavi-tarke/holder-agent:v2.0-bbs`
  - Added: `--emit-new-didcomm-mime-type`
- ✅ `gke-manifests/07-agents/verifier-deployment.yaml`
  - Image: `gcr.io/project-pallavi-tarke/verifier-agent:v2.0-bbs`
  - Added: `--emit-new-didcomm-mime-type`

---

## 🚀 Deployment Steps

### Step 1: Build New Images with BBS+ Support

```bash
# Navigate to gke directory
cd gke

# Set your GCP project
export PROJECT_ID="project-pallavi-tarke"
export IMAGE_TAG="v2.0-bbs"

# Build and push new images
bash build-and-push-gcr.sh
```

**Expected output:**
```
[INFO]    Building issuer-agent with BBS+ support...
[INFO]    Pushing issuer-agent to GCR...
[OK]      issuer-agent built and pushed
[INFO]    Building holder-agent with BBS+ support...
[INFO]    Pushing holder-agent to GCR...
[OK]      holder-agent built and pushed
[INFO]    Building verifier-agent with BBS+ support...
[INFO]    Pushing verifier-agent to GCR...
[OK]      verifier-agent built and pushed
```

**Time**: ~10-15 minutes (depending on network speed)

---

### Step 2: Verify Images are in GCR

```bash
# List images in GCR
gcloud container images list --repository=gcr.io/project-pallavi-tarke

# Check specific image tags
gcloud container images list-tags gcr.io/project-pallavi-tarke/issuer-agent
gcloud container images list-tags gcr.io/project-pallavi-tarke/holder-agent
gcloud container images list-tags gcr.io/project-pallavi-tarke/verifier-agent
```

**Expected**: You should see `v2.0-bbs` and `latest` tags for each agent.

---

### Step 3: Apply Updated Deployments

```bash
# Apply updated deployments (one at a time to avoid downtime)
kubectl apply -f gke-manifests/07-agents/issuer-deployment.yaml
kubectl apply -f gke-manifests/07-agents/holder-deployment.yaml
kubectl apply -f gke-manifests/07-agents/verifier-deployment.yaml
```

**Or apply all at once:**
```bash
kubectl apply -f gke-manifests/07-agents/
```

---

### Step 4: Watch Pods Rolling Update

```bash
# Watch pods restart with new images
kubectl get pods -n trussinet -w
```

**Expected sequence:**
1. Old pod terminates (e.g., `issuer-agent-xxx Terminating`)
2. New pod starts (e.g., `issuer-agent-yyy Init:0/1`)
3. Init container runs (`Init:1/1`)
4. Pod becomes ready (`Running 1/1`)

**Press Ctrl+C to stop watching**

---

### Step 5: Verify New Images are Running

```bash
# Check which image version is running
kubectl get pods -n trussinet -l app=issuer-agent -o jsonpath='{.items[0].spec.containers[0].image}'
kubectl get pods -n trussinet -l app=holder-agent -o jsonpath='{.items[0].spec.containers[0].image}'
kubectl get pods -n trussinet -l app=verifier-agent -o jsonpath='{.items[0].spec.containers[0].image}'
```

**Expected output:**
```
gcr.io/project-pallavi-tarke/issuer-agent:v2.0-bbs
gcr.io/project-pallavi-tarke/holder-agent:v2.0-bbs
gcr.io/project-pallavi-tarke/verifier-agent:v2.0-bbs
```

---

### Step 6: Test Agents are Working

```bash
# Test each agent's status endpoint
curl http://34.180.33.241:8031/status  # Issuer
curl http://34.47.210.81:8041/status   # Holder
curl http://34.180.8.75:8051/status    # Verifier
```

**Expected**: All should return `{"version": "1.2.0", "label": "Aries Cloud Agent"}`

---

### Step 7: Verify BBS+ Support is Enabled

```bash
# Check agent logs for BBS+ initialization
kubectl logs -n trussinet -l app=issuer-agent --tail=50 | grep -i bbs
```

**Expected**: Should see logs indicating BBS+ cryptography is available.

---

## 🔍 Verification Checklist

After upgrade, verify:

- [ ] All 3 pods are running: `kubectl get pods -n trussinet`
- [ ] Images are `v2.0-bbs`: Check step 5
- [ ] Agents respond to `/status`: Check step 6
- [ ] No errors in logs: `kubectl logs -n trussinet -l app=issuer-agent`
- [ ] Swagger UI accessible:
  - [ ] Issuer: http://34.180.33.241:8031/api/doc
  - [ ] Holder: http://34.47.210.81:8041/api/doc
  - [ ] Verifier: http://34.180.8.75:8051/api/doc
- [ ] Existing connections still work: `GET /connections`

---

## ⚠️ Troubleshooting

### Problem: Pods stuck in ImagePullBackOff

**Solution:**
```bash
# Check if images exist in GCR
gcloud container images list-tags gcr.io/project-pallavi-tarke/issuer-agent

# If missing, rebuild
cd gke && bash build-and-push-gcr.sh
```

### Problem: Pods CrashLoopBackOff

**Solution:**
```bash
# Check pod logs
kubectl logs -n trussinet -l app=issuer-agent --tail=100

# Common issues:
# 1. Database connection failed → Check postgres is running
# 2. Genesis file missing → Check ConfigMap: kubectl get cm genesis-files -n trussinet
# 3. Wallet key mismatch → Check secrets: kubectl get secret trussinet-secrets -n trussinet
```

### Problem: pip install fails during build

**Solution:**
```bash
# Increase Docker memory (Docker Desktop settings)
# Or build on cloud shell with more resources:
gcloud cloud-shell ssh
cd /tmp
git clone <your-repo>
cd k8s/gke
bash build-and-push-gcr.sh
```

### Problem: Old connections don't work

**Solution:**
This is expected. After upgrading to BBS+ and new DIDComm MIME types:
1. Delete old connections
2. Create new connections using the updated Swagger UI
3. Test the new connection establishment

---

## 📊 What You Get with BBS+

### Before (v1.0):
- ✅ Standard AnonCreds credentials
- ✅ CL signatures (Camenisch-Lysyanskaya)
- ❌ No selective disclosure
- ❌ No ZKP (Zero-Knowledge Proofs) for predicates

### After (v2.0-bbs):
- ✅ **BBS+ signatures** (Boneh-Boyen-Shacham)
- ✅ **Selective disclosure** - Reveal only specific attributes
- ✅ **Zero-knowledge predicates** - Prove age > 18 without revealing exact age
- ✅ **Smaller credential sizes**
- ✅ **Better privacy**
- ✅ **W3C VC compatibility** (upcoming)

---

## 🧪 Testing BBS+ Features

### Test 1: Create a BBS+ Credential Definition

Once upgraded, you can create BBS+ credential definitions:

```bash
# On Issuer Swagger UI
POST /credential-definitions
{
  "schema_id": "YOUR_SCHEMA_ID",
  "tag": "bbs-default",
  "support_revocation": false,
  "revocation_registry_size": 0,
  "signature_type": "BLS12381G2"  # BBS+ signature type
}
```

### Test 2: Issue BBS+ Credential

```bash
POST /issue-credential/send
{
  "connection_id": "YOUR_CONNECTION_ID",
  "cred_def_id": "YOUR_BBS_CRED_DEF_ID",
  "credential_proposal": {
    "attributes": [
      {"name": "name", "value": "Alice"},
      {"name": "age", "value": "25"},
      {"name": "degree", "value": "PhD"}
    ]
  }
}
```

### Test 3: Selective Disclosure Proof

Request proof of only specific attributes:

```bash
POST /present-proof/send-request
{
  "connection_id": "YOUR_CONNECTION_ID",
  "proof_request": {
    "requested_attributes": {
      "degree_only": {
        "name": "degree",  # Only reveal degree, not name or age
        "restrictions": [{"cred_def_id": "YOUR_BBS_CRED_DEF_ID"}]
      }
    }
  }
}
```

---

## 🔄 Rollback Plan (If Needed)

If something goes wrong:

### Quick Rollback:
```bash
# Revert to old image tags
kubectl set image deployment/issuer-agent issuer-agent=gcr.io/project-pallavi-tarke/issuer-agent:v1.0 -n trussinet
kubectl set image deployment/holder-agent holder-agent=gcr.io/project-pallavi-tarke/holder-agent:v1.0 -n trussinet
kubectl set image deployment/verifier-agent verifier-agent=gcr.io/project-pallavi-tarke/verifier-agent:v1.0 -n trussinet
```

### Full Rollback:
```bash
# Restore from backup (if you made one)
kubectl apply -f backup-manifests/07-agents/
```

---

## 📝 Summary

**What we did:**
1. ✅ Created custom Dockerfiles with BBS+ support
2. ✅ Updated build script to build from custom Dockerfiles
3. ✅ Updated all 3 agent deployments to use new images
4. ✅ Added `--emit-new-didcomm-mime-type` flag
5. ✅ Ready to test BBS+ credentials!

**Next steps:**
1. Build and push images (Step 1)
2. Apply updated deployments (Step 3)
3. Test BBS+ credential issuance

**Time to upgrade**: ~20-30 minutes total

---

**Date**: March 25, 2026
**Version**: 2.0-bbs
**Status**: Ready to deploy
