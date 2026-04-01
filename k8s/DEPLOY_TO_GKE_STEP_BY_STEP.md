# Deploy BBS+ Fixed Images to GKE - Step by Step

## Prerequisites
- ✅ GCP Project: `project-pallavi-tarke`
- ✅ GKE Cluster: `indy-test` (asia-south1-a)
- ✅ Dockerfiles updated with `aries-cloudagent[bbs]`
- ⚠️ Docker Desktop must be running

---

## Step 1: Start Docker Desktop

1. Open Windows Start menu
2. Search for "Docker Desktop"
3. Launch Docker Desktop
4. Wait for Docker to start (icon in system tray will show "Docker Desktop is running")

**Verify Docker is running:**
```bash
docker ps
```

Should show a list of containers (or empty list), not an error.

---

## Step 2: Build Updated Images

Run this command to build all three agent images:

```bash
cd c:\Users\pallavi\Downloads\k8s\k8s

# Build issuer
docker build -t gcr.io/project-pallavi-tarke/issuer-agent:bbs-fixed \
  -f agents/aca-py/issuer/Dockerfile \
  agents/aca-py/issuer/

# Build holder
docker build -t gcr.io/project-pallavi-tarke/holder-agent:bbs-fixed \
  -f agents/aca-py/holder/Dockerfile \
  agents/aca-py/holder/

# Build verifier
docker build -t gcr.io/project-pallavi-tarke/verifier-agent:bbs-fixed \
  -f agents/aca-py/verifier/Dockerfile \
  agents/aca-py/verifier/
```

**Expected output:** Each build should end with "Successfully tagged gcr.io/..."

---

## Step 3: Authenticate with Google Container Registry

```bash
gcloud auth configure-docker
```

When prompted, type `Y` and press Enter.

---

## Step 4: Push Images to GCR

```bash
# Push issuer
docker push gcr.io/project-pallavi-tarke/issuer-agent:bbs-fixed

# Push holder
docker push gcr.io/project-pallavi-tarke/holder-agent:bbs-fixed

# Push verifier
docker push gcr.io/project-pallavi-tarke/verifier-agent:bbs-fixed
```

**Expected output:** Each push should show layers being uploaded and end with "bbs-fixed: digest: sha256:..."

---

## Step 5: Update Kubernetes Deployment Files

### Update Issuer Deployment

Edit `07-agents/issuer-deployment.yaml`:

Find this section:
```yaml
containers:
  - name: issuer-agent
    image: issuer-agent
    imagePullPolicy: Never
```

Replace with:
```yaml
containers:
  - name: issuer-agent
    image: gcr.io/project-pallavi-tarke/issuer-agent:bbs-fixed
    imagePullPolicy: Always
```

### Update Holder Deployment

Edit `07-agents/holder-deployment.yaml`:

Find this section:
```yaml
containers:
  - name: holder-agent
    image: holder-agent
    imagePullPolicy: Never
```

Replace with:
```yaml
containers:
  - name: holder-agent
    image: gcr.io/project-pallavi-tarke/holder-agent:bbs-fixed
    imagePullPolicy: Always
```

### Update Verifier Deployment

Edit `07-agents/verifier-deployment.yaml`:

Find this section:
```yaml
containers:
  - name: verifier-agent
    image: verifier-agent
    imagePullPolicy: Never
```

Replace with:
```yaml
containers:
  - name: verifier-agent
    image: gcr.io/project-pallavi-tarke/verifier-agent:bbs-fixed
    imagePullPolicy: Always
```

---

## Step 6: Deploy to GKE

```bash
# Apply updated deployments
kubectl apply -f 07-agents/issuer-deployment.yaml
kubectl apply -f 07-agents/holder-deployment.yaml
kubectl apply -f 07-agents/verifier-deployment.yaml

# Force restart to pull new images
kubectl rollout restart deployment/issuer-agent -n trussinet
kubectl rollout restart deployment/holder-agent -n trussinet
kubectl rollout restart deployment/verifier-agent -n trussinet
```

---

## Step 7: Monitor Deployment

Watch the rollout status:
```bash
kubectl rollout status deployment/issuer-agent -n trussinet
kubectl rollout status deployment/holder-agent -n trussinet
kubectl rollout status deployment/verifier-agent -n trussinet
```

Each should show: `deployment "xxx-agent" successfully rolled out`

Check all pods are running:
```bash
kubectl get pods -n trussinet
```

All agent pods should show `1/1 Running`.

---

## Step 8: Verify BBS+ Package is Installed

Check that the holder agent has the correct package:

```bash
kubectl exec -n trussinet \
  $(kubectl get pod -n trussinet -l app=holder-agent -o jsonpath='{.items[0].metadata.name}') \
  -- pip list | grep -i "aries\|bbs"
```

**Expected output:**
```
aries-askar              X.X.X
aries-cloudagent         X.X.X
ursa-bbs-signatures      X.X.X
```

---

## Step 9: Test Selective Disclosure

### Get Holder's Presentation Records

```bash
GET {{HOLDER}}/present-proof-2.0/records
```

Note the `pres_ex_id` of the latest request.

### Verifier Sends Request (WITH limit_disclosure)

```json
POST {{VERIFIER}}/present-proof-2.0/send-request
{
  "connection_id": "YOUR_CONNECTION_ID",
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

### Holder Sends Presentation

```json
POST {{HOLDER}}/present-proof-2.0/records/{pres_ex_id}/send-presentation
{
  "dif": {
    "record_ids": {
      "ob3_descriptor": ["YOUR_CREDENTIAL_RECORD_ID"]
    }
  }
}
```

### Verify Result

Check verifier's record:
```bash
GET {{VERIFIER}}/present-proof-2.0/records
```

**Expected Result:**
- ✅ State: `done`
- ✅ `"verified": "true"`
- ✅ Credential shows ONLY: `name` and `achievement.name`
- ✅ `description` field is HIDDEN (selective disclosure working!)

---

## Troubleshooting

### Docker Build Fails
```bash
# Check Docker is running
docker ps

# If error, restart Docker Desktop
```

### Can't Push to GCR
```bash
# Re-authenticate
gcloud auth login
gcloud auth configure-docker
```

### Pods Not Updating
```bash
# Force delete old pods
kubectl delete pod -n trussinet --all

# Wait for new pods
kubectl get pods -n trussinet -w
```

### Check Pod Image
```bash
kubectl describe pod -n trussinet -l app=holder-agent | grep Image:
```

Should show: `gcr.io/project-pallavi-tarke/holder-agent:bbs-fixed`

### Check Logs for Errors
```bash
kubectl logs -n trussinet -l app=holder-agent --tail=100
kubectl logs -n trussinet -l app=verifier-agent --tail=100
```

---

## Summary

After completing these steps:
- ✅ All three agents will have the BBS+ fix (`aries-cloudagent[bbs]`)
- ✅ Selective disclosure will work (like your local setup)
- ✅ Only requested fields will be revealed
- ✅ Non-requested fields (like description) will be hidden

**Time estimate:** 15-20 minutes total
