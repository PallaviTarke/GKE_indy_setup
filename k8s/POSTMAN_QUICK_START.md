# Postman Quick Start Guide (admin-insecure-mode)

Since your agents use `--admin-insecure-mode`, you can test WITHOUT creating wallets or using tokens.

---

## Step 1: Create DIDs

### 1.1 Create Issuer Regular DID

**POST** `https://issuer.truscholar.io/wallet/did/create`

**Headers:**
```
Content-Type: application/json
```

**Body:**
```json
{
  "method": "sov",
  "options": {
    "key_type": "ed25519"
  }
}
```

**Save from Response:**
- `result.did` → Save as `ISSUER_DID`
- `result.verkey` → Save as `ISSUER_VERKEY`

---

### 1.2 Create Issuer BLS DID (for BBS+ credentials)

**POST** `https://issuer.truscholar.io/wallet/did/create`

**Headers:**
```
Content-Type: application/json
```

**Body:**
```json
{
  "method": "key",
  "options": {
    "key_type": "bls12381g2"
  }
}
```

**Save from Response:**
- `result.did` → Save as `ISSUER_BLS_DID` (looks like `did:key:zUC7...`)

---

### 1.3 Create Holder Regular DID

**POST** `https://holder.truscholar.io/wallet/did/create`

**Headers:**
```
Content-Type: application/json
```

**Body:**
```json
{
  "method": "sov",
  "options": {
    "key_type": "ed25519"
  }
}
```

**Save from Response:**
- `result.did` → Save as `HOLDER_DID`
- `result.verkey` → Save as `HOLDER_VERKEY`

---

### 1.4 Create Holder BLS DID

**POST** `https://holder.truscholar.io/wallet/did/create`

**Headers:**
```
Content-Type: application/json
```

**Body:**
```json
{
  "method": "key",
  "options": {
    "key_type": "bls12381g2"
  }
}
```

**Save from Response:**
- `result.did` → Save as `HOLDER_BLS_DID`

---

## Step 2: Register DIDs on Ledger (Manual - Using indy-cli)

You need to register the regular DIDs (not BLS DIDs) on the Indy ledger using the Trustee.

### 2.1 Connect to indy-cli pod

```bash
kubectl exec -it -n trussinet indy-cli-74f5945bfd-kb56w -- indy-cli
```

### 2.2 Register Issuer DID as ENDORSER

```bash
pool connect mycustompool
wallet open mywallet key=123
did use GrE28d37gFqLshqw2YKPCY5g4X362kgaQ7FUYPpSAFJL

# Replace with your actual ISSUER_DID and ISSUER_VERKEY
ledger nym did=YOUR_ISSUER_DID verkey=YOUR_ISSUER_VERKEY alias="TruScholar Issuer" role=ENDORSER
```

**Example:**
```bash
ledger nym did=5EwXaQhLBqGN8UxVRNbGHN verkey=CzpGG1ZVKrxyB8f5RX3qYd3jk7JH... alias="TruScholar Issuer" role=ENDORSER
```

### 2.3 Register Holder DID (no role)

```bash
# Replace with your actual HOLDER_DID and HOLDER_VERKEY
ledger nym did=YOUR_HOLDER_DID verkey=YOUR_HOLDER_VERKEY alias="Student Holder"
```

### 2.4 Exit

```bash
exit
```

**Note:** BLS DIDs (did:key) are self-sovereign and don't need ledger registration.

---

## Step 3: Set DIDs as Public (Postman)

### 3.1 Set Issuer DID as Public

**POST** `https://issuer.truscholar.io/wallet/did/public?did={{ISSUER_DID}}`

**Headers:**
```
Content-Type: application/json
```

**Response:** Should return success

---

### 3.2 Set Holder DID as Public

**POST** `https://holder.truscholar.io/wallet/did/public?did={{HOLDER_DID}}`

**Headers:**
```
Content-Type: application/json
```

---

## Step 4: Create Connection (Postman)

### 4.1 Issuer Creates Invitation

**POST** `https://issuer.truscholar.io/connections/create-invitation`

**Headers:**
```
Content-Type: application/json
```

**Body:**
```json
{
  "my_label": "TruScholar Issuer",
  "accept": "auto"
}
```

**Save from Response:**
- `connection_id` → Save as `ISSUER_CONN_ID`
- Copy entire `invitation` object (you'll need it in next step)

**Example Response:**
```json
{
  "connection_id": "a1b2c3d4-1234-5678-90ab-cdef12345678",
  "invitation": {
    "@type": "https://didcomm.org/connections/1.0/invitation",
    "@id": "xyz123...",
    "label": "TruScholar Issuer",
    "recipientKeys": ["..."],
    "serviceEndpoint": "https://issuer.truscholar.io"
  }
}
```

---

### 4.2 Holder Accepts Invitation

**POST** `https://holder.truscholar.io/connections/receive-invitation`

**Headers:**
```
Content-Type: application/json
```

**Body:**
Paste the ENTIRE `invitation` object from Step 4.1:

```json
{
  "alias": "TruScholar Connection",
  "accept": "auto",
  "@type": "https://didcomm.org/connections/1.0/invitation",
  "@id": "xyz123...",
  "label": "TruScholar Issuer",
  "recipientKeys": ["..."],
  "serviceEndpoint": "https://issuer.truscholar.io"
}
```

**Save from Response:**
- `connection_id` → Save as `HOLDER_CONN_ID`

---

### 4.3 Wait for Connection to be Active

**GET** `https://issuer.truscholar.io/connections/{{ISSUER_CONN_ID}}`

**Check Response:**
```json
{
  "state": "active"  // ← Must be "active" before issuing
}
```

If not active, wait 5-10 seconds and check again.

---

## Step 5: Issue Credential (Postman)

Now you can issue the Open Badge 3.0 credential!

**POST** `https://issuer.truscholar.io/issue-credential-2.0/send`

**Headers:**
```
Content-Type: application/json
```

**Body:**
```json
{
  "connection_id": "{{ISSUER_CONN_ID}}",
  "filter": {
    "ld_proof": {
      "credential": {
        "@context": [
          "https://www.w3.org/2018/credentials/v1",
          "https://purl.imsglobal.org/spec/ob/v3p0/context-3.0.3.json",
          "https://w3id.org/security/bbs/v1"
        ],
        "type": ["VerifiableCredential", "OpenBadgeCredential"],
        "issuer": {
          "id": "{{ISSUER_BLS_DID}}",
          "type": ["Profile"],
          "name": "TruScholar"
        },
        "issuanceDate": "2026-03-26T00:00:00Z",
        "credentialSubject": {
          "id": "{{HOLDER_BLS_DID}}",
          "type": ["AchievementSubject"],
          "achievement": {
            "id": "https://truscholar.io/achievements/degree",
            "type": ["Achievement"],
            "name": "Bachelor of Science",
            "description": "Degree in Computer Science",
            "criteria": {
              "narrative": "Completed 4 years of study"
            }
          }
        }
      },
      "options": {
        "proofType": "BbsBlsSignature2020"
      }
    }
  }
}
```

**Success Response:**
```json
{
  "state": "credential-issued",
  "credential_exchange_id": "...",
  ...
}
```

---

## Postman Environment Variables

Set these in Postman after completing each step:

| Variable | From Step | Example |
|----------|-----------|---------|
| `ISSUER` | - | `https://issuer.truscholar.io` |
| `HOLDER` | - | `https://holder.truscholar.io` |
| `ISSUER_DID` | 1.1 | `5EwXaQhLBqGN8UxVRNbGHN` |
| `ISSUER_VERKEY` | 1.1 | `CzpGG1ZVKrxyB8f5RX3q...` |
| `ISSUER_BLS_DID` | 1.2 | `did:key:zUC7K4nd...` |
| `HOLDER_DID` | 1.3 | `8XkMq3jYK2pQnL7RdFmT` |
| `HOLDER_VERKEY` | 1.3 | `AjpRD3zW9mKxQ2vN...` |
| `HOLDER_BLS_DID` | 1.4 | `did:key:zUC7D3mP...` |
| `ISSUER_CONN_ID` | 4.1 | `a1b2c3d4-1234-5678-90ab-cdef12345678` |
| `HOLDER_CONN_ID` | 4.2 | `b2c3d4e5-2345-6789-01bc-def123456789` |

---

## Common Errors

### 400 Bad Request
**Cause:** Connection not established or not active
**Fix:** Complete Steps 4.1-4.3, ensure connection `state: "active"`

### 401 Unauthorized
**Cause:** Shouldn't happen with admin-insecure-mode
**Fix:** Remove any `Authorization` headers

### 404 Not Found
**Cause:** Wrong connection_id
**Fix:** Check `ISSUER_CONN_ID` from Step 4.1

### 500 Internal Server Error
**Cause:** BLS DID not created, or DIDs not registered on ledger
**Fix:** Complete Steps 1-2

---

## Quick Test: Check if Everything is Ready

Before issuing credential, verify:

✅ **Issuer has BLS DID:**
```
GET https://issuer.truscholar.io/wallet/did
```
Should show a `did:key:zUC...` entry

✅ **Connection is active:**
```
GET https://issuer.truscholar.io/connections/{{ISSUER_CONN_ID}}
```
Should show `"state": "active"`

✅ **Holder has BLS DID:**
```
GET https://holder.truscholar.io/wallet/did
```
Should show a `did:key:zUC...` entry

If all ✅ → You can issue the credential!

---

## Summary

**5 Steps to Issue Credential:**

1. ✅ Create DIDs (4 API calls)
2. ✅ Register DIDs on ledger (manual via indy-cli)
3. ✅ Set DIDs as public (2 API calls)
4. ✅ Create connection (2 API calls + wait for active)
5. ✅ Issue credential (1 API call)

**Total Postman Requests:** ~9 requests
**Manual Steps:** 1 (register DIDs via indy-cli)
**Time:** ~10-15 minutes

No wallet creation or tokens needed because you have `--admin-insecure-mode`! 🚀
