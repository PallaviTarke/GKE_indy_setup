# Free Domain Options (No Purchase Required)

## You Want: Domain Names WITHOUT Buying a Domain

```
❌ Don't want: http://34.180.33.241:8031
❌ Don't want: Buy domain ($12/year)
✅ Want: http://issuer.something.free/api/doc
```

**Good news**: There are FREE options! 🎉

---

## Option 1: **nip.io** (RECOMMENDED - Easiest!)

### What is nip.io?

**Free wildcard DNS service** that automatically resolves `*.IP.nip.io` to that IP address.

### How It Works

```
issuer.35.200.1.1.nip.io  →  Resolves to: 35.200.1.1
holder.35.200.1.1.nip.io  →  Resolves to: 35.200.1.1
```

**Magic**: You don't need to register anything - it just works!

### Your URLs Would Be:

```
http://issuer.35.200.1.1.nip.io/api/doc
http://holder.35.200.1.1.nip.io/api/doc
http://verifier.35.200.1.1.nip.io/api/doc
http://pgadmin.35.200.1.1.nip.io
http://explorer.35.200.1.1.nip.io
```

### Setup Steps:

**Step 1**: Install Ingress Controller

```bash
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm install nginx-ingress ingress-nginx/ingress-nginx \
  --namespace ingress-nginx --create-namespace \
  --set controller.service.type=LoadBalancer
```

**Step 2**: Get your Ingress IP

```bash
kubectl get svc -n ingress-nginx nginx-ingress-ingress-nginx-controller

# Example output:
# EXTERNAL-IP: 35.200.1.1
```

**Step 3**: Create Ingress (using your IP)

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: trussinet-ingress
  namespace: trussinet
spec:
  ingressClassName: nginx
  rules:
  # Replace 35.200.1.1 with YOUR actual Ingress IP
  - host: issuer.35.200.1.1.nip.io
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: issuer-agent
            port:
              number: 8031

  - host: holder.35.200.1.1.nip.io
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: holder-agent
            port:
              number: 8041

  - host: verifier.35.200.1.1.nip.io
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: verifier-agent
            port:
              number: 8051

  - host: pgadmin.35.200.1.1.nip.io
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: pgadmin
            port:
              number: 80

  - host: explorer.35.200.1.1.nip.io
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: ledger-explorer
            port:
              number: 9000
```

**Step 4**: Apply and test!

```bash
kubectl apply -f ingress.yaml

# Test it
curl http://issuer.35.200.1.1.nip.io/status
```

### ✅ Pros:
- ✅ **100% Free**
- ✅ **No registration** required
- ✅ Works immediately
- ✅ No IP addresses in URLs
- ✅ Supports subdomains

### ❌ Cons:
- ❌ URLs are long (`issuer.35.200.1.1.nip.io`)
- ❌ Cannot get free HTTPS (Let's Encrypt won't issue for .nip.io)
- ❌ If IP changes, URLs change too
- ❌ Not professional-looking

---

## Option 2: **sslip.io** (Alternative to nip.io)

### Same as nip.io but different service

```
issuer.35-200-1-1.sslip.io  →  35.200.1.1
holder.35-200-1-1.sslip.io  →  35.200.1.1
```

**Note**: Uses dashes (`-`) instead of dots (`.`) in the IP!

### Setup:

Same as nip.io, just use `sslip.io` instead:

```yaml
- host: issuer.35-200-1-1.sslip.io
```

### ✅ Pros:
- Same as nip.io
- Slightly shorter URLs

### ❌ Cons:
- Same as nip.io

---

## Option 3: **Cloudflare Tunnel** (FREE Subdomain!)

### What is it?

**Cloudflare Tunnel** (formerly Argo Tunnel) gives you a **FREE subdomain** like:
```
issuer-trussinet.your-tunnel.trycloudflare.com
```

### How It Works:

```
Internet
   ↓
Cloudflare Tunnel (free subdomain)
   ↓
Your Kubernetes cluster
```

**No inbound firewall rules needed!** Tunnel connects outbound from your cluster.

### Your URLs:

```
https://issuer-trussinet.your-tunnel.trycloudflare.com
https://holder-trussinet.your-tunnel.trycloudflare.com
https://verifier-trussinet.your-tunnel.trycloudflare.com
```

### Setup Steps:

**Step 1**: Install cloudflared in your cluster

```bash
kubectl create namespace cloudflare

# Deploy cloudflared
cat <<EOF | kubectl apply -f -
apiVersion: apps/v1
kind: Deployment
metadata:
  name: cloudflared
  namespace: cloudflare
spec:
  replicas: 1
  selector:
    matchLabels:
      app: cloudflared
  template:
    metadata:
      labels:
        app: cloudflared
    spec:
      containers:
      - name: cloudflared
        image: cloudflare/cloudflared:latest
        args:
        - tunnel
        - --no-autoupdate
        - --url
        - http://issuer-agent.trussinet.svc.cluster.local:8031
EOF
```

**Step 2**: Get your free subdomain

When cloudflared starts, it will output:
```
https://random-name-123.trycloudflare.com is now online
```

### ✅ Pros:
- ✅ **100% Free**
- ✅ **FREE HTTPS** (automatic)
- ✅ Nice subdomain (not IP-based)
- ✅ DDoS protection (Cloudflare)
- ✅ No exposed ports needed
- ✅ Analytics included

### ❌ Cons:
- ❌ Subdomain is random unless you create Cloudflare account
- ❌ Need to run cloudflared daemon
- ⚠️ Free tunnel URL changes on restart (unless you configure named tunnel)

---

## Option 4: **Duck DNS** (Free + Custom!)

### What is Duck DNS?

**Free dynamic DNS** service where you can choose your own subdomain:

```
trussinet.duckdns.org  (your choice!)
```

### Your URLs:

```
http://trussinet.duckdns.org/issuer
http://trussinet.duckdns.org/holder
http://trussinet.duckdns.org/verifier
```

Or with subdomains:
```
http://issuer-trussinet.duckdns.org
http://holder-trussinet.duckdns.org
```

### Setup:

**Step 1**: Register at https://www.duckdns.org (free, no credit card)

**Step 2**: Create subdomain `trussinet` (or any name you want)

**Step 3**: Point it to your Ingress IP

```bash
# Get your Ingress IP
INGRESS_IP=$(kubectl get svc -n ingress-nginx nginx-ingress-ingress-nginx-controller -o jsonpath='{.status.loadBalancer.ingress[0].ip}')

# Update Duck DNS (via their API)
curl "https://www.duckdns.org/update?domains=trussinet&token=YOUR-TOKEN&ip=$INGRESS_IP"
```

**Step 4**: Use path-based routing in Ingress

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: trussinet-ingress
  namespace: trussinet
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /
spec:
  ingressClassName: nginx
  rules:
  - host: trussinet.duckdns.org
    http:
      paths:
      - path: /issuer
        pathType: Prefix
        backend:
          service:
            name: issuer-agent
            port:
              number: 8031
      - path: /holder
        pathType: Prefix
        backend:
          service:
            name: holder-agent
            port:
              number: 8041
      - path: /verifier
        pathType: Prefix
        backend:
          service:
            name: verifier-agent
            port:
              number: 8051
```

### ✅ Pros:
- ✅ **100% Free**
- ✅ **Custom subdomain** (you choose the name)
- ✅ Can get Let's Encrypt HTTPS
- ✅ More professional than nip.io
- ✅ Persistent (doesn't change)

### ❌ Cons:
- ⚠️ Requires signup (but free)
- ⚠️ Need to update IP if it changes (can automate)
- ⚠️ Path-based routing (`/issuer` not `issuer.domain.com`)

---

## Option 5: **FreeDNS** (Free Subdomain)

### What is it?

**Free DNS hosting** with many domain choices:

```
trussinet.mooo.com
trussinet.zapto.org
trussinet.ddns.net
... (50+ domains to choose from!)
```

### Setup:

**Step 1**: Register at https://freedns.afraid.org (free)

**Step 2**: Choose a subdomain from available domains

**Step 3**: Point to your Ingress IP

**Step 4**: Use in Ingress same as Duck DNS

### ✅ Pros:
- ✅ **100% Free**
- ✅ Many domain options
- ✅ Can get HTTPS with Let's Encrypt
- ✅ Subdomains supported

### ❌ Cons:
- ⚠️ Requires signup
- ⚠️ Interface is dated
- ⚠️ May have ads on website

---

## Option 6: **Ngrok** (Free Tier)

### What is it?

**Secure tunnels** with free subdomain:

```
https://random-name-123.ngrok-free.app
```

### Setup:

**Step 1**: Sign up at https://ngrok.com (free tier available)

**Step 2**: Deploy ngrok in cluster

```bash
helm repo add ngrok https://ngrok.github.io/kubernetes-ingress-controller
helm install ngrok-ingress-controller ngrok/kubernetes-ingress-controller \
  --namespace ngrok-ingress-controller --create-namespace \
  --set credentials.apiKey=YOUR_API_KEY \
  --set credentials.authtoken=YOUR_AUTH_TOKEN
```

**Step 3**: Create Ingress

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: trussinet-ingress
  namespace: trussinet
spec:
  ingressClassName: ngrok
  rules:
  - host: your-custom.ngrok-free.app
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: issuer-agent
            port:
              number: 8031
```

### ✅ Pros:
- ✅ **Free tier available**
- ✅ **FREE HTTPS** (automatic)
- ✅ Built-in security features
- ✅ Easy to use

### ❌ Cons:
- ⚠️ Free tier has limits
- ⚠️ Shows ngrok banner page first
- 💰 Better features require paid plan

---

## Comparison Table

| Option | Free | Custom Name | HTTPS | Professional | Signup Required |
|--------|------|-------------|-------|--------------|-----------------|
| **nip.io** | ✅ Yes | ❌ No (IP-based) | ❌ No | ❌ No | ✅ No |
| **sslip.io** | ✅ Yes | ❌ No (IP-based) | ❌ No | ❌ No | ✅ No |
| **Cloudflare Tunnel** | ✅ Yes | ⚠️ Random | ✅ Yes | ✅ Yes | ⚠️ Optional |
| **Duck DNS** | ✅ Yes | ✅ Yes | ✅ Yes | ⚠️ Medium | ⚠️ Yes |
| **FreeDNS** | ✅ Yes | ✅ Yes | ✅ Yes | ⚠️ Medium | ⚠️ Yes |
| **ngrok** | ⚠️ Limited | ⚠️ Random | ✅ Yes | ✅ Yes | ⚠️ Yes |

---

## My Recommendations

### 🏆 **Best for Quick Testing: nip.io**

**Why**:
- No signup
- Works in 5 minutes
- No configuration needed

**URL example**:
```
http://issuer.35.200.1.1.nip.io/api/doc
```

**Setup**:
```bash
# 1. Get Ingress IP
kubectl get svc -n ingress-nginx

# 2. Use IP.nip.io in your Ingress
# Done!
```

---

### 🥇 **Best for Development: Duck DNS**

**Why**:
- Custom name YOU choose
- Can get HTTPS
- Looks more professional
- Free forever

**URL example**:
```
https://trussinet.duckdns.org/issuer
```

**Setup time**: ~10 minutes (includes signup)

---

### 🌟 **Best for Production (Free): Cloudflare Tunnel**

**Why**:
- FREE HTTPS
- DDoS protection
- No exposed ports needed
- Professional

**URL example**:
```
https://trussinet-k8s.your-name.trycloudflare.com
```

---

## Quick Start Guide (nip.io - Easiest!)

Let me set this up for you right now with nip.io:

### Step 1: Install Ingress Controller

```bash
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update

helm install nginx-ingress ingress-nginx/ingress-nginx \
  --namespace ingress-nginx \
  --create-namespace \
  --set controller.service.type=LoadBalancer
```

### Step 2: Wait for External IP

```bash
# Wait ~2 minutes, then check:
kubectl get svc -n ingress-nginx nginx-ingress-ingress-nginx-controller

# Copy the EXTERNAL-IP (e.g., 35.200.1.1)
```

### Step 3: Create Ingress File

I can create this for you once you get the IP! Just tell me the Ingress IP and I'll generate the exact YAML file you need.

### Step 4: Change Services to ClusterIP

```bash
kubectl patch svc issuer-agent -n trussinet -p '{"spec":{"type":"ClusterIP"}}'
kubectl patch svc holder-agent -n trussinet -p '{"spec":{"type":"ClusterIP"}}'
kubectl patch svc verifier-agent -n trussinet -p '{"spec":{"type":"ClusterIP"}}'
kubectl patch svc pgadmin -n trussinet -p '{"spec":{"type":"ClusterIP"}}'
kubectl patch svc ledger-explorer -n trussinet -p '{"spec":{"type":"ClusterIP"}}'
```

### Step 5: Access Your Services!

```
http://issuer.YOUR-IP.nip.io/api/doc
http://holder.YOUR-IP.nip.io/api/doc
http://verifier.YOUR-IP.nip.io/api/doc
http://pgadmin.YOUR-IP.nip.io
http://explorer.YOUR-IP.nip.io
```

---

## Want Me to Set It Up?

If you want, I can:
1. ✅ Install Ingress controller for you
2. ✅ Get the IP
3. ✅ Create the Ingress YAML with nip.io domains
4. ✅ Change your services to ClusterIP
5. ✅ Give you the final URLs

**Just say "yes" and I'll do it!** 🚀

No domain purchase needed - completely FREE!
