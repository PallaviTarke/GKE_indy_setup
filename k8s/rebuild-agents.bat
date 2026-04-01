@echo off
REM Quick rebuild script for ACA-Py agents with BBS+ fix (Windows)

echo ==================================
echo Rebuilding ACA-Py Agents with BBS+ Fix
echo ==================================

cd /d "%~dp0"

echo.
echo [1/3] Building Issuer Agent...
docker build -t issuer-agent:latest ^
  -f agents/aca-py/issuer/Dockerfile ^
  agents/aca-py/issuer/

if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Issuer build failed
    exit /b 1
)

echo.
echo [2/3] Building Holder Agent...
docker build -t holder-agent:latest ^
  -f agents/aca-py/holder/Dockerfile ^
  agents/aca-py/holder/

if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Holder build failed
    exit /b 1
)

echo.
echo [3/3] Building Verifier Agent...
docker build -t verifier-agent:latest ^
  -f agents/aca-py/verifier/Dockerfile ^
  agents/aca-py/verifier/

if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Verifier build failed
    exit /b 1
)

echo.
echo ✅ All images built successfully!
echo.
echo Next steps:
echo 1. For local Kubernetes: kubectl delete pods -n trussinet -l "app in (issuer-agent,holder-agent,verifier-agent)"
echo 2. For GKE: See REBUILD_AND_DEPLOY_GKE.md for pushing to GCR
echo.
pause
