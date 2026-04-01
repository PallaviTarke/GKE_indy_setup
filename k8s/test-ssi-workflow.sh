#!/bin/bash
# =============================================================================
# TruSSINet - Test SSI Workflow
# Complete example: Schema → Credential Definition → Issue → Verify
# =============================================================================

set -e

ISSUER_URL="http://localhost:8031"
HOLDER_URL="http://localhost:8041"
VERIFIER_URL="http://localhost:8051"

# Get admin API keys from secrets
ISSUER_API_KEY="a3b7c9d2e4f6081234abcdef56789012"
HOLDER_API_KEY="MyVeryStrongJWTSecretKey1234567890"
VERIFIER_API_KEY="c3b7c9d2e4f6081234abcdef56789012"

echo "============================================================"
echo "  TruSSINet - SSI Workflow Test"
echo "============================================================"
echo ""

# Step 1: Check all agents are ready
echo "Step 1: Checking agent status..."
curl -s "$ISSUER_URL/status" | jq -r '.label' && echo "  ✓ Issuer ready"
curl -s "$HOLDER_URL/status" | jq -r '.label' && echo "  ✓ Holder ready"
curl -s "$VERIFIER_URL/status" | jq -r '.label' && echo "  ✓ Verifier ready"
echo ""

# Step 2: Get Issuer's public DID
echo "Step 2: Getting Issuer's public DID..."
ISSUER_DID=$(curl -s -X GET "$ISSUER_URL/wallet/did/public" \
  -H "X-API-KEY: $ISSUER_API_KEY" | jq -r '.result.did // empty')

if [ -z "$ISSUER_DID" ]; then
  echo "  Creating new public DID for Issuer..."
  ISSUER_DID=$(curl -s -X POST "$ISSUER_URL/wallet/did/create" \
    -H "X-API-KEY: $ISSUER_API_KEY" \
    -H "Content-Type: application/json" \
    -d '{"method": "sov"}' | jq -r '.result.did')
  echo "  Created DID: $ISSUER_DID"
else
  echo "  Using existing DID: $ISSUER_DID"
fi
echo ""

# Step 3: Create a Schema
echo "Step 3: Creating credential schema (University Degree)..."
SCHEMA_NAME="university-degree-$(date +%s)"
SCHEMA=$(curl -s -X POST "$ISSUER_URL/schemas" \
  -H "X-API-KEY: $ISSUER_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "schema_name": "'"$SCHEMA_NAME"'",
    "schema_version": "1.0",
    "attributes": ["name", "degree", "university", "graduation_year"]
  }')

SCHEMA_ID=$(echo "$SCHEMA" | jq -r '.schema_id // .sent.schema_id // empty')
if [ -z "$SCHEMA_ID" ]; then
  echo "  ✗ Schema creation failed:"
  echo "$SCHEMA" | jq '.'
  exit 1
fi
echo "  ✓ Schema created: $SCHEMA_ID"
echo ""

# Step 4: Create Credential Definition
echo "Step 4: Creating credential definition..."
sleep 2  # Wait for schema to propagate
CRED_DEF=$(curl -s -X POST "$ISSUER_URL/credential-definitions" \
  -H "X-API-KEY: $ISSUER_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "schema_id": "'"$SCHEMA_ID"'",
    "tag": "default",
    "support_revocation": false
  }')

CRED_DEF_ID=$(echo "$CRED_DEF" | jq -r '.credential_definition_id // .sent.credential_definition_id // empty')
if [ -z "$CRED_DEF_ID" ]; then
  echo "  ✗ Credential definition creation failed:"
  echo "$CRED_DEF" | jq '.'
  exit 1
fi
echo "  ✓ Credential definition created: $CRED_DEF_ID"
echo ""

echo "============================================================"
echo "  Setup Complete!"
echo "============================================================"
echo ""
echo "Next steps:"
echo "  1. Establish connection between Issuer and Holder"
echo "  2. Issue credential to Holder"
echo "  3. Request proof from Holder (via Verifier)"
echo ""
echo "Schema ID: $SCHEMA_ID"
echo "Cred Def ID: $CRED_DEF_ID"
echo ""
