#!/bin/bash
# =============================================================================
# TruSSINet - Delete Reserved Static IPs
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

REGION=${REGION:-us-central1}

echo ""
echo -e "${YELLOW}============================================================${NC}"
echo -e "${YELLOW}  Delete Reserved Static IPs${NC}"
echo -e "${YELLOW}============================================================${NC}"
echo ""
echo "Project: $PROJECT_ID"
echo "Region: $REGION"
echo ""

# =============================================================================
# Warning
# =============================================================================

log_warn "This will delete all reserved static IPs for TruSSINet Indy nodes"
log_warn "You will stop being charged for these IPs (~\$28.80/month)"
echo ""
read -p "Are you sure you want to continue? (yes/no): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
    echo "Aborted."
    exit 0
fi

echo ""

# =============================================================================
# Delete Static IPs
# =============================================================================

log_info "Deleting reserved static IPs..."
echo ""

for i in 1 2 3 4; do
    IP_NAME="trussinet-indy-node${i}-ip"

    if gcloud compute addresses describe $IP_NAME --region=$REGION &>/dev/null; then
        IP_ADDR=$(gcloud compute addresses describe $IP_NAME --region=$REGION --format='value(address)')
        log_info "Deleting $IP_NAME ($IP_ADDR)..."

        gcloud compute addresses delete $IP_NAME \
            --region=$REGION \
            --quiet

        log_ok "Deleted $IP_NAME"
    else
        log_warn "$IP_NAME not found, skipping"
    fi
    echo ""
done

# =============================================================================
# Cleanup Files
# =============================================================================

if [ -f ".reserved-ips.env" ]; then
    rm .reserved-ips.env
    log_ok "Deleted .reserved-ips.env"
fi

echo ""
log_ok "All static IPs deleted successfully!"
echo ""
echo "You are no longer being charged for these IP addresses."
echo ""
