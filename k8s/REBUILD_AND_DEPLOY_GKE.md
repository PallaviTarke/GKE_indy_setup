# Rebuild and Deploy Updated BBS+ Images to GKE

## Problem
Your GKE deployment uses old Docker images with `ursa-bbs-signatures` instead of the working `aries-cloudagent[bbs]` package from your local setup.

## Dockerfiles Updated
All three Dockerfiles now use:
```dockerfile
RUN pip install 'aries-cloudagent[bbs]' pyld aiohttp
```

This matches your **working local setup**.

---

## Deployment Options

### **Option 1: Use Google Container Registry (Recommended for GKE)**

#### Step 1: Build and Tag Images
```bash
cd c:\Users\pallavi\Downloads\k8s\k8s

# Set your GCP project ID
export PROJECT_ID=your-gcp-project-id

# Build and tag issuer
docker build -t gcr.io/${PROJECT_ID}/issuer-agent:bbs-fixed \
  -f agents/aca-py/issuer/Dockerfile agents/aca-py/issuer/

# Build and tag holder
docker build -t gcr.io/${PROJECT_ID}/holder-agent:bbs-fixed \
  -f agents/aca-py/holder/Dockerfile agents/aca-py/holder/

# Build and tag verifier
docker build -t gcr.io/${PROJECT_ID}/verifier-agent:bbs-fixed \
  -f agents/aca-py/verifier/Dockerfile agents/aca-py/verifier/
```

#### Step 2: Push to GCR
```bash
# Authenticate with GCR
gcloud auth configure-docker

# Push images
docker push gcr.io/${PROJECT_ID}/issuer-agent:bbs-fixed
docker push gcr.io/${PROJECT_ID}/holder-agent:bbs-fixed
docker push gcr.io/${PROJECT_ID}/verifier-agent:bbs-fixed
```

#### Step 3: Update Deployment Files
Update `07-agents/issuer-deployment.yaml`:
```yaml
containers:
  - name: issuer-agent
    image: gcr.io/YOUR-PROJECT-ID/issuer-agent:bbs-fixed
    imagePullPolicy: Always  # ← Change from Never to Always
```

Update `07-agents/holder-deployment.yaml`:
```yaml
containers:
  - name: holder-agent
    image: gcr.io/YOUR-PROJECT-ID/holder-agent:bbs-fixed
    imagePullPolicy: Always  # ← Change from Never to Always
```

Update `07-agents/verifier-deployment.yaml`:
```yaml
containers:
  - name: verifier-agent
    image: gcr.io/YOUR-PROJECT-ID/verifier-agent:bbs-fixed
    imagePullPolicy: Always  # ← Change from Never to Always
```

#### Step 4: Deploy to GKE
```bash
kubectl apply -f 07-agents/issuer-deployment.yaml
kubectl apply -f 07-agents/holder-deployment.yaml
kubectl apply -f 07-agents/verifier-deployment.yaml

# Force restart to pull new images
kubectl rollout restart deployment/issuer-agent -n trussinet
kubectl rollout restart deployment/holder-agent -n trussinet
kubectl rollout restart deployment/verifier-agent -n trussinet

# Watch rollout status
kubectl rollout status deployment/issuer-agent -n trussinet
kubectl rollout status deployment/holder-agent -n trussinet
kubectl rollout status deployment/verifier-agent -n trussinet
```

---

### **Option 2: Load Images to GKE Nodes (If Using Node Pools)**

If you're loading images directly to nodes:

#### Step 1: Build Images Locally
```bash
cd c:\Users\pallavi\Downloads\k8s\k8s

docker build -t issuer-agent:bbs-fixed \
  -f agents/aca-py/issuer/Dockerfile agents/aca-py/issuer/

docker build -t holder-agent:bbs-fixed \
  -f agents/aca-py/holder/Dockerfile agents/aca-py/holder/

docker build -t verifier-agent:bbs-fixed \
  -f agents/aca-py/verifier/Dockerfile agents/aca-py/verifier/
```

#### Step 2: Save Images as TAR Files
```bash
docker save issuer-agent:bbs-fixed -o issuer-agent.tar
docker save holder-agent:bbs-fixed -o holder-agent.tar
docker save verifier-agent:bbs-fixed -o verifier-agent.tar
```

#### Step 3: Load to Each GKE Node
```bash
# Get node names
kubectl get nodes

# For each node:
# 1. Copy tar file to node
gcloud compute scp issuer-agent.tar node-name:/tmp/
gcloud compute scp holder-agent.tar node-name:/tmp/
gcloud compute scp verifier-agent.tar node-name:/tmp/

# 2. SSH to node and load image
gcloud compute ssh node-name
sudo docker load -i /tmp/issuer-agent.tar
sudo docker load -i /tmp/holder-agent.tar
sudo docker load -i /tmp/verifier-agent.tar
exit
```

#### Step 4: Delete Old Pods to Use New Images
```bash
# Delete pods (they'll restart with new images)
kubectl delete pod -n trussinet -l app=issuer-agent
kubectl delete pod -n trussinet -l app=holder-agent
kubectl delete pod -n trussinet -l app=verifier-agent
```

---

## Verify Deployment

### Step 1: Check Pods Are Running
```bash
kubectl get pods -n trussinet
```

Wait until all pods show `1/1 Running`.

### Step 2: Verify BBS+ Package is Installed
```bash
# Check holder agent
kubectl exec -n trussinet -it $(kubectl get pod -n trussinet -l app=holder-agent -o jsonpath='{.items[0].metadata.name}') -- pip list | grep -i bbs

# Should show something like:
# ursa-bbs-signatures  X.X.X
# (and potentially aries-cloudagent with [bbs] extras)
```

### Step 3: Check Agent Logs
```bash
kubectl logs -n trussinet -l app=holder-agent --tail=50
kubectl logs -n trussinet -l app=verifier-agent --tail=50
```

Look for startup messages - no errors related to BBS+.

---

## Test Selective Disclosure

Once deployed, test with `limit_disclosure`:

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

**Expected Result:**
- ✅ Holder sends derived proof
- ✅ Verifier receives and verifies
- ✅ Verifier state becomes `done`
- ✅ Only name and achievement.name are revealed (NOT description!)

---

## Troubleshooting

### Images Not Updating
```bash
# Force delete pods and clear image cache
kubectl delete pod -n trussinet --all
kubectl rollout restart deployment -n trussinet --all
```

### Check Image Version
```bash
# Describe pod to see which image is running
kubectl describe pod -n trussinet -l app=holder-agent | grep Image:
```

### Still Not Working
Check holder logs for the specific error:
```bash
kubectl logs -n trussinet -l app=holder-agent --tail=200 | grep -i "error\|exception"
```
