# =========================================================================
# TruSSINet - Deploy BBS+ Upgrade to GKE
# =========================================================================

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "TruSSINet - BBS+ Upgrade Deployment" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$GCP_PROJECT = "project-pallavi-tarke"
$IMAGE_TAG = "v2.1-nightly-20260325"
$GCR_REGISTRY = "gcr.io/$GCP_PROJECT"

# Step 1: Build Images
Write-Host "[Step 1/5] Building Docker images..." -ForegroundColor Yellow
Write-Host ""

gcloud auth configure-docker gcr.io --quiet

Write-Host "Building Issuer Agent..." -ForegroundColor Cyan
docker build -t "$GCR_REGISTRY/issuer-agent:$IMAGE_TAG" -t "$GCR_REGISTRY/issuer-agent:latest" -f agents/aca-py/issuer/Dockerfile agents/aca-py/issuer/
docker push "$GCR_REGISTRY/issuer-agent:$IMAGE_TAG"
docker push "$GCR_REGISTRY/issuer-agent:latest"

Write-Host "Building Holder Agent..." -ForegroundColor Cyan
docker build -t "$GCR_REGISTRY/holder-agent:$IMAGE_TAG" -t "$GCR_REGISTRY/holder-agent:latest" -f agents/aca-py/holder/Dockerfile agents/aca-py/holder/
docker push "$GCR_REGISTRY/holder-agent:$IMAGE_TAG"
docker push "$GCR_REGISTRY/holder-agent:latest"

Write-Host "Building Verifier Agent..." -ForegroundColor Cyan
docker build -t "$GCR_REGISTRY/verifier-agent:$IMAGE_TAG" -t "$GCR_REGISTRY/verifier-agent:latest" -f agents/aca-py/verifier/Dockerfile agents/aca-py/verifier/
docker push "$GCR_REGISTRY/verifier-agent:$IMAGE_TAG"
docker push "$GCR_REGISTRY/verifier-agent:latest"

Write-Host ""
Write-Host "All images built and pushed!" -ForegroundColor Green

# Step 2: Verify Images
Write-Host ""
Write-Host "[Step 2/5] Verifying images in GCR..." -ForegroundColor Yellow
Write-Host ""

gcloud container images list-tags "$GCR_REGISTRY/issuer-agent" --limit=3
gcloud container images list-tags "$GCR_REGISTRY/holder-agent" --limit=3
gcloud container images list-tags "$GCR_REGISTRY/verifier-agent" --limit=3

Write-Host ""
Write-Host "Images verified!" -ForegroundColor Green

# Step 3: Apply Deployments
Write-Host ""
Write-Host "[Step 3/5] Applying updated deployments..." -ForegroundColor Yellow
Write-Host ""

kubectl apply -f gke-manifests/07-agents/issuer-deployment.yaml
kubectl apply -f gke-manifests/07-agents/holder-deployment.yaml
kubectl apply -f gke-manifests/07-agents/verifier-deployment.yaml

Write-Host ""
Write-Host "Deployments applied!" -ForegroundColor Green

# Step 4: Wait for Pods
Write-Host ""
Write-Host "[Step 4/5] Waiting for pods to be ready..." -ForegroundColor Yellow
Write-Host "This may take 2-3 minutes..." -ForegroundColor Gray
Write-Host ""

Start-Sleep -Seconds 30

for ($i = 1; $i -le 12; $i++) {
    Write-Host "Checking pods (attempt $i/12)..." -ForegroundColor Cyan
    kubectl get pods -n trussinet -l app=issuer-agent
    kubectl get pods -n trussinet -l app=holder-agent
    kubectl get pods -n trussinet -l app=verifier-agent

    $issuerReady = kubectl get pods -n trussinet -l app=issuer-agent -o jsonpath='{.items[0].status.containerStatuses[0].ready}' 2>$null
    $holderReady = kubectl get pods -n trussinet -l app=holder-agent -o jsonpath='{.items[0].status.containerStatuses[0].ready}' 2>$null
    $verifierReady = kubectl get pods -n trussinet -l app=verifier-agent -o jsonpath='{.items[0].status.containerStatuses[0].ready}' 2>$null

    if ($issuerReady -eq "true" -and $holderReady -eq "true" -and $verifierReady -eq "true") {
        Write-Host ""
        Write-Host "All pods are ready!" -ForegroundColor Green
        break
    }

    Start-Sleep -Seconds 15
}

# Step 5: Test Agents
Write-Host ""
Write-Host "[Step 5/5] Testing agent endpoints..." -ForegroundColor Yellow
Write-Host ""

Write-Host "Testing Issuer Agent..." -ForegroundColor Cyan
try {
    $issuer = Invoke-RestMethod -Uri "http://34.180.33.241:8031/status" -Method Get -ErrorAction Stop
    Write-Host "  OK - Issuer Agent: $($issuer.version)" -ForegroundColor Green
} catch {
    Write-Host "  FAIL - Issuer Agent not responding" -ForegroundColor Red
}

Write-Host "Testing Holder Agent..." -ForegroundColor Cyan
try {
    $holder = Invoke-RestMethod -Uri "http://34.47.210.81:8041/status" -Method Get -ErrorAction Stop
    Write-Host "  OK - Holder Agent: $($holder.version)" -ForegroundColor Green
} catch {
    Write-Host "  FAIL - Holder Agent not responding" -ForegroundColor Red
}

Write-Host "Testing Verifier Agent..." -ForegroundColor Cyan
try {
    $verifier = Invoke-RestMethod -Uri "http://34.180.8.75:8051/status" -Method Get -ErrorAction Stop
    Write-Host "  OK - Verifier Agent: $($verifier.version)" -ForegroundColor Green
} catch {
    Write-Host "  FAIL - Verifier Agent not responding" -ForegroundColor Red
}

# Summary
Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Deployment Complete!" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "Images deployed:" -ForegroundColor Yellow
Write-Host "  - $GCR_REGISTRY/issuer-agent:$IMAGE_TAG" -ForegroundColor White
Write-Host "  - $GCR_REGISTRY/holder-agent:$IMAGE_TAG" -ForegroundColor White
Write-Host "  - $GCR_REGISTRY/verifier-agent:$IMAGE_TAG" -ForegroundColor White
Write-Host ""

Write-Host "Agent URLs:" -ForegroundColor Yellow
Write-Host "  Issuer:   http://34.180.33.241:8031/api/doc" -ForegroundColor White
Write-Host "  Holder:   http://34.47.210.81:8041/api/doc" -ForegroundColor White
Write-Host "  Verifier: http://34.180.8.75:8051/api/doc" -ForegroundColor White
Write-Host ""

Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "  1. Test BBS+ credentials in Swagger UI" -ForegroundColor White
Write-Host "  2. Create new connections between agents" -ForegroundColor White
Write-Host "  3. See UPGRADE-TO-BBS.md for testing guide" -ForegroundColor White
Write-Host ""
