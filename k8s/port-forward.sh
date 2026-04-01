#!/bin/bash
# =============================================================================
# TruSSINet Port Forwarding Script
# Use this on Windows/Docker to access services via localhost
# =============================================================================

echo "Starting port forwarding for TruSSINet services..."
echo ""
echo "Access URLs:"
echo "  PgAdmin          → http://localhost:8080"
echo "  Issuer Admin     → http://localhost:8031"
echo "  Holder Admin     → http://localhost:8041"
echo "  Verifier Admin   → http://localhost:8051"
echo "  Tails Server     → http://localhost:6543"
echo ""
echo "Press Ctrl+C to stop all port forwards"
echo ""

# Port forward all services in background
kubectl port-forward -n trussinet svc/pgadmin 8080:80 &
kubectl port-forward -n trussinet svc/issuer-agent 8031:8031 &
kubectl port-forward -n trussinet svc/holder-agent 8041:8041 &
kubectl port-forward -n trussinet svc/verifier-agent 8051:8051 &
kubectl port-forward -n trussinet svc/tails-server 6543:6543 &

# Wait for all background jobs
wait
