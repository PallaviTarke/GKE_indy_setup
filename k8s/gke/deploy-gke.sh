#!/bin/bash
# =============================================================================
# TruSSINet - GKE Deployment Script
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

NAMESPACE="trussinet"
MANIFESTS_DIR="gke-manifests"

# =============================================================================
# Check if GKE manifests exist
# =============================================================================

if [ ! -d "$MANIFESTS_DIR" ]; then
    echo "ERROR: $MANIFESTS_DIR directory not found"
    echo "Run: bash gke/update-manifests-gke.sh first"
    exit 1
fi

# =============================================================================
# Deployment
# =============================================================================

echo ""
echo -e "${BLUE}============================================================${NC}"
echo -e "${BLUE}  TruSSINet - GKE Deployment${NC}"
echo -e "${BLUE}============================================================${NC}"
echo ""

log_info "Deploying TruSSINet to GKE namespace: $NAMESPACE"
echo ""

# Namespace
log_info "Creating namespace..."
kubectl apply -f $MANIFESTS_DIR/00-namespace.yaml
echo ""

# ConfigMaps (genesis files should already be created)
log_info "Checking genesis-files ConfigMap..."
if ! kubectl get configmap genesis-files -n $NAMESPACE &>/dev/null; then
    log_warn "genesis-files ConfigMap not found!"
    log_warn "Run: bash gke/regenerate-genesis-gke.sh"
    exit 1
fi
log_ok "genesis-files ConfigMap exists"
echo ""

log_info "Applying additional ConfigMaps..."
kubectl apply -f $MANIFESTS_DIR/02-configmaps/
echo ""

# Storage
log_info "Creating PersistentVolumeClaims..."
kubectl apply -f $MANIFESTS_DIR/03-storage/
echo ""

# Indy Nodes
log_info "Deploying Indy validator nodes..."
kubectl apply -f $MANIFESTS_DIR/04-indy-nodes/
echo ""

# PostgreSQL
log_info "Deploying PostgreSQL..."
kubectl apply -f $MANIFESTS_DIR/05-postgres/
echo ""

# Tails Server
log_info "Deploying Tails Server..."
kubectl apply -f $MANIFESTS_DIR/06-tails-server/
echo ""

# Agents
log_info "Deploying ACA-Py agents..."
kubectl apply -f $MANIFESTS_DIR/07-agents/
echo ""

# Ledger Explorer
log_info "Deploying Ledger Explorer..."
kubectl apply -f $MANIFESTS_DIR/08-ledger-explorer/
echo ""

# PgAdmin
log_info "Deploying PgAdmin..."
kubectl apply -f $MANIFESTS_DIR/09-pgadmin/
echo ""

# Indy CLI
log_info "Deploying Indy CLI..."
kubectl apply -f $MANIFESTS_DIR/10-indy-cli/
echo ""

log_ok "All manifests applied"
echo ""

# =============================================================================
# Wait for Pods
# =============================================================================

log_info "Waiting for Indy nodes to be ready (this may take ~60s)..."
kubectl wait --for=condition=ready pod -l app=indy-node1 -n $NAMESPACE --timeout=120s || true
kubectl wait --for=condition=ready pod -l app=indy-node2 -n $NAMESPACE --timeout=120s || true
kubectl wait --for=condition=ready pod -l app=indy-node3 -n $NAMESPACE --timeout=120s || true
kubectl wait --for=condition=ready pod -l app=indy-node4 -n $NAMESPACE --timeout=120s || true
echo ""

log_info "Waiting for PostgreSQL..."
kubectl wait --for=condition=ready pod -l app=postgres -n $NAMESPACE --timeout=120s || true
echo ""

log_info "Waiting for Agents..."
kubectl wait --for=condition=ready pod -l app=issuer-agent -n $NAMESPACE --timeout=180s || true
kubectl wait --for=condition=ready pod -l app=holder-agent -n $NAMESPACE --timeout=180s || true
kubectl wait --for=condition=ready pod -l app=verifier-agent -n $NAMESPACE --timeout=180s || true
echo ""

# =============================================================================
# Get Service URLs
# =============================================================================

log_info "Retrieving service information..."
echo ""

sleep 10  # Wait for LoadBalancer IPs to be assigned

echo -e "${BLUE}============================================================${NC}"
echo -e "${BLUE}  TruSSINet Service URLs (GKE)${NC}"
echo -e "${BLUE}============================================================${NC}"
echo ""

# Get LoadBalancer IPs
ISSUER_IP=$(kubectl get svc issuer-agent -n $NAMESPACE -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "pending")
HOLDER_IP=$(kubectl get svc holder-agent -n $NAMESPACE -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "pending")
VERIFIER_IP=$(kubectl get svc verifier-agent -n $NAMESPACE -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "pending")
TAILS_IP=$(kubectl get svc tails-server -n $NAMESPACE -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "pending")
PGADMIN_IP=$(kubectl get svc pgadmin -n $NAMESPACE -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "pending")
EXPLORER_IP=$(kubectl get svc ledger-explorer -n $NAMESPACE -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "pending")

echo "  Issuer Admin API →  http://${ISSUER_IP}:8031"
echo "  Holder Admin API →  http://${HOLDER_IP}:8041"
echo "  Verifier Admin   →  http://${VERIFIER_IP}:8051"
echo "  Tails Server     →  http://${TAILS_IP}:6543"
echo "  PgAdmin          →  http://${PGADMIN_IP}"
echo "  Ledger Explorer  →  http://${EXPLORER_IP}:9000"
echo ""

if [ "$ISSUER_IP" = "pending" ]; then
    log_warn "LoadBalancer IPs are still being assigned"
    log_warn "Run this command in a few minutes to get the IPs:"
    echo "  kubectl get svc -n $NAMESPACE"
    echo ""
fi

echo "  Indy CLI:"
echo "    kubectl exec -it -n $NAMESPACE deploy/indy-cli -- bash"
echo ""

echo "  View all pods:"
echo "    kubectl get pods -n $NAMESPACE"
echo ""

echo "  View logs:"
echo "    kubectl logs -n $NAMESPACE -l app=issuer-agent --tail=50"
echo ""

log_ok "Deployment complete!"
echo ""
