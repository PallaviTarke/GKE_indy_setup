# =========================================================================
# TruSSINet - Upgrade to BBS+ Signatures (PowerShell)
# =========================================================================

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "TruSSINet - Upgrade to BBS+ Signatures" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Configuration
$GCP_PROJECT = "project-pallavi-tarke"
$IMAGE_TAG = "v2.0-bbs"
$GCR_REGISTRY = "gcr.io/$GCP_PROJECT"

# =========================================================================
# Step 1: Build and Push New Images
# =========================================================================

Write-Host "[Step 1/5] Building Docker images with BBS+ support..." -ForegroundColor Yellow
Write-Host ""

# Authenticate with GCR
Write-Host "Authenticating with Google Container Registry..." -ForegroundColor Cyan
gcloud auth configure-docker gcr.io --quiet

if ($LASTEXITCODE -ne 0) {
    Write-Host "Failed to configure Docker for GCR" -ForegroundColor Red
    exit 1
}

# Build Issuer Agent
Write-Host ""
Write-Host "Building Issuer Agent..." -ForegroundColor Cyan
docker build -t "${GCR_REGISTRY}/issuer-agent:${IMAGE_TAG}" `
    -t "${GCR_REGISTRY}/issuer-agent:latest" `
    -f agents/aca-py/issuer/Dockerfile `
    agents/aca-py/issuer/

if ($LASTEXITCODE -ne 0) {
    Write-Host "Failed to build issuer-agent" -ForegroundColor Red
    exit 1
}

Write-Host "Pushing Issuer Agent to GCR..." -ForegroundColor Cyan
docker push "${GCR_REGISTRY}/issuer-agent:${IMAGE_TAG}"
docker push "${GCR_REGISTRY}/issuer-agent:latest"

# Build Holder Agent
Write-Host ""
Write-Host "Building Holder Agent..." -ForegroundColor Cyan
docker build -t "${GCR_REGISTRY}/holder-agent:${IMAGE_TAG}" `
    -t "${GCR_REGISTRY}/holder-agent:latest" `
    -f agents/aca-py/holder/Dockerfile `
    agents/aca-py/holder/

if ($LASTEXITCODE -ne 0) {
    Write-Host "Failed to build holder-agent" -ForegroundColor Red
    exit 1
}

Write-Host "Pushing Holder Agent to GCR..." -ForegroundColor Cyan
docker push "${GCR_REGISTRY}/holder-agent:${IMAGE_TAG}"
docker push "${GCR_REGISTRY}/holder-agent:latest"

# Build Verifier Agent
Write-Host ""
Write-Host "Building Verifier Agent..." -ForegroundColor Cyan
docker build -t "${GCR_REGISTRY}/verifier-agent:${IMAGE_TAG}" `
    -t "${GCR_REGISTRY}/verifier-agent:latest" `
    -f agents/aca-py/verifier/Dockerfile `
    agents/aca-py/verifier/

if ($LASTEXITCODE -ne 0) {
    Write-Host "Failed to build verifier-agent" -ForegroundColor Red
    exit 1
}

Write-Host "Pushing Verifier Agent to GCR..." -ForegroundColor Cyan
docker push "${GCR_REGISTRY}/verifier-agent:${IMAGE_TAG}"
docker push "${GCR_REGISTRY}/verifier-agent:latest"

Write-Host ""
Write-Host "✓ All images built and pushed successfully!" -ForegroundColor Green

# =========================================================================
# Step 2: Verify Images in GCR
# =========================================================================

Write-Host ""
Write-Host "[Step 2/5] Verifying images in GCR..." -ForegroundColor Yellow
Write-Host ""

gcloud container images list-tags "${GCR_REGISTRY}/issuer-agent" --limit=3
gcloud container images list-tags "${GCR_REGISTRY}/holder-agent" --limit=3
gcloud container images list-tags "${GCR_REGISTRY}/verifier-agent" --limit=3

Write-Host ""
Write-Host "✓ Images verified in GCR" -ForegroundColor Green

# =========================================================================
# Step 3: Apply Updated Deployments
# =========================================================================

Write-Host ""
Write-Host "[Step 3/5] Applying updated deployments..." -ForegroundColor Yellow
Write-Host ""

Write-Host "Applying Issuer Agent deployment..." -ForegroundColor Cyan
kubectl apply -f gke-manifests/07-agents/issuer-deployment.yaml

Write-Host "Applying Holder Agent deployment..." -ForegroundColor Cyan
kubectl apply -f gke-manifests/07-agents/holder-deployment.yaml

Write-Host "Applying Verifier Agent deployment..." -ForegroundColor Cyan
kubectl apply -f gke-manifests/07-agents/verifier-deployment.yaml

Write-Host ""
Write-Host "✓ Deployments applied" -ForegroundColor Green

# =========================================================================
# Step 4: Wait for Pods to be Ready
# =========================================================================

Write-Host ""
Write-Host "[Step 4/5] Waiting for pods to be ready..." -ForegroundColor Yellow
Write-Host "This may take 2-3 minutes..." -ForegroundColor Gray
Write-Host ""

Start-Sleep -Seconds 30

# Check pod status
$maxAttempts = 20
$attempt = 0

while ($attempt -lt $maxAttempts) {
    Write-Host "Checking pod status (attempt $($attempt + 1)/$maxAttempts)..." -ForegroundColor Cyan

    kubectl get pods -n trussinet -l app=issuer-agent
    kubectl get pods -n trussinet -l app=holder-agent
    kubectl get pods -n trussinet -l app=verifier-agent

    # Check if all pods are running
    $issuerReady = kubectl get pods -n trussinet -l app=issuer-agent -o jsonpath='{.items[0].status.containerStatuses[0].ready}' 2>$null
    $holderReady = kubectl get pods -n trussinet -l app=holder-agent -o jsonpath='{.items[0].status.containerStatuses[0].ready}' 2>$null
    $verifierReady = kubectl get pods -n trussinet -l app=verifier-agent -o jsonpath='{.items[0].status.containerStatuses[0].ready}' 2>$null

    if ($issuerReady -eq "true" -and $holderReady -eq "true" -and $verifierReady -eq "true") {
        Write-Host ""
        Write-Host "✓ All pods are ready!" -ForegroundColor Green
        break
    }

    $attempt++
    Start-Sleep -Seconds 15
}

if ($attempt -eq $maxAttempts) {
    Write-Host ""
    Write-Host "Warning: Pods did not become ready within expected time" -ForegroundColor Yellow
    Write-Host "Check pod logs: kubectl logs -n trussinet -l app=issuer-agent" -ForegroundColor Yellow
}

# =========================================================================
# Step 5: Verify Agents are Working
# =========================================================================

Write-Host ""
Write-Host "[Step 5/5] Testing agent endpoints..." -ForegroundColor Yellow
Write-Host ""

Write-Host "Testing Issuer Agent..." -ForegroundColor Cyan
try {
    $issuerStatus = Invoke-RestMethod -Uri "http://34.180.33.241:8031/status" -Method Get -ErrorAction Stop
    Write-Host "  ✓ Issuer Agent: $($issuerStatus.version)" -ForegroundColor Green
} catch {
    Write-Host "  ✗ Issuer Agent: Not responding" -ForegroundColor Red
}

Write-Host "Testing Holder Agent..." -ForegroundColor Cyan
try {
    $holderStatus = Invoke-RestMethod -Uri "http://34.47.210.81:8041/status" -Method Get -ErrorAction Stop
    Write-Host "  ✓ Holder Agent: $($holderStatus.version)" -ForegroundColor Green
} catch {
    Write-Host "  ✗ Holder Agent: Not responding" -ForegroundColor Red
}

Write-Host "Testing Verifier Agent..." -ForegroundColor Cyan
try {
    $verifierStatus = Invoke-RestMethod -Uri "http://34.180.8.75:8051/status" -Method Get -ErrorAction Stop
    Write-Host "  ✓ Verifier Agent: $($verifierStatus.version)" -ForegroundColor Green
} catch {
    Write-Host "  ✗ Verifier Agent: Not responding" -ForegroundColor Red
}

# =========================================================================
# Summary
# =========================================================================

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Upgrade Complete!" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "Images deployed:" -ForegroundColor Yellow
Write-Host "  - ${GCR_REGISTRY}/issuer-agent:${IMAGE_TAG}" -ForegroundColor White
Write-Host "  - ${GCR_REGISTRY}/holder-agent:${IMAGE_TAG}" -ForegroundColor White
Write-Host "  - ${GCR_REGISTRY}/verifier-agent:${IMAGE_TAG}" -ForegroundColor White
Write-Host ""

Write-Host "Agent URLs (Swagger UI):" -ForegroundColor Yellow
Write-Host "  - Issuer:   http://34.180.33.241:8031/api/doc" -ForegroundColor White
Write-Host "  - Holder:   http://34.47.210.81:8041/api/doc" -ForegroundColor White
Write-Host "  - Verifier: http://34.180.8.75:8051/api/doc" -ForegroundColor White
Write-Host ""

Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "1. Test BBS+ credential creation in Swagger UI" -ForegroundColor White
Write-Host "2. Create new connections (old connections may not work)" -ForegroundColor White
Write-Host "3. See UPGRADE-TO-BBS.md for BBS+ testing guide" -ForegroundColor White
Write-Host ""

Write-Host "To verify images are running:" -ForegroundColor Yellow
Write-Host "  kubectl get pods -n trussinet -o wide" -ForegroundColor White
Write-Host ""
