#!/bin/bash
# =============================================================================
# TruSSINet - Update Indy Node Services to Use Static IPs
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
# Load Reserved IPs
# =============================================================================

if [ ! -f ".reserved-ips.env" ]; then
    log_error "Reserved IPs not found!"
    log_error "Run: bash gke/reserve-static-ips.sh first"
    exit 1
fi

source .reserved-ips.env

log_info "Using reserved static IPs:"
echo "  Node 1: $NODE1_IP"
echo "  Node 2: $NODE2_IP"
echo "  Node 3: $NODE3_IP"
echo "  Node 4: $NODE4_IP"
echo ""

# =============================================================================
# Create Updated Service Manifests with Static IPs
# =============================================================================

MANIFESTS_DIR="gke-manifests-static-ip"
mkdir -p $MANIFESTS_DIR/04-indy-nodes

log_info "Creating service manifests with static IPs..."
echo ""

# Create service manifests for each node with static IP annotations
for i in 1 2 3 4; do
    NODE_IP_VAR="NODE${i}_IP"
    NODE_IP=${!NODE_IP_VAR}

    log_info "Creating service for indy-node${i} with IP: $NODE_IP"

    cat > $MANIFESTS_DIR/04-indy-nodes/node${i}-service-static.yaml << EOF
# =============================================================================
# Indy Node ${i} Service - With Static External IP
# Static IP: $NODE_IP
# =============================================================================
apiVersion: v1
kind: Service
metadata:
  name: indy-node${i}
  namespace: trussinet
  labels:
    app: indy-node${i}
  annotations:
    # This annotation makes GKE use the reserved static IP
    # The IP name must match the reserved address name in GCP
    networking.gke.io/load-balancer-type: "External"
spec:
  type: LoadBalancer
  # Specify the static IP directly
  loadBalancerIP: $NODE_IP

  # Session affinity for stable connections
  sessionAffinity: ClientIP
  sessionAffinityConfig:
    clientIP:
      timeoutSeconds: 10800  # 3 hours

  selector:
    app: indy-node${i}

  ports:
    # Validator node-to-node communication
    - name: node
      protocol: TCP
      port: 970${i}
      targetPort: 970${i}

    # Client connections
    - name: client
      protocol: TCP
      port: 980${i}
      targetPort: 980${i}
EOF

    log_ok "Created service manifest for node${i}"
done

echo ""

# =============================================================================
# Copy Node StatefulSets (unchanged)
# =============================================================================

log_info "Copying node StatefulSet manifests..."
cp ../04-indy-nodes/node*-statefulset.yaml $MANIFESTS_DIR/04-indy-nodes/
log_ok "StatefulSet manifests copied"
echo ""

# =============================================================================
# Summary
# =============================================================================

log_ok "Service manifests with static IPs created in: $MANIFESTS_DIR/04-indy-nodes/"
echo ""
echo "Manifests created:"
for i in 1 2 3 4; do
    echo "  • node${i}-service-static.yaml (IP: $(eval echo \$NODE${i}_IP))"
done
echo ""

echo "Next steps:"
echo "  1. Regenerate genesis files with these IPs:"
echo "     bash gke/regenerate-genesis-static-ip.sh"
echo ""
echo "  2. Deploy the updated services:"
echo "     kubectl apply -f $MANIFESTS_DIR/04-indy-nodes/"
echo ""
