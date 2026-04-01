# BBS+ Selective Disclosure Issue - ACA-Py 1.3.x

## What's Happening

### ✅ Working: Full Credential Presentation (Without Selective Disclosure)

**Request (without `limit_disclosure`):**
```json
{
  "constraints": {
    "fields": [...]
  }
}
```

**Result:**
- State: `done` ✅
- Credential shows ALL fields including `description`
- Proof type: `BbsBlsSignature2020` (original signature)

### ❌ Broken: Selective Disclosure (With `limit_disclosure`)

**Request (with `limit_disclosure: "required"`):**
```json
{
  "constraints": {
    "limit_disclosure": "required",
    "fields": [...]
  }
}
```

**Result:**
- State: `request-sent` (stuck) ❌
- Holder creates derived proof successfully
- Verifier REJECTS the presentation
- Error: "Credential is not applicable for field f1 with paths ['$.credentialSubject.name']"

---

## Root Cause (From Logs)

### Holder Agent Log:
```
Received problem report from verifier:
"Constraint specified for ob3_descriptor does not apply to the enclosed credential
in $.verifiableCredential[0]
Reason: Credential is not applicable for field f1 with paths ['$.credentialSubject.name']"
code: 'abandoned'
```

### Verifier Agent Log:
```
acapy_agent.protocols.present_proof.v2_0.manager.V20PresManagerError:
Unable to verify received presentation. ProblemReport message sent
```

---

## Why This Happens

### BBS+ Derived Proof Structure

When `limit_disclosure: "required"` is set, the holder creates a **derived proof**:

**Original Credential:**
```json
{
  "credentialSubject": {
    "name": "Vineet Sen",
    "achievement": {
      "name": "Bachelor of Technology...",
      "description": "Four-year undergraduate degree"
    }
  },
  "proof": {
    "type": "BbsBlsSignature2020",
    "proofValue": "ic6Z5TiC+..."
  }
}
```

**Derived Proof (Selective Disclosure):**
```json
{
  "credentialSubject": {},  // ❌ EMPTY!
  "proof": {
    "type": "BbsBlsSignatureProof2020",  // ← Derived proof
    "proofValue": "ABQNgY+4jgx1x...",  // ← Contains revealed attributes
    "nonce": "U9SGYtRkCOjaaPU8..."
  }
}
```

### The Bug in ACA-Py 1.3.x

The verifier checks for fields at:
- `$.credentialSubject.name`
- `$.credentialSubject.achievement.id`
- etc.

But in a **derived proof**, these paths don't exist! The `credentialSubject` is **empty**, and the revealed attributes are embedded in the **proof itself**.

ACA-Py 1.3.x doesn't handle this correctly and rejects the presentation.

---

## Evidence from Your Testing

### Test 1: Without `limit_disclosure`
- ✅ Verifier state: `done`
- ✅ Verification: `"verified": "true"`
- ✅ Credential shows: name, achievement name, **description** (all fields)
- Proof type: `BbsBlsSignature2020`

### Test 2: With `limit_disclosure: "required"`
- ❌ Verifier state: `request-sent` (never becomes `presentation-received`)
- ❌ Holder receives problem report
- ❌ Error: "Credential is not applicable for field..."
- Proof type: `BbsBlsSignatureProof2020` (derived proof created but rejected)

---

## Solutions

### Option 1: Upgrade to ACA-Py 1.0.0+ ⭐ **Recommended**
See [UPGRADE_ACAPY_FOR_BBS.md](./UPGRADE_ACAPY_FOR_BBS.md) for step-by-step instructions.

ACA-Py 1.0.0+ has proper support for:
- BBS+ derived proofs
- DIF Presentation Exchange with `limit_disclosure`
- Selective disclosure verification

### Option 2: Accept Full Credential (Temporary Workaround)
Remove `limit_disclosure` from your presentation request. This shows all fields but allows you to:
- ✅ Verify the flow works end-to-end
- ✅ Verify BBS+ signatures
- ✅ Complete the presentation protocol
- ❌ Cannot hide specific fields

### Option 3: Use AnonCreds Instead
Switch from W3C VC BBS+ to Hyperledger Indy AnonCreds:
- ✅ Mature selective disclosure support in ACA-Py 1.3.x
- ✅ Zero-knowledge proofs
- ✅ Predicate proofs (age >= 18 without revealing exact age)
- ❌ Requires Indy ledger schema and credential definition

---

## Conclusion

Your setup is **working correctly** for:
- ✅ Issuing BBS+ credentials
- ✅ Presenting and verifying full credentials

The **selective disclosure feature** requires ACA-Py 1.0.0+ due to bugs in the 1.3.x DIF handler.

**Next Step:** Upgrade to ACA-Py 1.0.0 using the upgrade guide.
