#!/bin/bash
# =============================================================================
# TruSSINet - Build and Push Images to Google Container Registry
# =============================================================================
set -e

# Colors
BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO]${NC}    $1"; }
log_ok() { echo -e "${GREEN}[OK]${NC}      $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC}    $1"; }
log_error() { echo -e "${RED}[ERROR]${NC}   $1"; }

# =============================================================================
# Configuration
# =============================================================================

# Get GCP project ID
if [ -z "$PROJECT_ID" ]; then
    PROJECT_ID=$(gcloud config get-value project 2>/dev/null)
    if [ -z "$PROJECT_ID" ]; then
        log_error "PROJECT_ID not set. Run: export PROJECT_ID=your-project-id"
        exit 1
    fi
fi

REGION=${REGION:-us-central1}
GCR_HOST="gcr.io"
IMAGE_TAG=${IMAGE_TAG:-v1.0}

log_info "Project ID: $PROJECT_ID"
log_info "GCR Host: $GCR_HOST"
log_info "Image Tag: $IMAGE_TAG"
echo ""

# =============================================================================
# Configure Docker for GCR
# =============================================================================

log_info "Configuring Docker authentication for GCR..."
gcloud auth configure-docker $GCR_HOST --quiet
log_ok "Docker configured for GCR"
echo ""

# =============================================================================
# Build and Push ACA-Py Agent Images with BBS+ Support
# =============================================================================

log_info "Building ACA-Py agents with BBS+ support..."
cd .. || { log_error "Failed to navigate to project root"; exit 1; }

# Build and push each agent from custom Dockerfile
for AGENT in issuer holder verifier; do
    log_info "Building ${AGENT}-agent with BBS+ support..."

    # Build from Dockerfile
    docker build -t ${GCR_HOST}/${PROJECT_ID}/${AGENT}-agent:${IMAGE_TAG} \
        -t ${GCR_HOST}/${PROJECT_ID}/${AGENT}-agent:latest \
        -f agents/aca-py/${AGENT}/Dockerfile \
        agents/aca-py/${AGENT}/

    if [ $? -ne 0 ]; then
        log_error "Failed to build ${AGENT}-agent"
        exit 1
    fi

    # Push to GCR
    log_info "Pushing ${AGENT}-agent to GCR..."
    docker push ${GCR_HOST}/${PROJECT_ID}/${AGENT}-agent:${IMAGE_TAG}
    docker push ${GCR_HOST}/${PROJECT_ID}/${AGENT}-agent:latest

    log_ok "${AGENT}-agent built and pushed"
done

cd gke || exit 1
echo ""

# =============================================================================
# Build and Push Tails Server
# =============================================================================

log_info "Building tails-server image..."
cd ../images/indy-tails-server || { log_error "tails-server directory not found"; exit 1; }

docker build -t ${GCR_HOST}/${PROJECT_ID}/tails-server:${IMAGE_TAG} \
    -t ${GCR_HOST}/${PROJECT_ID}/tails-server:latest \
    -f docker/Dockerfile.tails-server .

docker push ${GCR_HOST}/${PROJECT_ID}/tails-server:${IMAGE_TAG}
docker push ${GCR_HOST}/${PROJECT_ID}/tails-server:latest

cd ../../k8s/gke
log_ok "tails-server image built and pushed"
echo ""

# =============================================================================
# Build and Push VON Network Explorer
# =============================================================================

log_info "Building von-network-explorer image..."
cd ../images/von-network || { log_warn "von-network directory not found, skipping"; cd ../../k8s/gke; }

if [ -f "Dockerfile" ]; then
    docker build -t ${GCR_HOST}/${PROJECT_ID}/von-network-explorer:${IMAGE_TAG} \
        -t ${GCR_HOST}/${PROJECT_ID}/von-network-explorer:latest \
        -f Dockerfile .

    docker push ${GCR_HOST}/${PROJECT_ID}/von-network-explorer:${IMAGE_TAG}
    docker push ${GCR_HOST}/${PROJECT_ID}/von-network-explorer:latest

    log_ok "von-network-explorer image built and pushed"
    cd ../../k8s/gke
else
    log_warn "Dockerfile not found, skipping von-network-explorer"
    cd ../../k8s/gke
fi
echo ""

# =============================================================================
# Summary
# =============================================================================

log_ok "All images successfully pushed to GCR!"
echo ""
echo "Images available at:"
echo "  ${GCR_HOST}/${PROJECT_ID}/issuer-agent:${IMAGE_TAG}"
echo "  ${GCR_HOST}/${PROJECT_ID}/holder-agent:${IMAGE_TAG}"
echo "  ${GCR_HOST}/${PROJECT_ID}/verifier-agent:${IMAGE_TAG}"
echo "  ${GCR_HOST}/${PROJECT_ID}/tails-server:${IMAGE_TAG}"
echo "  ${GCR_HOST}/${PROJECT_ID}/von-network-explorer:${IMAGE_TAG}"
echo ""
echo "Next step: Update deployment manifests with these image paths"
echo "  Run: bash gke/update-manifests-gke.sh"
echo ""
