# 🚀 Deploy BBS+ Fix to GKE - START HERE

## What's Been Fixed

Your **local setup** works because it uses:
```dockerfile
RUN pip install 'aries-cloudagent[bbs]' pyld aiohttp  ✅
```

Your **GKE setup** was broken because it used:
```dockerfile
RUN pip install ursa-bbs-signatures pyld aiohttp  ❌
```

**I've already fixed all the Dockerfiles!** ✅

---

## Ready to Deploy? Follow These Steps:

### ✅ Step 1: Start Docker Desktop

1. Open Windows Start menu
2. Search for "Docker Desktop"
3. Launch it and wait until running
4. Verify: Open PowerShell or CMD and run:
   ```bash
   docker ps
   ```
   Should show container list (or empty), not an error.

---

### ✅ Step 2: Run the Automated Deployment Script

I've created a script that does EVERYTHING for you:

```bash
cd c:\Users\pallavi\Downloads\k8s\k8s
.\deploy-bbs-fix.bat
```

**What it does:**
1. ✅ Checks Docker is running
2. ✅ Builds all 3 agent images with BBS+ fix
3. ✅ Configures authentication for GCR
4. ✅ Pushes images to Google Container Registry
5. ✅ Deploys to your GKE cluster
6. ✅ Waits for rollout to complete
7. ✅ Shows you the pod status

**Time:** About 10-15 minutes (mostly uploading images)

---

### ✅ Step 3: Verify Deployment

After the script completes, check pods are running:

```bash
kubectl get pods -n trussinet
```

Should show:
```
NAME                              READY   STATUS    RESTARTS   AGE
holder-agent-xxxxx                1/1     Running   0          2m
issuer-agent-xxxxx                1/1     Running   0          2m
verifier-agent-xxxxx              1/1     Running   0          2m
```

---

### ✅ Step 4: Test Selective Disclosure

Now test with `limit_disclosure: "required"`:

**Verifier sends request:**
```json
POST {{VERIFIER}}/present-proof-2.0/send-request
{
  "connection_id": "b956d806-bd36-4665-b2f0-d86387954d41",
  "auto_remove": false,
  "presentation_request": {
    "dif": {
      "options": {
        "challenge": "aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee",
        "domain": "trussinet.local"
      },
      "presentation_definition": {
        "id": "bbbbbbbb-cccc-4ddd-8eee-ffffffffffff",
        "format": {
          "ldp_vp": { "proof_type": ["BbsBlsSignature2020"] }
        },
        "input_descriptors": [{
          "id": "ob3_descriptor",
          "name": "OpenBadgeCredential",
          "purpose": "Verify degree",
          "schema": [{
            "uri": "https://purl.imsglobal.org/spec/vc/ob/vocab.html#OpenBadgeCredential"
          }],
          "constraints": {
            "limit_disclosure": "required",
            "fields": [
              { "path": ["$.credentialSubject.name"] },
              { "path": ["$.credentialSubject.achievement.name"] }
            ]
          }
        }]
      }
    }
  }
}
```

**Holder sends presentation:**
```json
POST {{HOLDER}}/present-proof-2.0/records/{pres_ex_id}/send-presentation
{
  "dif": {
    "record_ids": {
      "ob3_descriptor": ["84705c3a87fb40529869fdab4b27e055"]
    }
  }
}
```

**Check verifier:**
```json
GET {{VERIFIER}}/present-proof-2.0/records
```

**Expected Result:**
- ✅ State: `done`
- ✅ `"verified": "true"`
- ✅ Shows ONLY: name + achievement.name
- ✅ **Description is HIDDEN!** (Selective disclosure working!)

---

## Files Created for You

| File | Purpose |
|------|---------|
| **START_HERE.md** | This file - quick start guide |
| **deploy-bbs-fix.bat** | Automated deployment script |
| **DEPLOY_TO_GKE_STEP_BY_STEP.md** | Detailed manual steps |
| **BBS_FIX_SUMMARY.md** | Explanation of what was wrong |
| **REBUILD_AND_DEPLOY_GKE.md** | Alternative deployment methods |

---

## Files Modified for You

| File | Change |
|------|--------|
| `agents/aca-py/issuer/Dockerfile` | ✅ Now uses `aries-cloudagent[bbs]` |
| `agents/aca-py/holder/Dockerfile` | ✅ Now uses `aries-cloudagent[bbs]` |
| `agents/aca-py/verifier/Dockerfile` | ✅ Now uses `aries-cloudagent[bbs]` |
| `07-agents/issuer-deployment.yaml` | ✅ Updated image to GCR with `Always` pull policy |
| `07-agents/holder-deployment.yaml` | ✅ Updated image to GCR with `Always` pull policy |
| `07-agents/verifier-deployment.yaml` | ✅ Updated image to GCR with `Always` pull policy |

---

## Quick Troubleshooting

### Docker Not Running
**Error:** `error during connect: ... dockerDesktopLinuxEngine`
**Fix:** Start Docker Desktop and wait for it to fully start

### GCloud Not Authenticated
**Error:** `ERROR: (gcloud.auth.configure-docker) ...`
**Fix:** Run `gcloud auth login` first

### Pods Not Updating
**Fix:**
```bash
kubectl delete pod -n trussinet --all
kubectl get pods -n trussinet -w
```

### Still Getting "request-sent" State
**Check:** Verify the new images are deployed:
```bash
kubectl describe pod -n trussinet -l app=holder-agent | grep Image:
```
Should show: `gcr.io/project-pallavi-tarke/holder-agent:bbs-fixed`

**Check logs:**
```bash
kubectl logs -n trussinet -l app=holder-agent --tail=100
kubectl logs -n trussinet -l app=verifier-agent --tail=100
```

---

## Ready? Let's Go!

1. ✅ **Start Docker Desktop**
2. ✅ **Run:** `.\deploy-bbs-fix.bat`
3. ✅ **Wait:** 10-15 minutes
4. ✅ **Test:** Selective disclosure with `limit_disclosure: "required"`
5. ✅ **Celebrate!** 🎉

---

## Need Help?

- **Detailed manual steps:** See [DEPLOY_TO_GKE_STEP_BY_STEP.md](./DEPLOY_TO_GKE_STEP_BY_STEP.md)
- **Understanding the fix:** See [BBS_FIX_SUMMARY.md](./BBS_FIX_SUMMARY.md)
- **Alternative methods:** See [REBUILD_AND_DEPLOY_GKE.md](./REBUILD_AND_DEPLOY_GKE.md)

Good luck! 🚀
