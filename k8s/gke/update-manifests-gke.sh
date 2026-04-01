#!/bin/bash
# =============================================================================
# TruSSINet - Update Manifests for GKE Deployment
# =============================================================================
set -e

# Colors
BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[INFO]${NC}    $1"; }
log_ok() { echo -e "${GREEN}[OK]${NC}      $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC}    $1"; }

# =============================================================================
# Configuration
# =============================================================================

if [ -z "$PROJECT_ID" ]; then
    PROJECT_ID=$(gcloud config get-value project 2>/dev/null)
    if [ -z "$PROJECT_ID" ]; then
        echo "ERROR: PROJECT_ID not set"
        exit 1
    fi
fi

GCR_HOST="gcr.io"
IMAGE_TAG=${IMAGE_TAG:-v1.0}
GKE_MANIFESTS_DIR="gke-manifests"

log_info "Creating GKE-specific manifests in $GKE_MANIFESTS_DIR/"
echo ""

# Create directory structure
mkdir -p $GKE_MANIFESTS_DIR/{02-configmaps,03-storage,04-indy-nodes,05-postgres,06-tails-server,07-agents,08-ledger-explorer,09-pgadmin,10-indy-cli}

# =============================================================================
# Copy and Update Agent Manifests
# =============================================================================

log_info "Updating agent deployments for GKE..."

for AGENT in issuer holder verifier; do
    # Copy deployment
    cp ../07-agents/${AGENT}-agent-deployment.yaml $GKE_MANIFESTS_DIR/07-agents/

    # Update image path and pull policy
    sed -i "s|image: ${AGENT}-agent|image: ${GCR_HOST}/${PROJECT_ID}/${AGENT}-agent:${IMAGE_TAG}|g" \
        $GKE_MANIFESTS_DIR/07-agents/${AGENT}-agent-deployment.yaml

    sed -i "s|imagePullPolicy: Never|imagePullPolicy: IfNotPresent|g" \
        $GKE_MANIFESTS_DIR/07-agents/${AGENT}-agent-deployment.yaml

    # Copy service and update to LoadBalancer
    cp ../07-agents/${AGENT}-agent-service.yaml $GKE_MANIFESTS_DIR/07-agents/

    sed -i "s|type: NodePort|type: LoadBalancer|g" \
        $GKE_MANIFESTS_DIR/07-agents/${AGENT}-agent-service.yaml

    # Remove nodePort specifications (not needed for LoadBalancer)
    sed -i "/nodePort:/d" $GKE_MANIFESTS_DIR/07-agents/${AGENT}-agent-service.yaml

    log_ok "${AGENT}-agent updated"
done
echo ""

# =============================================================================
# Update Tails Server
# =============================================================================

log_info "Updating tails-server for GKE..."

cp ../06-tails-server/tails-deployment.yaml $GKE_MANIFESTS_DIR/06-tails-server/
cp ../06-tails-server/tails-service.yaml $GKE_MANIFESTS_DIR/06-tails-server/

sed -i "s|image: local-tails-server|image: ${GCR_HOST}/${PROJECT_ID}/tails-server:${IMAGE_TAG}|g" \
    $GKE_MANIFESTS_DIR/06-tails-server/tails-deployment.yaml

sed -i "s|imagePullPolicy: Never|imagePullPolicy: IfNotPresent|g" \
    $GKE_MANIFESTS_DIR/06-tails-server/tails-deployment.yaml

sed -i "s|type: NodePort|type: LoadBalancer|g" \
    $GKE_MANIFESTS_DIR/06-tails-server/tails-service.yaml

sed -i "/nodePort:/d" $GKE_MANIFESTS_DIR/06-tails-server/tails-service.yaml

log_ok "tails-server updated"
echo ""

# =============================================================================
# Update Ledger Explorer
# =============================================================================

log_info "Updating ledger-explorer for GKE..."

cp ../08-ledger-explorer/explorer-deployment.yaml $GKE_MANIFESTS_DIR/08-ledger-explorer/
cp ../08-ledger-explorer/explorer-service.yaml $GKE_MANIFESTS_DIR/08-ledger-explorer/

sed -i "s|image: von-network-explorer|image: ${GCR_HOST}/${PROJECT_ID}/von-network-explorer:${IMAGE_TAG}|g" \
    $GKE_MANIFESTS_DIR/08-ledger-explorer/explorer-deployment.yaml

sed -i "s|imagePullPolicy: Never|imagePullPolicy: IfNotPresent|g" \
    $GKE_MANIFESTS_DIR/08-ledger-explorer/explorer-deployment.yaml

sed -i "s|type: NodePort|type: LoadBalancer|g" \
    $GKE_MANIFESTS_DIR/08-ledger-explorer/explorer-service.yaml

sed -i "/nodePort:/d" $GKE_MANIFESTS_DIR/08-ledger-explorer/explorer-service.yaml

log_ok "ledger-explorer updated"
echo ""

# =============================================================================
# Copy Other Manifests (No Changes Needed)
# =============================================================================

log_info "Copying remaining manifests..."

# Namespace
cp ../00-namespace.yaml $GKE_MANIFESTS_DIR/

# Secrets (will be created separately via kubectl)
cp ../01-secrets.yaml $GKE_MANIFESTS_DIR/

# ConfigMaps
cp -r ../02-configmaps/* $GKE_MANIFESTS_DIR/02-configmaps/

# Storage (GKE will use default storage class)
cp -r ../03-storage/* $GKE_MANIFESTS_DIR/03-storage/

# Indy nodes
cp -r ../04-indy-nodes/* $GKE_MANIFESTS_DIR/04-indy-nodes/

# PostgreSQL
cp -r ../05-postgres/* $GKE_MANIFESTS_DIR/05-postgres/
sed -i "s|type: NodePort|type: ClusterIP|g" $GKE_MANIFESTS_DIR/05-postgres/postgres-service.yaml
sed -i "/nodePort:/d" $GKE_MANIFESTS_DIR/05-postgres/postgres-service.yaml

# PgAdmin
cp -r ../09-pgadmin/* $GKE_MANIFESTS_DIR/09-pgadmin/
sed -i "s|type: NodePort|type: LoadBalancer|g" $GKE_MANIFESTS_DIR/09-pgadmin/pgadmin-service.yaml
sed -i "/nodePort:/d" $GKE_MANIFESTS_DIR/09-pgadmin/pgadmin-service.yaml

# Indy CLI
cp -r ../10-indy-cli/* $GKE_MANIFESTS_DIR/10-indy-cli/

log_ok "All manifests copied and updated"
echo ""

# =============================================================================
# Summary
# =============================================================================

log_ok "GKE manifests created in $GKE_MANIFESTS_DIR/"
echo ""
echo "Changes made:"
echo "  ✓ Updated all custom images to use GCR paths"
echo "  ✓ Changed imagePullPolicy from Never to IfNotPresent"
echo "  ✓ Changed services from NodePort to LoadBalancer"
echo "  ✓ Removed nodePort specifications"
echo ""
echo "Next steps:"
echo "  1. Review manifests in $GKE_MANIFESTS_DIR/"
echo "  2. Regenerate genesis files: bash gke/regenerate-genesis-gke.sh"
echo "  3. Deploy to GKE: bash gke/deploy-gke.sh"
echo ""
