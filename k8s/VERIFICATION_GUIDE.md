# ACA-Py v1.3 LTS Setup Verification Guide

## Quick Status Check

Run this command to verify all agents are running:

```bash
kubectl get pods -n trussinet
```

Expected output:
```
holder-agent-xxx     1/1     Running
issuer-agent-xxx     1/1     Running
verifier-agent-xxx   1/1     Running
```

## Test 1: Agent Health Check

```bash
kubectl exec -n trussinet indy-cli-74f5945bfd-kb56w -- bash -c '
echo "=== Agent Status ==="
echo "Issuer:"
curl -s http://issuer-agent:8031/status
echo -e "\nHolder:"
curl -s http://holder-agent:8041/status
echo -e "\nVerifier:"
curl -s http://verifier-agent:8051/status
'
```

All agents should respond with `"version": "1.0.1"`.

## Test 2: Create Issuer DID

```bash
kubectl exec -n trussinet indy-cli-74f5945bfd-kb56w -- bash -c '
ISSUER="http://issuer-agent:8031"

echo "Creating DID..."
DID_RESULT=$(curl -s -X POST $ISSUER/wallet/did/create \
  -H "Content-Type: application/json" \
  -d '\''{"method": "sov", "options": {"key_type": "ed25519"}}'\'')

ISSUER_DID=$(echo $DID_RESULT | grep -o "\"did\":\"[^\"]*" | cut -d"\"" -f4)
ISSUER_VERKEY=$(echo $DID_RESULT | grep -o "\"verkey\":\"[^\"]*" | cut -d"\"" -f4)

echo "DID: $ISSUER_DID"
echo "Verkey: $ISSUER_VERKEY"

echo ""
echo "Registering on ledger..."
curl -s -X POST $ISSUER/ledger/register-nym \
  -H "Content-Type: application/json" \
  -d "{\"did\": \"$ISSUER_DID\", \"verkey\": \"$ISSUER_VERKEY\", \"alias\": \"Test Issuer\", \"role\": \"ENDORSER\"}"

echo ""
echo ""
echo "Setting as public DID..."
curl -s -X POST "$ISSUER/wallet/did/public?did=$ISSUER_DID"
echo ""
echo "Public DID set: $ISSUER_DID"
'
```

## Test 3: Create Schema

```bash
kubectl exec -n trussinet indy-cli-74f5945bfd-kb56w -- bash -c '
ISSUER="http://issuer-agent:8031"

echo "Creating schema..."
SCHEMA_RESULT=$(curl -s -X POST $ISSUER/schemas \
  -H "Content-Type: application/json" \
  -d '\''{"schema_name": "test_schema", "schema_version": "1.0", "attributes": ["name", "age"]}'\'')

echo $SCHEMA_RESULT
SCHEMA_ID=$(echo $SCHEMA_RESULT | grep -o "\"schema_id\":\"[^\"]*" | head -1 | cut -d"\"" -f4)
echo ""
echo "Schema ID: $SCHEMA_ID"
'
```

## Test 4: Create Connection

```bash
kubectl exec -n trussinet indy-cli-74f5945bfd-kb56w -- bash -c '
ISSUER="http://issuer-agent:8031"
HOLDER="http://holder-agent:8041"

echo "Creating invitation..."
INVITE=$(curl -s -X POST $ISSUER/connections/create-invitation \
  -H "Content-Type: application/json" \
  -d '\''{"alias": "Test Connection"}'\'')

CONN_ID=$(echo $INVITE | grep -o "\"connection_id\":\"[^\"]*" | head -1 | cut -d"\"" -f4)
echo "Issuer Connection ID: $CONN_ID"
echo ""
echo "Full invitation:"
echo $INVITE
'
```

## Test 5: Verify BBS+ Support

```bash
kubectl exec -n trussinet holder-agent-54df8dddfb-x7bqt -- pip show ursa-bbs-signatures
```

Should show version 1.0.1.

## Test 6: Verify Python JSON Logger

```bash
kubectl exec -n trussinet holder-agent-54df8dddfb-x7bqt -- pip show python-json-logger
```

Should show:
- Version: 2.0.7
- Location: /home/aries/.local/lib/python3.12/site-packages

## Test 7: Check Indy Node Connectivity

```bash
kubectl exec -n trussinet indy-cli-74f5945bfd-kb56w -- bash -c '
curl -s http://issuer-agent:8031/ledger/taa
'
```

Should return ledger info with `"taa_required": false`.

## Complete End-to-End Test Script

You can also use the test script I created at `test_acapy_setup.py`. To run it locally:

```bash
# Install requirements (if not already installed)
pip install requests

# Run the test
python test_acapy_setup.py
```

## What You Should See

✅ **All pods running**: holder-agent, issuer-agent, verifier-agent
✅ **Version**: ACA-Py v1.0.1 (aries-cloudagent) with base image v1.3 LTS (acapy-agent 1.3.3)
✅ **BBS+ Support**: ursa-bbs-signatures 1.0.1 installed
✅ **Ledger**: Connected to 4-node Hyperledger Indy network
✅ **Admin APIs**: Responding on ports 8031, 8041, 8051

## Next Steps

Once verification is complete, you can:

1. **Issue Credentials**: Use the issuer agent to issue credentials to the holder
2. **Request Proofs**: Create proof requests and verify credentials
3. **Test W3C VCs**: Test BBS+ signatures with W3C verifiable credentials
4. **Revocation**: Enable and test credential revocation
5. **Multi-tenancy**: Test holder agent's multi-tenant capabilities

## Troubleshooting

If any test fails:

1. Check pod logs:
   ```bash
   kubectl logs -n trussinet <pod-name> --tail=50
   ```

2. Check pod status:
   ```bash
   kubectl describe pod -n trussinet <pod-name>
   ```

3. Verify Indy nodes are running:
   ```bash
   kubectl get pods -n trussinet | grep indy-node
   ```

All 4 nodes (indy-node1-0 through indy-node4-0) should be Running.
