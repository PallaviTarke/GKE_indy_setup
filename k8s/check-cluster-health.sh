#!/bin/bash
# Complete Cluster Health Check Script
# Usage: bash check-cluster-health.sh

echo "=========================================="
echo "GKE Cluster Health Check"
echo "=========================================="
echo ""

echo "1. Cluster Nodes:"
kubectl get nodes
echo ""

echo "2. Node Resource Usage:"
kubectl top nodes
echo ""

echo "3. All Pods Status:"
kubectl get pods -n trussinet
echo ""

echo "4. Pod Resource Usage:"
kubectl top pods -n trussinet
echo ""

echo "5. Services Status:"
kubectl get svc -n trussinet
echo ""

echo "6. Ingress Status:"
kubectl get ingress -n trussinet
echo ""

echo "7. PVC Status:"
kubectl get pvc -n trussinet
echo ""

echo "8. Recent Events (Last 20):"
kubectl get events -n trussinet --sort-by='.lastTimestamp' | tail -20
echo ""

echo "9. Failed/Error Events:"
kubectl get events --all-namespaces | grep -i "failed\|error" | tail -20
echo ""

echo "10. Component Status:"
kubectl get componentstatuses
echo ""

echo "=========================================="
echo "Health Check Complete"
echo "=========================================="
