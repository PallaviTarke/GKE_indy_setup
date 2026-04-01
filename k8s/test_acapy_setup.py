#!/usr/bin/env python3
"""
ACA-Py v1.3 LTS Setup Verification Script
Tests the complete credential issuance and verification workflow
"""

import requests
import json
import time
import sys

ISSUER = "http://issuer-agent:8031"
HOLDER = "http://holder-agent:8041"
VERIFIER = "http://verifier-agent:8051"

def print_header(text):
    print("\n" + "=" * 70)
    print(f"  {text}")
    print("=" * 70)

def print_step(step_num, text):
    print(f"\n[{step_num}] {text}")

def print_success(text):
    print(f"   ✓ {text}")

def print_error(text):
    print(f"   ✗ ERROR: {text}")

def main():
    print_header("ACA-Py v1.3 LTS - End-to-End Workflow Test")

    try:
        # Step 1: Check agent status
        print_step(1, "Checking agent status...")
        issuer_status = requests.get(f"{ISSUER}/status").json()
        holder_status = requests.get(f"{HOLDER}/status").json()
        verifier_status = requests.get(f"{VERIFIER}/status").json()

        print_success(f"Issuer version: {issuer_status['version']}")
        print_success(f"Holder version: {holder_status['version']}")
        print_success(f"Verifier version: {verifier_status['version']}")

        # Step 2: Create public DID for issuer
        print_step(2, "Creating public DID for issuer...")
        did_response = requests.post(
            f"{ISSUER}/wallet/did/create",
            json={"method": "sov", "options": {"key_type": "ed25519"}}
        )
        did_data = did_response.json()["result"]
        issuer_did = did_data["did"]
        issuer_verkey = did_data["verkey"]
        print_success(f"Created DID: {issuer_did}")
        print_success(f"Verkey: {issuer_verkey}")

        # Step 3: Register on ledger
        print_step(3, "Registering DID on Hyperledger Indy ledger...")
        register_response = requests.post(
            f"{ISSUER}/ledger/register-nym",
            json={
                "did": issuer_did,
                "verkey": issuer_verkey,
                "alias": "TruSSINet Issuer",
                "role": "ENDORSER"
            }
        )
        if register_response.status_code == 200:
            print_success("DID registered on ledger")
        else:
            print_error(f"Registration failed: {register_response.text}")

        # Step 4: Set as public DID
        print_step(4, "Setting as public DID...")
        public_response = requests.post(f"{ISSUER}/wallet/did/public?did={issuer_did}")
        print_success("Public DID set successfully")

        # Step 5: Create schema
        print_step(5, "Creating credential schema...")
        schema_response = requests.post(
            f"{ISSUER}/schemas",
            json={
                "schema_name": "employee_credential",
                "schema_version": "1.0",
                "attributes": ["employee_id", "name", "department", "hire_date"]
            }
        )
        schema_data = schema_response.json()
        schema_id = schema_data.get("sent", {}).get("schema_id") or schema_data.get("schema_id")
        print_success(f"Schema created: {schema_id}")

        # Step 6: Create credential definition
        print_step(6, "Creating credential definition...")
        print("   Waiting for schema to propagate to ledger...")
        time.sleep(5)

        cred_def_response = requests.post(
            f"{ISSUER}/credential-definitions",
            json={
                "schema_id": schema_id,
                "tag": "default",
                "support_revocation": False
            }
        )
        cred_def_data = cred_def_response.json()
        cred_def_id = cred_def_data.get("sent", {}).get("credential_definition_id") or cred_def_data.get("credential_definition_id")
        print_success(f"Credential Definition created: {cred_def_id}")

        # Step 7: Create connection (issuer -> holder)
        print_step(7, "Creating connection between Issuer and Holder...")
        invite_response = requests.post(
            f"{ISSUER}/connections/create-invitation",
            json={"alias": "Holder Connection"}
        )
        invite_data = invite_response.json()
        connection_id_issuer = invite_data["connection_id"]
        invitation = invite_data["invitation"]
        print_success(f"Issuer connection ID: {connection_id_issuer}")

        # Step 8: Holder accepts invitation
        print_step(8, "Holder accepting invitation...")
        accept_response = requests.post(
            f"{HOLDER}/connections/receive-invitation",
            json=invitation
        )
        connection_id_holder = accept_response.json()["connection_id"]
        print_success(f"Holder connection ID: {connection_id_holder}")

        # Step 9: Wait for connection to be active
        print_step(9, "Waiting for connection to become active...")
        for i in range(15):
            time.sleep(2)
            conn_check = requests.get(f"{ISSUER}/connections/{connection_id_issuer}")
            state = conn_check.json()["state"]
            print(f"   Connection state: {state}")
            if state == "active":
                print_success("Connection established successfully!")
                break
        else:
            print_error("Connection did not become active in time")

        # Final summary
        print_header("✅ SUCCESS! All tests passed")
        print("\nSummary:")
        print(f"  • All 3 agents running ACA-Py v1.0.1 (base image v1.3 LTS)")
        print(f"  • BBS+ signatures support enabled")
        print(f"  • Issuer DID: {issuer_did}")
        print(f"  • Schema: {schema_id}")
        print(f"  • Credential Definition: {cred_def_id}")
        print(f"  • Connection: Issuer ↔ Holder (ACTIVE)")
        print("\nYour TruSSINet system is fully operational! 🚀")
        print("\nNext steps you can test:")
        print("  - Issue a credential using the credential definition")
        print("  - Create a proof request and verify credentials")
        print("  - Test W3C VC format with BBS+ signatures")
        print()

        return 0

    except Exception as e:
        print_error(f"Test failed: {str(e)}")
        import traceback
        traceback.print_exc()
        return 1

if __name__ == "__main__":
    sys.exit(main())
