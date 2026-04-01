@echo off
REM Complete deployment script for BBS+ fix to GKE
REM Project: project-pallavi-tarke
REM Cluster: indy-test

echo ========================================
echo BBS+ Fix Deployment to GKE
echo ========================================
echo.

REM Check if Docker is running
echo [1/6] Checking Docker...
docker ps >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Docker is not running!
    echo Please start Docker Desktop and try again.
    pause
    exit /b 1
)
echo ✓ Docker is running
echo.

REM Build images
echo [2/6] Building Docker images...
echo.
echo Building Issuer Agent...
docker build -t gcr.io/project-pallavi-tarke/issuer-agent:bbs-fixed -f agents/aca-py/issuer/Dockerfile agents/aca-py/issuer/
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Issuer build failed
    pause
    exit /b 1
)

echo.
echo Building Holder Agent...
docker build -t gcr.io/project-pallavi-tarke/holder-agent:bbs-fixed -f agents/aca-py/holder/Dockerfile agents/aca-py/holder/
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Holder build failed
    pause
    exit /b 1
)

echo.
echo Building Verifier Agent...
docker build -t gcr.io/project-pallavi-tarke/verifier-agent:bbs-fixed -f agents/aca-py/verifier/Dockerfile agents/aca-py/verifier/
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Verifier build failed
    pause
    exit /b 1
)

echo.
echo ✓ All images built successfully
echo.

REM Configure Docker for GCR
echo [3/6] Configuring Docker for Google Container Registry...
gcloud auth configure-docker --quiet
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Failed to configure Docker for GCR
    pause
    exit /b 1
)
echo ✓ Docker configured for GCR
echo.

REM Push images to GCR
echo [4/6] Pushing images to Google Container Registry...
echo This may take a few minutes...
echo.

echo Pushing Issuer...
docker push gcr.io/project-pallavi-tarke/issuer-agent:bbs-fixed
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Failed to push issuer image
    pause
    exit /b 1
)

echo.
echo Pushing Holder...
docker push gcr.io/project-pallavi-tarke/holder-agent:bbs-fixed
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Failed to push holder image
    pause
    exit /b 1
)

echo.
echo Pushing Verifier...
docker push gcr.io/project-pallavi-tarke/verifier-agent:bbs-fixed
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Failed to push verifier image
    pause
    exit /b 1
)

echo.
echo ✓ All images pushed to GCR
echo.

REM Deploy to GKE
echo [5/6] Deploying to GKE...
echo.

kubectl apply -f 07-agents/issuer-deployment.yaml
kubectl apply -f 07-agents/holder-deployment.yaml
kubectl apply -f 07-agents/verifier-deployment.yaml

echo.
echo Rolling out new deployments...
kubectl rollout restart deployment/issuer-agent -n trussinet
kubectl rollout restart deployment/holder-agent -n trussinet
kubectl rollout restart deployment/verifier-agent -n trussinet

echo.
echo ✓ Deployments updated
echo.

REM Wait for rollout
echo [6/6] Waiting for rollout to complete...
echo.

echo Waiting for Issuer...
kubectl rollout status deployment/issuer-agent -n trussinet --timeout=5m
if %ERRORLEVEL% NEQ 0 (
    echo WARNING: Issuer rollout timed out or failed
)

echo.
echo Waiting for Holder...
kubectl rollout status deployment/holder-agent -n trussinet --timeout=5m
if %ERRORLEVEL% NEQ 0 (
    echo WARNING: Holder rollout timed out or failed
)

echo.
echo Waiting for Verifier...
kubectl rollout status deployment/verifier-agent -n trussinet --timeout=5m
if %ERRORLEVEL% NEQ 0 (
    echo WARNING: Verifier rollout timed out or failed
)

echo.
echo ========================================
echo Deployment Complete!
echo ========================================
echo.

REM Show pod status
echo Current pod status:
kubectl get pods -n trussinet

echo.
echo ========================================
echo Verification Steps:
echo ========================================
echo.
echo 1. Check that all pods are Running (1/1):
echo    kubectl get pods -n trussinet
echo.
echo 2. Verify BBS+ package is installed:
echo    kubectl exec -n trussinet [holder-pod-name] -- pip list ^| grep -i bbs
echo.
echo 3. Test selective disclosure with limit_disclosure: required
echo.
echo See DEPLOY_TO_GKE_STEP_BY_STEP.md for testing instructions
echo.
pause
