# TruSSINet - Testing URLs & Credentials

## ✅ All Services Running on GKE

---

## 🌐 Web UIs - Open in Browser

### 1. ACA-Py Agent Swagger UIs

| Agent | Swagger UI URL |
|-------|---------------|
| **Issuer** | http://34.180.33.241:8031/api/doc |
| **Holder** | http://34.47.210.81:8041/api/doc |
| **Verifier** | http://34.180.8.75:8051/api/doc |

**Use these** to:
- Create DIDs
- Issue credentials
- Request proofs
- Manage connections

---

### 2. Ledger Explorer (VON Network Browser)

**URL**: http://34.93.169.135:9000

**Features**:
- Browse all ledger transactions
- View DIDs, schemas, credential definitions
- Register new DIDs via web UI
- Search transactions
- View validator node status

---

### 3. pgAdmin (Database Management)

**URL**: http://34.47.139.92

**Login Credentials**:
- **Email**: `admin@example.com`
- **Password**: `PgAdmin2024Secure!`

**After Login - Add PostgreSQL Server**:
1. Click "Add New Server"
2. **General Tab**:
   - Name: `TruSSINet PostgreSQL`
3. **Connection Tab**:
   - Host: `postgres.trussinet.svc.cluster.local`
   - Port: `5432`
   - Database: `acapy_wallet`
   - Username: `trueindypostgres`
   - Password**: `trueindy9095`
4. Click "Save"

**View**:
- Agent wallets
- Stored credentials
- DIDs and keys
- Connection records

---

## 🔧 API Endpoints

### Issuer Agent
- **Admin API**: http://34.180.33.241:8031
- **Inbound (DIDComm)**: http://34.180.33.241:8030
- **Status**: http://34.180.33.241:8031/status

### Holder Agent
- **Admin API**: http://34.47.210.81:8041
- **Inbound (DIDComm)**: http://34.47.210.81:8040
- **Status**: http://34.47.210.81:8041/status

### Verifier Agent
- **Admin API**: http://34.180.8.75:8051
- **Inbound (DIDComm)**: http://34.180.8.75:8050
- **Status**: http://34.180.8.75:8051/status

---

## 🧪 Quick Tests

### Test 1: Check All Agents Are Running

Open in browser or curl:
```bash
curl http://34.180.33.241:8031/status
curl http://34.47.210.81:8041/status
curl http://34.180.8.75:8051/status
```

Expected: `{"version": "1.3.3", ...}`

---

### Test 2: Browse the Ledger

1. Open: http://34.93.169.135:9000
2. Click **"Domain"** tab to see DIDs
3. Click **"Pool"** tab to see validator nodes
4. You should see 4 validator nodes listed

---

### Test 3: Create and Register a DID

**Using Swagger UI**:

1. Open **Issuer Swagger**: http://34.180.33.241:8031/api/doc

2. **Create DID**:
   - Find `POST /wallet/did/create`
   - Click "Try it out"
   - Paste:
     ```json
     {
       "method": "sov",
       "options": {
         "key_type": "ed25519"
       }
     }
     ```
   - Click "Execute"
   - **Copy** the `did` and `verkey` from response

3. **Register on Ledger**:
   - Find `POST /ledger/register-nym`
   - Click "Try it out"
   - Paste (replace with your values):
     ```json
     {
       "did": "YOUR_DID_HERE",
       "verkey": "YOUR_VERKEY_HERE",
       "alias": "Test Issuer",
       "role": "ENDORSER"
     }
     ```
   - Click "Execute"

4. **Verify on Explorer**:
   - Go to: http://34.93.169.135:9000
   - Click "Domain" tab
   - You should see your new DID listed!

---

### Test 4: View Database in pgAdmin

1. Open: http://34.47.139.92
2. Login with credentials above
3. Add PostgreSQL server (see credentials above)
4. Navigate to:
   - Server → TruSSINet PostgreSQL → Databases → acapy_wallet → Schemas → public → Tables
5. Right-click on `items` table → View/Edit Data → All Rows
6. You'll see wallet items (DIDs, keys, etc.)

---

## 📝 Environment File

All configuration is stored in: **`.env`** file

To view:
```bash
cat c:\Users\pallavi\Downloads\k8s\k8s\.env
```

---

## 🔑 All Credentials (Quick Reference)

### PostgreSQL
- **User**: `trueindypostgres`
- **Password**: `trueindy9095`
- **Database**: `acapy_wallet`

### pgAdmin
- **Email**: `admin@example.com`
- **Password**: `PgAdmin2024Secure!`

### Agent Wallet Keys
- **Issuer**: `issuer123key`
- **Holder**: `holder123key`
- **Verifier**: `verifier123key`

---

## 📊 System Status

Check all pods:
```bash
kubectl get pods -n trussinet
```

Expected output:
```
NAME                              READY   STATUS    RESTARTS   AGE
holder-agent-xxx                  1/1     Running   0          XXm
issuer-agent-xxx                  1/1     Running   0          XXm
verifier-agent-xxx                1/1     Running   0          XXm
ledger-explorer-xxx               1/1     Running   0          XXm
pgadmin-xxx                       1/1     Running   0          XXh
postgres-0                        1/1     Running   0          XXh
indy-node1-0                      1/1     Running   0          XXh
indy-node2-0                      1/1     Running   0          XXh
indy-node3-0                      1/1     Running   0          XXh
indy-node4-0                      1/1     Running   0          XXh
indy-cli-xxx                      1/1     Running   0          XXh
```

---

## 🎯 Summary

✅ **Blockchain**: 4-node Hyperledger Indy network (same as GitHub repo)
✅ **Agents**: ACA-Py v1.3.3 (Issuer, Holder, Verifier)
✅ **Database**: PostgreSQL with pgAdmin UI
✅ **Explorer**: VON Network ledger browser
✅ **Configuration**: .env file created

**Everything is ready for testing!** 🚀

---

## 📚 Related Files

- **`.env`** - All environment variables
- **`ACCESS_GUIDE.md`** - Detailed access guide
- **`SWAGGER_ACCESS.md`** - Swagger UI guide
- **`VERIFICATION_GUIDE.md`** - System verification tests
- **`01-secrets.yaml`** - Kubernetes secrets
- **`COMPARISON_GITHUB_vs_CURRENT.md`** - Comparison with GitHub repo
