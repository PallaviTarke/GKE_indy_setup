# Accessing ACA-Py Swagger UI

Your ACA-Py agents are exposed via LoadBalancer with external IPs. You can access the Swagger API documentation directly in your browser.

## Swagger UI URLs

### Issuer Agent
**Admin API Swagger:**
```
http://34.180.33.241:8031/api/doc
```

### Holder Agent
**Admin API Swagger:**
```
http://34.47.210.81:8041/api/doc
```

### Verifier Agent
**Admin API Swagger:**
```
http://34.180.8.75:8051/api/doc
```

## How to Use Swagger UI

1. **Open the URL** in your browser (Chrome, Firefox, etc.)

2. **Explore API endpoints** - The Swagger UI shows all available API endpoints organized by category:
   - `wallet` - Manage DIDs, keys, and credentials
   - `schema` - Create and query credential schemas
   - `credential-definition` - Manage credential definitions
   - `connection` - Create connections with other agents
   - `issue-credential` - Issue credentials
   - `present-proof` - Request and verify proofs
   - `ledger` - Interact with Hyperledger Indy ledger

3. **Try out endpoints** - Click on any endpoint, then click "Try it out" to test it directly from the browser

4. **View request/response** - See the request format and example responses

## Example: Create a DID

1. Go to **Issuer Swagger UI**: http://34.180.33.241:8031/api/doc
2. Find the **`POST /wallet/did/create`** endpoint under the `wallet` section
3. Click **"Try it out"**
4. Use this request body:
   ```json
   {
     "method": "sov",
     "options": {
       "key_type": "ed25519"
     }
   }
   ```
5. Click **"Execute"**
6. View the response with your new DID and verification key

## Alternative: Using Port-Forward (If LoadBalancer is Not Accessible)

If you can't access the external IPs (firewall, network restrictions), use kubectl port-forward:

```bash
# Issuer Agent
kubectl port-forward -n trussinet svc/issuer-agent 8031:8031

# Holder Agent
kubectl port-forward -n trussinet svc/holder-agent 8041:8041

# Verifier Agent
kubectl port-forward -n trussinet svc/verifier-agent 8051:8051
```

Then access via localhost:
- Issuer: http://localhost:8031/api/doc
- Holder: http://localhost:8041/api/doc
- Verifier: http://localhost:8051/api/doc

## Quick Test

To verify the Swagger UI is accessible, run:

```bash
curl -I http://34.180.33.241:8031/api/doc
```

Should return `HTTP/1.1 200 OK`.

## Common API Workflows

### 1. Issue a Credential
1. Create a DID (`POST /wallet/did/create`)
2. Register DID on ledger (`POST /ledger/register-nym`)
3. Set as public DID (`POST /wallet/did/public`)
4. Create schema (`POST /schemas`)
5. Create credential definition (`POST /credential-definitions`)
6. Create connection with holder (`POST /connections/create-invitation`)
7. Issue credential (`POST /issue-credential/send`)

### 2. Verify a Proof
1. Create proof request (`POST /present-proof/send-request`)
2. Wait for holder to present proof
3. Verify proof (`GET /present-proof/records/{pres_ex_id}`)

## Troubleshooting

**If Swagger UI doesn't load:**

1. Check if the service is running:
   ```bash
   kubectl get pods -n trussinet | grep agent
   ```

2. Check if the external IP is assigned:
   ```bash
   kubectl get svc -n trussinet | grep agent
   ```

3. Test connectivity:
   ```bash
   curl http://34.180.33.241:8031/status
   ```

4. Check firewall rules in GCP Console:
   - Navigate to: VPC network → Firewall rules
   - Ensure ports 8031, 8041, 8051 are allowed

**If you see "admin-insecure-mode" warnings:**
This is expected in development. For production, you should enable API key authentication.

## Security Note

⚠️ **WARNING**: Your admin APIs are currently exposed without authentication (`--admin-insecure-mode`).

For production:
1. Remove `--admin-insecure-mode` from deployments
2. Set `ADMIN_API_KEY` environment variable
3. Use the API key in the `X-API-KEY` header for all requests
4. Consider using an Ingress with TLS instead of LoadBalancer
