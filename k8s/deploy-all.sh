#!/bin/bash
# =============================================================================
# TruSSINet - Complete Automated Deployment Script
# =============================================================================
# This script deploys the entire TruSSINet infrastructure automatically
# No manual kubectl apply commands needed!
#
# Usage: bash deploy-all.sh [up|down|restart|status]
# =============================================================================

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
NAMESPACE="trussinet"
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
MANIFESTS_DIR="${PROJECT_DIR}/gke-manifests"

# =============================================================================
# Helper Functions
# =============================================================================

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

wait_for_pod() {
    local label=$1
    local timeout=${2:-300}  # Default 5 minutes
    local namespace=${3:-$NAMESPACE}

    log_info "Waiting for pod with label $label to be ready..."
    kubectl wait --for=condition=ready pod \
        -l "$label" \
        -n "$namespace" \
        --timeout="${timeout}s" 2>/dev/null || true
}

wait_for_deployment() {
    local name=$1
    local namespace=${2:-$NAMESPACE}

    log_info "Waiting for deployment $name to be ready..."
    kubectl wait --for=condition=available deployment/$name \
        -n "$namespace" \
        --timeout=300s 2>/dev/null || true
}

wait_for_statefulset() {
    local name=$1
    local namespace=${2:-$NAMESPACE}

    log_info "Waiting for statefulset $name to be ready..."
    kubectl rollout status statefulset/$name -n "$namespace" --timeout=300s || true
}

# =============================================================================
# Deployment Functions
# =============================================================================

deploy_namespace() {
    log_info "Step 1/12: Creating namespace..."
    kubectl apply -f "${MANIFESTS_DIR}/01-namespace/namespace.yaml"
    log_success "Namespace created"
}

deploy_secrets() {
    log_info "Step 2/12: Creating secrets..."
    kubectl apply -f "${MANIFESTS_DIR}/01-secrets/01-secrets.yaml"
    log_success "Secrets created"
}

deploy_storage() {
    log_info "Step 3/12: Creating persistent volumes..."
    kubectl apply -f "${MANIFESTS_DIR}/03-storage/"
    log_success "Storage created"
}

deploy_configmaps() {
    log_info "Step 4/12: Creating ConfigMaps..."
    kubectl apply -f "${MANIFESTS_DIR}/04-configmap/"
    log_success "ConfigMaps created"
}

deploy_postgres() {
    log_info "Step 5/12: Deploying PostgreSQL..."
    kubectl apply -f "${MANIFESTS_DIR}/05-postgres/postgres-statefulset.yaml"
    kubectl apply -f "${MANIFESTS_DIR}/05-postgres/postgres-service.yaml"

    log_info "Waiting for PostgreSQL to be ready (this may take 1-2 minutes)..."
    wait_for_statefulset "postgres" "$NAMESPACE"
    sleep 10  # Additional wait for PostgreSQL to fully initialize
    log_success "PostgreSQL deployed and ready"
}

deploy_blockchain() {
    log_info "Step 6/12: Deploying Indy Blockchain (4 nodes)..."

    # Deploy all 4 nodes
    kubectl apply -f "${MANIFESTS_DIR}/06-blockchain/indy-node1-statefulset.yaml"
    kubectl apply -f "${MANIFESTS_DIR}/06-blockchain/indy-node2-statefulset.yaml"
    kubectl apply -f "${MANIFESTS_DIR}/06-blockchain/indy-node3-statefulset.yaml"
    kubectl apply -f "${MANIFESTS_DIR}/06-blockchain/indy-node4-statefulset.yaml"

    # Deploy services
    kubectl apply -f "${MANIFESTS_DIR}/06-blockchain/indy-node1-service.yaml"
    kubectl apply -f "${MANIFESTS_DIR}/06-blockchain/indy-node2-service.yaml"
    kubectl apply -f "${MANIFESTS_DIR}/06-blockchain/indy-node3-service.yaml"
    kubectl apply -f "${MANIFESTS_DIR}/06-blockchain/indy-node4-service.yaml"

    log_info "Waiting for blockchain nodes to be ready (this may take 2-3 minutes)..."
    wait_for_statefulset "indy-node1" "$NAMESPACE"
    wait_for_statefulset "indy-node2" "$NAMESPACE"
    wait_for_statefulset "indy-node3" "$NAMESPACE"
    wait_for_statefulset "indy-node4" "$NAMESPACE"

    log_success "Blockchain nodes deployed and ready"
}

deploy_indy_cli() {
    log_info "Step 7/12: Deploying Indy CLI..."
    kubectl apply -f "${MANIFESTS_DIR}/07-indy-cli/"
    wait_for_deployment "indy-cli" "$NAMESPACE"
    log_success "Indy CLI deployed"
}

deploy_agents() {
    log_info "Step 8/12: Deploying ACA-Py Agents..."

    # Deploy Issuer
    log_info "Deploying Issuer Agent..."
    kubectl apply -f "${MANIFESTS_DIR}/04-agents/issuer-agent/"

    # Deploy Holder
    log_info "Deploying Holder Agent..."
    kubectl apply -f "${MANIFESTS_DIR}/04-agents/holder-agent/"

    # Deploy Verifier
    log_info "Deploying Verifier Agent..."
    kubectl apply -f "${MANIFESTS_DIR}/04-agents/verifier-agent/"

    log_info "Waiting for agents to be ready (this may take 2-3 minutes)..."
    wait_for_deployment "issuer-agent" "$NAMESPACE"
    wait_for_deployment "holder-agent" "$NAMESPACE"
    wait_for_deployment "verifier-agent" "$NAMESPACE"

    log_success "All agents deployed and ready"
}

deploy_pgadmin() {
    log_info "Step 9/12: Deploying pgAdmin..."
    kubectl apply -f "${MANIFESTS_DIR}/02-infrastructure/pgadmin/"
    wait_for_deployment "pgadmin" "$NAMESPACE"
    log_success "pgAdmin deployed"
}

deploy_ledger_explorer() {
    log_info "Step 10/12: Deploying Ledger Explorer..."
    kubectl apply -f "${MANIFESTS_DIR}/08-ledger-explorer/"
    wait_for_deployment "ledger-explorer" "$NAMESPACE"
    log_success "Ledger Explorer deployed"
}

deploy_ingress() {
    log_info "Step 11/12: Deploying Ingress and SSL certificates..."

    # Check if nginx-ingress is installed
    if ! kubectl get namespace ingress-nginx &>/dev/null; then
        log_info "Installing nginx-ingress controller..."
        kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.10.0/deploy/static/provider/cloud/deploy.yaml

        log_info "Waiting for nginx-ingress to be ready..."
        kubectl wait --namespace ingress-nginx \
            --for=condition=ready pod \
            --selector=app.kubernetes.io/component=controller \
            --timeout=300s
    fi

    # Check if cert-manager is installed
    if ! kubectl get namespace cert-manager &>/dev/null; then
        log_info "Installing cert-manager..."
        kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.14.0/cert-manager.yaml

        log_info "Waiting for cert-manager to be ready..."
        sleep 15
        kubectl wait --namespace cert-manager \
            --for=condition=ready pod \
            --selector=app.kubernetes.io/instance=cert-manager \
            --timeout=300s
    fi

    # Deploy Let's Encrypt issuer
    kubectl apply -f "${MANIFESTS_DIR}/09-ingress/letsencrypt-issuer.yaml"

    # Deploy Ingress
    kubectl apply -f "${MANIFESTS_DIR}/09-ingress/ingress.yaml"

    log_success "Ingress and SSL certificates deployed"
}

register_trustee() {
    log_info "Step 12/12: Registering Trustee on ledger..."

    # Get indy-cli pod name
    POD=$(kubectl get pod -n "$NAMESPACE" -l app=indy-cli -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)

    if [[ -z "$POD" ]]; then
        log_error "Indy CLI pod not found"
        return 1
    fi

    # Create trustee DIDs file in pod
    kubectl exec -n "$NAMESPACE" "$POD" -- bash -c 'cat > /tmp/trustee_dids.json << EOF
{
  "version": 1,
  "dids": [
    {
      "did": "GrE28d37gFqLshqw2YKPCY5g4X362kgaQ7FUYPpSAFJL",
      "seed": "000000000000000000000000000node1",
      "verkey": "CYM1dgJMTcrk27xs3fRzwjUDBviMnKapuwYuRnWai7jU"
    }
  ]
}
EOF'

    # Register trustee
    kubectl exec -i -n "$NAMESPACE" "$POD" -- indy-cli <<'EOF'
pool connect mycustompool
wallet open mywallet key=123
did import /tmp/trustee_dids.json
did use GrE28d37gFqLshqw2YKPCY5g4X362kgaQ7FUYPpSAFJL
ledger nym did=GrE28d37gFqLshqw2YKPCY5g4X362kgaQ7FUYPpSAFJL verkey=CYM1dgJMTcrk27xs3fRzwjUDBviMnKapuwYuRnWai7jU role=TRUSTEE
exit
EOF

    log_success "Trustee registered successfully"
}

# =============================================================================
# Main Deployment Function
# =============================================================================

deploy_all() {
    log_info "=============================================="
    log_info "TruSSINet - Automated Deployment Starting"
    log_info "=============================================="
    echo ""

    START_TIME=$(date +%s)

    # Deploy in order
    deploy_namespace
    deploy_secrets
    deploy_storage
    deploy_configmaps
    deploy_postgres
    deploy_blockchain
    deploy_indy_cli
    deploy_agents
    deploy_pgadmin
    deploy_ledger_explorer
    deploy_ingress

    # Wait a bit for blockchain to sync
    log_info "Waiting 30 seconds for blockchain to sync..."
    sleep 30

    register_trustee

    END_TIME=$(date +%s)
    DURATION=$((END_TIME - START_TIME))

    echo ""
    log_success "=============================================="
    log_success "Deployment Complete! (${DURATION}s)"
    log_success "=============================================="
    echo ""

    show_status
}

# =============================================================================
# Teardown Function
# =============================================================================

teardown_all() {
    log_warning "=============================================="
    log_warning "Tearing Down TruSSINet Infrastructure"
    log_warning "=============================================="
    echo ""

    read -p "Are you sure you want to delete everything? (yes/no): " -r
    if [[ ! $REPLY =~ ^yes$ ]]; then
        log_info "Teardown cancelled"
        exit 0
    fi

    log_info "Deleting all resources..."

    # Delete in reverse order
    kubectl delete -f "${MANIFESTS_DIR}/09-ingress/" --ignore-not-found=true
    kubectl delete -f "${MANIFESTS_DIR}/08-ledger-explorer/" --ignore-not-found=true
    kubectl delete -f "${MANIFESTS_DIR}/02-infrastructure/pgadmin/" --ignore-not-found=true
    kubectl delete -f "${MANIFESTS_DIR}/04-agents/" --recursive --ignore-not-found=true
    kubectl delete -f "${MANIFESTS_DIR}/07-indy-cli/" --ignore-not-found=true
    kubectl delete -f "${MANIFESTS_DIR}/06-blockchain/" --ignore-not-found=true
    kubectl delete -f "${MANIFESTS_DIR}/05-postgres/" --ignore-not-found=true
    kubectl delete -f "${MANIFESTS_DIR}/04-configmap/" --ignore-not-found=true
    kubectl delete -f "${MANIFESTS_DIR}/03-storage/" --ignore-not-found=true
    kubectl delete -f "${MANIFESTS_DIR}/01-secrets/" --ignore-not-found=true

    # Delete PVCs
    kubectl delete pvc --all -n "$NAMESPACE" --ignore-not-found=true

    # Delete namespace (this will delete everything)
    kubectl delete namespace "$NAMESPACE" --ignore-not-found=true

    log_success "Teardown complete"
}

# =============================================================================
# Status Function
# =============================================================================

show_status() {
    log_info "=============================================="
    log_info "TruSSINet Infrastructure Status"
    log_info "=============================================="
    echo ""

    log_info "Pods:"
    kubectl get pods -n "$NAMESPACE"
    echo ""

    log_info "Services:"
    kubectl get svc -n "$NAMESPACE"
    echo ""

    log_info "Ingress:"
    kubectl get ingress -n "$NAMESPACE"
    echo ""

    log_info "Access URLs:"
    echo "  Issuer:   https://issuer.truscholar.io/api/doc"
    echo "  Holder:   https://holder.truscholar.io/api/doc"
    echo "  Verifier: https://verifier.truscholar.io/api/doc"
    echo "  Explorer: https://explorer.truscholar.io"
    echo "  pgAdmin:  https://pgadmin.truscholar.io"
    echo ""
}

# =============================================================================
# Restart Function
# =============================================================================

restart_all() {
    log_info "Restarting all deployments..."

    kubectl rollout restart deployment -n "$NAMESPACE" issuer-agent
    kubectl rollout restart deployment -n "$NAMESPACE" holder-agent
    kubectl rollout restart deployment -n "$NAMESPACE" verifier-agent
    kubectl rollout restart deployment -n "$NAMESPACE" pgadmin
    kubectl rollout restart deployment -n "$NAMESPACE" ledger-explorer
    kubectl rollout restart deployment -n "$NAMESPACE" indy-cli

    kubectl rollout restart statefulset -n "$NAMESPACE" postgres
    kubectl rollout restart statefulset -n "$NAMESPACE" indy-node1
    kubectl rollout restart statefulset -n "$NAMESPACE" indy-node2
    kubectl rollout restart statefulset -n "$NAMESPACE" indy-node3
    kubectl rollout restart statefulset -n "$NAMESPACE" indy-node4

    log_success "All deployments restarted"
}

# =============================================================================
# Main Script
# =============================================================================

case "${1:-up}" in
    up|deploy)
        deploy_all
        ;;
    down|delete|teardown)
        teardown_all
        ;;
    restart)
        restart_all
        ;;
    status)
        show_status
        ;;
    *)
        echo "Usage: $0 {up|down|restart|status}"
        echo ""
        echo "Commands:"
        echo "  up       - Deploy entire infrastructure (default)"
        echo "  down     - Teardown entire infrastructure"
        echo "  restart  - Restart all services"
        echo "  status   - Show current status"
        exit 1
        ;;
esac
