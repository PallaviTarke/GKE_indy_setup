# BBS+ Selective Disclosure Fix - Summary

## What Was Wrong

### Local Setup (Working ✅)
```dockerfile
RUN pip install 'aries-cloudagent[bbs]' pyld aiohttp
```

### GKE Setup (Broken ❌)
```dockerfile
RUN pip install ursa-bbs-signatures pyld aiohttp
```

## The Difference

| Package | What It Provides |
|---------|------------------|
| `ursa-bbs-signatures` | Only the BBS+ cryptographic library |
| `aries-cloudagent[bbs]` | **Updated ACA-Py code** + cryptographic library + bug fixes for DIF Presentation Exchange |

The `[bbs]` extra installs patches and updated handlers that fix the selective disclosure bugs in ACA-Py 1.3.x.

---

## What I Fixed

### Updated Files:
1. ✅ `agents/aca-py/issuer/Dockerfile`
2. ✅ `agents/aca-py/holder/Dockerfile`
3. ✅ `agents/aca-py/verifier/Dockerfile`

**Change:** Replaced `ursa-bbs-signatures` with `aries-cloudagent[bbs]`

---

## How to Deploy the Fix

### Quick Steps:

1. **Rebuild images:**
   ```bash
   # On Windows:
   rebuild-agents.bat

   # On Linux/Mac:
   ./rebuild-agents.sh
   ```

2. **For GKE deployment:**
   - See detailed guide: [REBUILD_AND_DEPLOY_GKE.md](./REBUILD_AND_DEPLOY_GKE.md)
   - Option A: Push to Google Container Registry (recommended)
   - Option B: Load images to nodes

3. **Restart pods:**
   ```bash
   kubectl delete pod -n trussinet -l app=holder-agent
   kubectl delete pod -n trussinet -l app=verifier-agent
   kubectl delete pod -n trussinet -l app=issuer-agent
   ```

4. **Test selective disclosure:**
   - Use presentation request with `"limit_disclosure": "required"`
   - Should work like your local setup ✅

---

## Why This Happened

Your **local environment** and **GKE environment** were using **different Dockerfiles** or **different versions** of the same Dockerfile.

Most likely:
- Local: Updated Dockerfile with `aries-cloudagent[bbs]`
- GKE: Old cached images with `ursa-bbs-signatures`
- `imagePullPolicy: Never` → Kubernetes used cached old images

---

## Expected Results After Fix

### Before (Broken):
```
WITH limit_disclosure:
❌ Verifier stuck in "request-sent" state
❌ Holder gets error: "Credential is not applicable for field..."
❌ No selective disclosure
```

### After (Fixed):
```
WITH limit_disclosure:
✅ Verifier state: "done"
✅ Holder creates derived proof
✅ Only requested fields revealed (e.g., name + achievement.name)
✅ Description field HIDDEN
✅ Verified: true
```

---

## Verification

After deployment, check the package is installed:

```bash
kubectl exec -n trussinet \
  $(kubectl get pod -n trussinet -l app=holder-agent -o jsonpath='{.items[0].metadata.name}') \
  -- pip list | grep -i "aries\|bbs"
```

Should show:
```
aries-cloudagent     X.X.X
ursa-bbs-signatures  X.X.X
```

---

## Files Created

1. ✅ **BBS_FIX_SUMMARY.md** (this file) - Overview
2. ✅ **REBUILD_AND_DEPLOY_GKE.md** - Detailed deployment guide
3. ✅ **rebuild-agents.bat** - Windows build script
4. ✅ **rebuild-agents.sh** - Linux/Mac build script
5. ✅ **Updated Dockerfiles** - All three agents fixed

---

## Next Steps

1. Run `rebuild-agents.bat` (or `.sh`)
2. Follow [REBUILD_AND_DEPLOY_GKE.md](./REBUILD_AND_DEPLOY_GKE.md) for GKE deployment
3. Test selective disclosure
4. Celebrate! 🎉
