# Complete Credential Workflow Setup (After Database Clear)

## Overview

Since PostgreSQL was cleared, you need to set up everything from scratch:

1. Create wallets (multitenant)
2. Create DIDs (including BLS DIDs for BBS+)
3. Register DIDs on ledger
4. Establish connection between issuer and holder
5. Issue credential

---

## Step 1: Create Wallets (Multitenant Setup)

### 1.1 Create Issuer Wallet

**POST** `https://issuer.truscholar.io/multitenancy/wallet`

**Headers:**
```
Content-Type: application/json
```

**Body:**
```json
{
  "wallet_name": "issuer_main",
  "wallet_key": "issuer_secure_key_123",
  "wallet_type": "askar",
  "label": "TruScholar Issuer",
  "wallet_dispatch_type": "default",
  "wallet_webhook_urls": []
}
```

**Response:** Copy the `token` (this is your `ISSUER_TOKEN`)

---

### 1.2 Create Holder Wallet

**POST** `https://holder.truscholar.io/multitenancy/wallet`

**Headers:**
```
Content-Type: application/json
```

**Body:**
```json
{
  "wallet_name": "holder_main",
  "wallet_key": "holder_secure_key_123",
  "wallet_type": "askar",
  "label": "Student Holder",
  "wallet_dispatch_type": "default",
  "wallet_webhook_urls": []
}
```

**Response:** Copy the `token` (this is your `HOLDER_TOKEN`)

---

## Step 2: Create DIDs

### 2.1 Create Regular DID for Issuer

**POST** `https://issuer.truscholar.io/wallet/did/create`

**Headers:**
```
Content-Type: application/json
Authorization: Bearer {{ISSUER_TOKEN}}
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

**Response:** Copy the `did` and `verkey`

---

### 2.2 Create BLS DID for Issuer (BBS+ Signatures)

**POST** `https://issuer.truscholar.io/wallet/did/create`

**Headers:**
```
Content-Type: application/json
Authorization: Bearer {{ISSUER_TOKEN}}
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

**Response:** Copy the `did` (this is your `ISSUER_BLS_DID`)

---

### 2.3 Create Regular DID for Holder

**POST** `https://holder.truscholar.io/wallet/did/create`

**Headers:**
```
Content-Type: application/json
Authorization: Bearer {{HOLDER_TOKEN}}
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

**Response:** Copy the `did` and `verkey`

---

### 2.4 Create BLS DID for Holder (BBS+ Signatures)

**POST** `https://holder.truscholar.io/wallet/did/create`

**Headers:**
```
Content-Type: application/json
Authorization: Bearer {{HOLDER_TOKEN}}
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

**Response:** Copy the `did` (this is your `HOLDER_BLS_DID`)

---

## Step 3: Register DIDs on Ledger (Using Trustee)

You already registered a Trustee, so use `indy-cli` to register the DIDs.

### 3.1 Register Issuer DID as ENDORSER

```bash
kubectl exec -it -n trussinet indy-cli-<pod-id> -- indy-cli

# In indy-cli:
pool connect mycustompool
wallet open mywallet key=123
did use GrE28d37gFqLshqw2YKPCY5g4X362kgaQ7FUYPpSAFJL

# Register Issuer's regular DID
ledger nym did=<ISSUER_DID> verkey=<ISSUER_VERKEY> alias="TruScholar Issuer" role=ENDORSER

exit
```

---

### 3.2 Register Holder DID (No Role)

```bash
kubectl exec -it -n trussinet indy-cli-<pod-id> -- indy-cli

pool connect mycustompool
wallet open mywallet key=123
did use GrE28d37gFqLshqw2YKPCY5g4X362kgaQ7FUYPpSAFJL

# Register Holder's regular DID (no role = normal user)
ledger nym did=<HOLDER_DID> verkey=<HOLDER_VERKEY> alias="Student Holder"

exit
```

**Note:** BLS DIDs (did:key) don't need to be registered on ledger - they're self-sovereign.

---

## Step 4: Set DIDs as Public/Active

### 4.1 Set Issuer's Regular DID as Public

**POST** `https://issuer.truscholar.io/wallet/did/public?did=<ISSUER_DID>`

**Headers:**
```
Authorization: Bearer {{ISSUER_TOKEN}}
```

---

### 4.2 Set Holder's Regular DID as Public

**POST** `https://holder.truscholar.io/wallet/did/public?did=<HOLDER_DID>`

**Headers:**
```
Authorization: Bearer {{HOLDER_TOKEN}}
```

---

## Step 5: Create Connection Between Issuer and Holder

### 5.1 Issuer Creates Invitation

**POST** `https://issuer.truscholar.io/connections/create-invitation`

**Headers:**
```
Content-Type: application/json
Authorization: Bearer {{ISSUER_TOKEN}}
```

**Body:**
```json
{
  "my_label": "TruScholar Issuer",
  "accept": "auto"
}
```

**Response:**
- Copy `connection_id` (this is `ISSUER_CONN_ID`)
- Copy entire `invitation` object

---

### 5.2 Holder Accepts Invitation

**POST** `https://holder.truscholar.io/connections/receive-invitation`

**Headers:**
```
Content-Type: application/json
Authorization: Bearer {{HOLDER_TOKEN}}
```

**Body:**
```json
{
  "accept": "auto",
  "my_label": "Student Holder",
  "invitation": {
    "@type": "...",
    "@id": "...",
    "label": "...",
    "recipientKeys": [...],
    "serviceEndpoint": "..."
  }
}
```

(Paste the entire invitation object from Step 5.1)

**Response:** Copy `connection_id` (this is `HOLDER_CONN_ID`)

---

### 5.3 Wait for Connection to be Active

**GET** `https://issuer.truscholar.io/connections/{{ISSUER_CONN_ID}}`

**Headers:**
```
Authorization: Bearer {{ISSUER_TOKEN}}
```

Wait until `state` is `"active"`

---

## Step 6: Issue Open Badge 3.0 Credential

Now you can issue the credential!

**POST** `https://issuer.truscholar.io/issue-credential-2.0/send`

**Headers:**
```
Content-Type: application/json
Authorization: Bearer {{ISSUER_TOKEN}}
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

**Success!** Credential issued.

---

## Troubleshooting

### 401 Unauthorized
- Missing `Authorization: Bearer {{TOKEN}}` header
- Token expired (create new wallet to get new token)

### 400 Bad Request
- `connection_id` doesn't exist → Create connection first
- BLS DID doesn't exist → Create BLS DID first
- Connection not active → Wait for `state: "active"`

### 500 Internal Server Error
- Check agent logs: `kubectl logs -n trussinet <pod-name>`
- Check PostgreSQL is running
- Check genesis file is accessible

---

## Quick Reference: Postman Variables

After completing the steps above, set these Postman environment variables:

```
ISSUER_TOKEN = <from Step 1.1>
HOLDER_TOKEN = <from Step 1.2>

ISSUER_DID = <from Step 2.1>
ISSUER_VERKEY = <from Step 2.1>
ISSUER_BLS_DID = <from Step 2.2>

HOLDER_DID = <from Step 2.3>
HOLDER_VERKEY = <from Step 2.3>
HOLDER_BLS_DID = <from Step 2.4>

ISSUER_CONN_ID = <from Step 5.1>
HOLDER_CONN_ID = <from Step 5.2>
```

---

## Summary

**Order matters!**

1. ✅ Create wallets → Get tokens
2. ✅ Create DIDs (regular + BLS)
3. ✅ Register DIDs on ledger (via Trustee)
4. ✅ Set DIDs as public
5. ✅ Create connection
6. ✅ Wait for connection active
7. ✅ Issue credential

Without completing steps 1-6, step 7 will fail with 400 Bad Request.
