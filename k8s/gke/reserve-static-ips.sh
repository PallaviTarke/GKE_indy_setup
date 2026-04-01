#!/bin/bash
# =============================================================================
# TruSSINet - Reserve Static External IPs for Indy Nodes in GKE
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

REGION=${REGION:-us-central1}

echo ""
echo -e "${BLUE}============================================================${NC}"
echo -e "${BLUE}  Reserve Static IPs for TruSSINet Indy Nodes${NC}"
echo -e "${BLUE}============================================================${NC}"
echo ""
echo "Project: $PROJECT_ID"
echo "Region: $REGION"
echo ""

# =============================================================================
# Reserve Static IPs for Indy Nodes
# =============================================================================

log_info "Reserving static external IPs for Indy validator nodes..."
echo ""

# Reserve IPs for each Indy node
for i in 1 2 3 4; do
    IP_NAME="trussinet-indy-node${i}-ip"

    log_info "Reserving IP for node${i}: $IP_NAME"

    # Check if already exists
    if gcloud compute addresses describe $IP_NAME --region=$REGION &>/dev/null; then
        log_warn "IP $IP_NAME already exists, skipping"
        RESERVED_IP=$(gcloud compute addresses describe $IP_NAME --region=$REGION --format='value(address)')
        echo "  → Existing IP: $RESERVED_IP"
    else
        gcloud compute addresses create $IP_NAME \
            --region=$REGION \
            --project=$PROJECT_ID

        RESERVED_IP=$(gcloud compute addresses describe $IP_NAME --region=$REGION --format='value(address)')
        log_ok "Reserved IP for node${i}: $RESERVED_IP"
    fi

    # Store in variable for later use
    eval "NODE${i}_IP=$RESERVED_IP"
    echo ""
done

# =============================================================================
# Summary
# =============================================================================

echo -e "${BLUE}============================================================${NC}"
echo -e "${BLUE}  Reserved Static IPs${NC}"
echo -e "${BLUE}============================================================${NC}"
echo ""
echo "Indy Node 1: $NODE1_IP"
echo "Indy Node 2: $NODE2_IP"
echo "Indy Node 3: $NODE3_IP"
echo "Indy Node 4: $NODE4_IP"
echo ""

# Save to file for later use
cat > .reserved-ips.env << EOF
# TruSSINet Reserved Static IPs
# Generated: $(date)
NODE1_IP=$NODE1_IP
NODE2_IP=$NODE2_IP
NODE3_IP=$NODE3_IP
NODE4_IP=$NODE4_IP
EOF

log_ok "IP addresses saved to .reserved-ips.env"
echo ""

# =============================================================================
# Cost Information
# =============================================================================

echo -e "${YELLOW}============================================================${NC}"
echo -e "${YELLOW}  Cost Information${NC}"
echo -e "${YELLOW}============================================================${NC}"
echo ""
echo "Static IP Cost: \$0.01/hour per IP"
echo "Total for 4 IPs: \$0.04/hour (~\$28.80/month)"
echo ""
echo "To avoid charges, delete when not in use:"
echo "  bash gke/delete-static-ips.sh"
echo ""

# =============================================================================
# Next Steps
# =============================================================================

echo -e "${BLUE}============================================================${NC}"
echo -e "${BLUE}  Next Steps${NC}"
echo -e "${BLUE}============================================================${NC}"
echo ""
echo "1. Update Indy node services to use these IPs:"
echo "   bash gke/update-node-services-static-ip.sh"
echo ""
echo "2. Regenerate genesis files with static IPs:"
echo "   bash gke/regenerate-genesis-static-ip.sh"
echo ""
echo "3. Deploy to GKE:"
echo "   bash gke/deploy-gke.sh"
echo ""
