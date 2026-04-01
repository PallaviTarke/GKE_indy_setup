# Upgrade ACA-Py to 1.0.0 for BBS+ Selective Disclosure

## Problem
ACA-Py 1.3.x has bugs with BBS+ selective disclosure:
- ✅ Can issue BBS+ credentials
- ✅ Can verify full credentials (without selective disclosure)
- ❌ Cannot verify selectively disclosed credentials (derived proofs)

## Solution: Upgrade to ACA-Py 1.0.0+

### Step 1: Update Dockerfiles

**Update all three agent Dockerfiles:**

#### File: `agents/aca-py/issuer/Dockerfile`
```dockerfile
FROM ghcr.io/openwallet-foundation/acapy-agent:py3.12-1.0.0

USER root

# Install curl, nano (optional, helpful for debugging)
RUN apt-get update && apt-get install -y curl nano && apt-get clean

# Switch to aries user for pip installs
USER aries

# Install postgres support
RUN pip install aries-askar[postgres]

# Install BBS+ signatures support for W3C VC selective disclosure
RUN pip install ursa-bbs-signatures pyld aiohttp

# Fix missing dependency
RUN pip install --no-cache-dir "python-json-logger>=3.0.0"

USER root
WORKDIR /home/indy

COPY start.sh /home/indy/start.sh
RUN chmod +x /home/indy/start.sh

EXPOSE 8030 8031

CMD ["bash", "/home/indy/start.sh"]
```

#### File: `agents/aca-py/holder/Dockerfile`
```dockerfile
FROM ghcr.io/openwallet-foundation/acapy-agent:py3.12-1.0.0

USER root
RUN apt-get update && apt-get install -y curl nano && apt-get clean

USER aries
RUN pip install aries-askar[postgres]
RUN pip install ursa-bbs-signatures pyld aiohttp
RUN pip install --no-cache-dir "python-json-logger>=3.0.0"

USER root
WORKDIR /home/indy

COPY start.sh /home/indy/start.sh
RUN chmod +x /home/indy/start.sh

EXPOSE 8040 8041

CMD ["bash", "/home/indy/start.sh"]
```

#### File: `agents/aca-py/verifier/Dockerfile`
```dockerfile
FROM ghcr.io/openwallet-foundation/acapy-agent:py3.12-1.0.0

USER root
RUN apt-get update && apt-get install -y curl nano && apt-get clean

USER aries
RUN pip install aries-askar[postgres]
RUN pip install ursa-bbs-signatures pyld aiohttp
RUN pip install --no-cache-dir "python-json-logger>=3.0.0"

USER root
WORKDIR /home/indy

COPY start.sh /home/indy/start.sh
RUN chmod +x /home/indy/start.sh

EXPOSE 8050 8051

CMD ["bash", "/home/indy/start.sh"]
```

### Step 2: Rebuild Docker Images

```bash
# Navigate to project root
cd c:\Users\pallavi\Downloads\k8s\k8s

# Build issuer agent
docker build -t issuer-agent -f agents/aca-py/issuer/Dockerfile agents/aca-py/issuer/

# Build holder agent
docker build -t holder-agent -f agents/aca-py/holder/Dockerfile agents/aca-py/holder/

# Build verifier agent
docker build -t verifier-agent -f agents/aca-py/verifier/Dockerfile agents/aca-py/verifier/
```

### Step 3: Redeploy to Kubernetes

```bash
# Delete existing agents
kubectl delete -f 07-agents/issuer-deployment.yaml
kubectl delete -f 07-agents/holder-deployment.yaml
kubectl delete -f 07-agents/verifier-deployment.yaml

# Wait for pods to terminate
kubectl get pods -n trussinet -w

# Redeploy with new images
kubectl apply -f 07-agents/issuer-deployment.yaml
kubectl apply -f 07-agents/holder-deployment.yaml
kubectl apply -f 07-agents/verifier-deployment.yaml

# Verify all pods are running
kubectl get pods -n trussinet
```

### Step 4: Test BBS+ Selective Disclosure

After upgrade, use this request with `limit_disclosure`:

```json
POST {{VERIFIER}}/present-proof-2.0/send-request
{
  "connection_id": "b956d806-bd36-4665-b2f0-d86387954d41",
  "auto_remove": false,
  "presentation_request": {
    "dif": {
      "options": {
        "challenge": "aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee",
        "domain": "trussinet.local"
      },
      "presentation_definition": {
        "id": "bbbbbbbb-cccc-4ddd-8eee-ffffffffffff",
        "format": {
          "ldp_vp": { "proof_type": ["BbsBlsSignature2020"] }
        },
        "input_descriptors": [{
          "id": "ob3_descriptor",
          "name": "OpenBadgeCredential",
          "purpose": "Verify degree",
          "schema": [{
            "uri": "https://purl.imsglobal.org/spec/vc/ob/vocab.html#OpenBadgeCredential"
          }],
          "constraints": {
            "limit_disclosure": "required",
            "fields": [
              { "path": ["$.credentialSubject.name"] },
              { "path": ["$.credentialSubject.achievement.name"] }
            ]
          }
        }]
      }
    }
  }
}
```

**Expected Result:**
- ✅ Holder creates derived proof revealing only name and achievement name
- ✅ Description field is NOT revealed (selective disclosure working)
- ✅ Verifier receives and verifies the derived proof

---

## Alternative: Workaround for ACA-Py 1.3.x

If you cannot upgrade, you have two options:

### Workaround 1: Accept Full Credential (No Selective Disclosure)
Remove `limit_disclosure` and accept all fields being revealed.

### Workaround 2: Use AnonCreds Instead
Use Indy AnonCreds credentials instead of W3C VC BBS+. AnonCreds has mature selective disclosure support in ACA-Py 1.3.x.

---

## Recommendation

**Upgrade to ACA-Py 1.0.0** for production-ready BBS+ selective disclosure.
