#!/bin/bash
# =============================================================================
# TruSSINet - Regenerate Genesis Files for GKE
# This creates new genesis files with GKE service DNS names instead of IPs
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
GENESIS_DIR=".genesis-gke"

log_info "Regenerating genesis files for GKE deployment..."
echo ""

# =============================================================================
# Create genesis directory
# =============================================================================

mkdir -p $GENESIS_DIR

log_info "Genesis files will be created in: $GENESIS_DIR/"
echo ""

# =============================================================================
# Wait for Indy nodes to be deployed
# =============================================================================

log_info "Checking if Indy nodes are deployed..."

for NODE in node1 node2 node3 node4; do
    if ! kubectl get svc indy-${NODE} -n $NAMESPACE &>/dev/null; then
        log_warn "Service indy-${NODE} not found in namespace $NAMESPACE"
        log_warn "Please deploy Indy nodes first: kubectl apply -f gke-manifests/04-indy-nodes/"
        log_warn "Then run this script again"
        exit 1
    fi
done

log_ok "All Indy node services found"
echo ""

# =============================================================================
# Get Indy node IPs/DNS
# =============================================================================

log_info "Getting Indy node addresses..."
echo ""

# In GKE, we'll use service DNS names which are stable
NODE1_HOST="indy-node1.${NAMESPACE}.svc.cluster.local"
NODE2_HOST="indy-node2.${NAMESPACE}.svc.cluster.local"
NODE3_HOST="indy-node3.${NAMESPACE}.svc.cluster.local"
NODE4_HOST="indy-node4.${NAMESPACE}.svc.cluster.local"

# For client connections, we need cluster IPs
NODE1_IP=$(kubectl get svc indy-node1 -n $NAMESPACE -o jsonpath='{.spec.clusterIP}')
NODE2_IP=$(kubectl get svc indy-node2 -n $NAMESPACE -o jsonpath='{.spec.clusterIP}')
NODE3_IP=$(kubectl get svc indy-node3 -n $NAMESPACE -o jsonpath='{.spec.clusterIP}')
NODE4_IP=$(kubectl get svc indy-node4 -n $NAMESPACE -o jsonpath='{.spec.clusterIP}')

log_info "Node IPs:"
echo "  node1: $NODE1_IP"
echo "  node2: $NODE2_IP"
echo "  node3: $NODE3_IP"
echo "  node4: $NODE4_IP"
echo ""

# =============================================================================
# Generate Pool Transactions Genesis
# =============================================================================

log_info "Generating pool_transactions_genesis..."

cat > $GENESIS_DIR/pool_transactions_genesis << EOF
{"reqSignature":{},"txn":{"data":{"data":{"alias":"node1","blskey":"2fxWL6bQujjXexiaL3NW4dK1SkmkyFtX4Bf98Ug6nWVz9pdpGwE45bzpNxnEg828XsJowKNyHcSDLPC6heHZqzUAAqUyR58Z8jAkxm1yzpJfEayv79pTD5WGfA1vogEvqc7yJJG735gH6BPusZMHc9qR3x3rhBLBK7FupxobPbqppmL","blskey_pop":"RLRqxNDpRHrvXA96oAK3eouHQJxqnL2ATYinMo1McDAW9hs7DygnoaSaxVEqE4LsxhigvQmErZzuje9BxKD18LR1KR2cMv17muRqdSJS83EYvAaoMZVi1nFzQcRc8z9tQP7heyZaztSZ8HPHhfXaVzsMUerHtxBPFiL13hZ588qhqq","client_ip":"${NODE1_IP}","client_port":9801,"node_ip":"${NODE1_IP}","node_port":9701,"services":["VALIDATOR"]},"dest":"CYM1dgJMTcrk27xs3fRzwjUDBviMnKapuwYuRnWai7jU"},"metadata":{"from":"GrE28d37gFqLshqw2YKPCY5g4X362kgaQ7FUYPpSAFJL","reqId":1763616046000001,"seqNo":1,"txnTime":1763616046},"protocolVersion":2,"type":"0"},"txnMetadata":{"seqNo":1,"txnTime":1763616046},"ver":"1"}
{"reqSignature":{},"txn":{"data":{"data":{"alias":"node2","blskey":"Dh5h6hs1s1sFTfDS6BTATM8Q6vf2WgodNq1HS2H3KbVrBWH6PSw1sUge87q5VGpmpZgMKBQGRzN8D1AW7mExjpo1tgr11NZFF3vnbAhy4H3au4YAKFHV6pGG8KAUmtyeKSKM9mtxJaqEj61AYdkziTdzEbuLZ2c9PL5jcHc73KgJzR","blskey_pop":"QvVvQ6gUTnfHzvauF5khzF7Dqub26WyASGnNekLeWTe5jw2RAtono8NRi4gjpv88iwjSTt2KWPzk1GBiaQJi3z1BvbZBoBGpWzHhzXFhHZP2pcrYsygMCFGLMpmguPgTTuYkc2sAstZLfcWESFenNWvPAA5fvAUASvkBWbC85tUJo9","client_ip":"${NODE2_IP}","client_port":9802,"node_ip":"${NODE2_IP}","node_port":9702,"services":["VALIDATOR"]},"dest":"4ansvjsH1Lp2Fb7FfkGT24isLqAzPaxXFfgYaK9czEmf"},"metadata":{"from":"F2FuR4ugHuNY6bekHUUGkqWLzybzVj5UhDE6SDoqHkiJ","reqId":1763616046000002,"seqNo":2,"txnTime":1763616046},"protocolVersion":2,"type":"0"},"txnMetadata":{"seqNo":2,"txnTime":1763616046},"ver":"1"}
{"reqSignature":{},"txn":{"data":{"data":{"alias":"node3","blskey":"32RoJ9uG1eTQxkLHidADo3PAX5AwFGsg1otbDz6b19jv25xQkP9FjzwHPvVpNfhJpeABPS5mKWHkELHVhcDj3rYvGXdAUrX85i2KpEBk54dTEtYhuhMcM2LiCYrEMzFujzmqo9fTUjWt3ABCUH3wxXs7cbrQt1V8bzGXdCGiHDJuFCN","blskey_pop":"QuiJ71Ye2MMCkf6hJJwt8qiDkxKpqcLjuwynKdB4phdCytrJr36zUqDnrAYAykB4s3GuJzXM3Trk8y4geydYBJjEDk6ueSPfzfzJnAU5pQiDbBnVaZvakgDD16CWhSVJ9Hf8DTFPadH3CYfUqhoqBQZzHSyJjBzpfsTXJVFwDiDrMd","client_ip":"${NODE3_IP}","client_port":9803,"node_ip":"${NODE3_IP}","node_port":9703,"services":["VALIDATOR"]},"dest":"9XtbY2e8cH28duWWfEDMTHoXQw2A6RgmYyywxTQqeb2L"},"metadata":{"from":"7gFXqgCfzWxRgi1PxgmYNzKp4A3GgzyrycMeDEVdmY9c","reqId":1763616046000003,"seqNo":3,"txnTime":1763616046},"protocolVersion":2,"type":"0"},"txnMetadata":{"seqNo":3,"txnTime":1763616046},"ver":"1"}
{"reqSignature":{},"txn":{"data":{"data":{"alias":"node4","blskey":"zfJQZpDzhj4EHUF4WmqmjNJnFoXXF4cvYL9uNE6Xd664k2CYftC55pdVSZyScpdX5LQkCbTuDEf1NoJW25BjeqSKbeRe3u4DWe9kqoJiTaMdCksdCtgCC2Pesxmeyo2Sg86hWrGwizqRLkitJS9ZeQ2z29TYEAGHPFns1A2G423FL7","blskey_pop":"Qpa2P4wonyTjqqbgTfgvBG9VChps236v25CRSVfNEYsXYtZVh3ahR1P6D1hpFjVdUyR8yJikoWGLUbBCqXZVX9yaRRBNSdEYEDW4PN6eD7UcapyEPPTLY2JBhvHZPSzmhrNAZJsTk6zDCFsyathGsBDLHE96oT9i2RdEsvvttGdCWs","client_ip":"${NODE4_IP}","client_port":9804,"node_ip":"${NODE4_IP}","node_port":9704,"services":["VALIDATOR"]},"dest":"EdeyMxJA73kQytqLhec53c3Pk53Dqvtk8nyzcYbaqF2u"},"metadata":{"from":"8jVQLoWKSPDi5vSUjcsgNoWQrtDQQdUPkZ9ExNmqCLNJ","reqId":1763616046000004,"seqNo":4,"txnTime":1763616046},"protocolVersion":2,"type":"0"},"txnMetadata":{"seqNo":4,"txnTime":1763616046},"ver":"1"}
EOF

log_ok "pool_transactions_genesis created"
echo ""

# =============================================================================
# Copy domain genesis (trustee DIDs don't change)
# =============================================================================

log_info "Copying domain_transactions_genesis and trustee_dids.json..."

cp ../.genesis-k8s/domain_transactions_genesis $GENESIS_DIR/
cp ../.genesis-k8s/trustee_dids.json $GENESIS_DIR/

log_ok "Domain genesis files copied"
echo ""

# =============================================================================
# Create ConfigMap
# =============================================================================

log_info "Creating genesis-files ConfigMap in Kubernetes..."

kubectl create namespace $NAMESPACE --dry-run=client -o yaml | kubectl apply -f -

kubectl create configmap genesis-files \
  --from-file=$GENESIS_DIR/pool_transactions_genesis \
  --from-file=$GENESIS_DIR/domain_transactions_genesis \
  -n $NAMESPACE \
  --dry-run=client -o yaml | kubectl apply -f -

log_ok "genesis-files ConfigMap created"
echo ""

# =============================================================================
# Summary
# =============================================================================

log_ok "Genesis files regenerated for GKE!"
echo ""
echo "Genesis files location: $GENESIS_DIR/"
echo "  • pool_transactions_genesis  (updated with GKE IPs)"
echo "  • domain_transactions_genesis"
echo "  • trustee_dids.json"
echo ""
echo "ConfigMap 'genesis-files' updated in namespace '$NAMESPACE'"
echo ""
echo "Next step: Deploy agents"
echo "  bash gke/deploy-gke.sh"
echo ""
