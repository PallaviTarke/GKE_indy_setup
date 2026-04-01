# TruSSINet - GitHub Changes Merged Successfully

**Date**: March 25, 2026
**Changes merged from**: `C:\Users\pallavi\hyperledger-indy-v3\k8s\`
**To**: `C:\Users\pallavi\Downloads\k8s\k8s\`

---

## ✅ What Was Merged

### Files Copied from GitHub Repo:

1. **`agents/aca-py/issuer/Dockerfile`** ✅
   - Base: `ghcr.io/openwallet-foundation/acapy-agent:py3.12-1.2-lts`
   - Installed: `aries-cloudagent[bbs]`, `pyld`, `aiohttp`
   - Added: postgres support via `aries-askar[postgres]`

2. **`agents/aca-py/issuer/start.sh`** ✅
   - Added: `--emit-new-didcomm-mime-type`
   - Already configured with multitenant and JWT

3. **`agents/aca-py/holder/Dockerfile`** ✅
   - Same as Issuer (BBS+ enabled)

4. **`agents/aca-py/holder/start.sh`** ✅
   - Added: `--emit-new-didcomm-mime-type`
   - Configured with all auto-accept flags

5. **`agents/aca-py/verifier/Dockerfile`** ✅
   - Same as Issuer (BBS+ enabled)

6. **`agents/aca-py/verifier/start.sh`** ✅
   - Added: `--emit-new-didcomm-mime-type`

### Files Updated:

1. **`gke/build-and-push-gcr.sh`** ✅
   - Updated paths: `agents/issuer` → `agents/aca-py/issuer`
   - Now builds from GitHub repo's Dockerfiles

2. **`upgrade-to-bbs.ps1`** ✅
   - Updated paths to match new structure

3. **`gke-manifests/07-agents/*.yaml`** ✅ (Already updated earlier)
   - Image tags: `v2.0-bbs`
   - ImagePullPolicy: `Always`
   - Removed: wait-for-tails init container

---

## 📂 New Directory Structure

```
C:\Users\pallavi\Downloads\k8s\k8s\
├── agents/
│   └── aca-py/
│       ├── issuer/
│       │   ├── Dockerfile       (FROM ghcr.io/.../acapy-agent:py3.12-1.2-lts)
│       │   └── start.sh         (with --emit-new-didcomm-mime-type)
│       ├── holder/
│       │   ├── Dockerfile
│       │   └── start.sh
│       └── verifier/
│           ├── Dockerfile
│           └── start.sh
├── gke-manifests/
│   └── 07-agents/
│       ├── issuer-deployment.yaml   (image: gcr.io/.../issuer-agent:v2.0-bbs)
│       ├── holder-deployment.yaml   (image: gcr.io/.../holder-agent:v2.0-bbs)
│       └── verifier-deployment.yaml (image: gcr.io/.../verifier-agent:v2.0-bbs)
├── gke/
│   └── build-and-push-gcr.sh        (updated with new paths)
├── upgrade-to-bbs.ps1               (PowerShell deployment script)
├── UPGRADE-TO-BBS.md                (deployment guide)
└── backup-20260325/                 (backup of previous work)
```

---

## 🎯 What's Included Now

### BBS+ Support:
- ✅ **Selective Disclosure** - Reveal only specific credential attributes
- ✅ **Zero-Knowledge Proofs** - Prove predicates without revealing data
- ✅ **W3C VC Format** - Compatible with W3C Verifiable Credentials
- ✅ **Latest ACA-Py LTS** - Stable long-term support version

### Configuration Updates:
- ✅ **Multitenant Mode** - Support multiple wallets per agent
- ✅ **JWT Secrets** - Secure authentication
- ✅ **New DIDComm** - Updated messaging protocol
- ✅ **PostgreSQL Storage** - Wallet persistence in database

---

## 🚀 Next Steps - Deploy to GKE

### Option 1: Automated Deployment (Recommended)

Run the PowerShell script:
```powershell
.\upgrade-to-bbs.ps1
```

This will:
1. Build all 3 Docker images with BBS+
2. Push images to Google Container Registry
3. Apply updated Kubernetes deployments
4. Wait for pods to be ready
5. Test all agent endpoints

**Time**: ~20-30 minutes

---

### Option 2: Manual Deployment

#### Step 1: Build and Push Images

```bash
cd gke
export PROJECT_ID="project-pallavi-tarke"
export IMAGE_TAG="v2.0-bbs"
bash build-and-push-gcr.sh
```

#### Step 2: Apply Updated Deployments

```bash
kubectl apply -f gke-manifests/07-agents/issuer-deployment.yaml
kubectl apply -f gke-manifests/07-agents/holder-deployment.yaml
kubectl apply -f gke-manifests/07-agents/verifier-deployment.yaml
```

#### Step 3: Wait for Pods

```bash
kubectl get pods -n trussinet -w
```

Press Ctrl+C when all pods show `Running 1/1`

#### Step 4: Test Agents

```bash
curl http://34.180.33.241:8031/status  # Issuer
curl http://34.47.210.81:8041/status   # Holder
curl http://34.180.8.75:8051/status    # Verifier
```

All should return: `{"version": "1.2.0"}`

---

## 🔍 Verification Checklist

After deployment, verify:

- [ ] All 3 pods are running: `kubectl get pods -n trussinet`
- [ ] Images are `v2.0-bbs`:
  ```bash
  kubectl get pods -n trussinet -o jsonpath='{.items[*].spec.containers[*].image}' | tr ' ' '\n'
  ```
- [ ] Agents respond to `/status`:
  - [ ] Issuer: http://34.180.33.241:8031/status
  - [ ] Holder: http://34.47.210.81:8041/status
  - [ ] Verifier: http://34.180.8.75:8051/status
- [ ] Swagger UI accessible:
  - [ ] Issuer: http://34.180.33.241:8031/api/doc
  - [ ] Holder: http://34.47.210.81:8041/api/doc
  - [ ] Verifier: http://34.180.8.75:8051/api/doc
- [ ] No errors in logs: `kubectl logs -n trussinet -l app=issuer-agent --tail=50`
- [ ] Can create connections between agents
- [ ] BBS+ features available in Swagger UI

---

## 📊 Comparison: Before vs After

### Before (Old Setup):
- Base Image: `bcgovimages/aries-cloudagent:py3.12_1.2.0`
- No BBS+ support
- No selective disclosure
- Simple tagging from base image

### After (GitHub Merged):
- Base Image: `ghcr.io/openwallet-foundation/acapy-agent:py3.12-1.2-lts`
- ✅ BBS+ signatures enabled
- ✅ Selective disclosure & ZKP
- ✅ W3C VC format support
- ✅ Custom Dockerfiles with proper dependencies
- ✅ New DIDComm MIME types
- ✅ Latest LTS version

---

## ⚠️ Breaking Changes

### What Will NOT Work After Upgrade:

1. **Old Connections**
   - Connections created before upgrade may fail
   - **Solution**: Delete old connections, create new ones

2. **Different Image Names**
   - Old: Just tagged from base image
   - New: Custom-built images
   - **Solution**: Already handled in deployment manifests

3. **Wait-for-Tails Init Container**
   - Removed since tails-server is optional
   - **Solution**: Already removed from GKE manifests

---

## 🛠️ Troubleshooting

### Problem: Docker build fails with "pip install" error

**Solution**:
```bash
# Increase Docker memory (Docker Desktop → Settings → Resources)
# Or use more memory
docker build --memory=4g -t ...
```

### Problem: Pods stuck in ImagePullBackOff

**Solution**:
```bash
# Verify images exist in GCR
gcloud container images list-tags gcr.io/project-pallavi-tarke/issuer-agent

# If missing, rebuild
cd gke && bash build-and-push-gcr.sh
```

### Problem: Agents crash with "BBS module not found"

**Solution**:
```bash
# Verify Dockerfile has BBS+ install line
grep -i bbs agents/aca-py/issuer/Dockerfile

# Should see: RUN pip install 'aries-cloudagent[bbs]' pyld aiohttp
```

---

## 💾 Backup Information

**Backup location**: `backup-20260325/`

Contains:
- Previous `gke-manifests/` directory
- Previous `agents/` directory (if existed)

To restore:
```bash
cp -r backup-20260325/gke-manifests/* gke-manifests/
cp -r backup-20260325/agents/* agents/
```

---

## 📝 Summary

✅ **Merged**: Latest agent configurations from GitHub repo
✅ **Includes**: BBS+ signatures, selective disclosure, W3C VC support
✅ **Updated**: Build scripts, deployment manifests, documentation
✅ **Ready**: To deploy to GKE with `.\upgrade-to-bbs.ps1`

**Next command**:
```powershell
.\upgrade-to-bbs.ps1
```

---

**All changes merged successfully!** 🎉

See [UPGRADE-TO-BBS.md](UPGRADE-TO-BBS.md) for detailed deployment guide.
