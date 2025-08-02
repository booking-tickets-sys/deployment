#!/bin/bash

# Undeployment script for Booking Tickets System
# This script removes all resources from Kubernetes

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
NAMESPACE="booking-tickets"
K8S_DIR="./k8s"

echo -e "${BLUE}🗑️  Undeploying Booking Tickets System from Kubernetes${NC}"
echo "========================================================"

# Function to print colored output
print_status() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Check if kubectl is installed
if ! command -v kubectl &> /dev/null; then
    print_error "kubectl is not installed. Please install kubectl first."
    exit 1
fi

# Confirm deletion
echo -e "${YELLOW}⚠️  This will delete all resources in the '$NAMESPACE' namespace.${NC}"
read -p "Are you sure you want to continue? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    print_warning "Undeployment cancelled."
    exit 0
fi

# Delete Ingress first
print_status "Deleting Ingress..."
kubectl delete -f $K8S_DIR/ingress.yaml --ignore-not-found=true

# Delete API Gateway
print_status "Deleting API Gateway..."
kubectl delete -f $K8S_DIR/api-gateway-deployment.yaml --ignore-not-found=true
kubectl delete -f $K8S_DIR/api-gateway-service.yaml --ignore-not-found=true
kubectl delete -f $K8S_DIR/api-gateway-configmap.yaml --ignore-not-found=true

# Delete User Service
print_status "Deleting User Service..."
kubectl delete -f $K8S_DIR/user-svc-deployment.yaml --ignore-not-found=true
kubectl delete -f $K8S_DIR/user-svc-service.yaml --ignore-not-found=true
kubectl delete -f $K8S_DIR/user-svc-configmap.yaml --ignore-not-found=true

# Delete PostgreSQL
print_status "Deleting PostgreSQL..."
kubectl delete -f $K8S_DIR/postgres-deployment.yaml --ignore-not-found=true
kubectl delete -f $K8S_DIR/postgres-service.yaml --ignore-not-found=true

# Wait for pods to be terminated
print_status "Waiting for pods to be terminated..."
kubectl wait --for=delete pod -l app=api-gateway -n $NAMESPACE --timeout=60s --ignore-not-found=true
kubectl wait --for=delete pod -l app=user-svc -n $NAMESPACE --timeout=60s --ignore-not-found=true
kubectl wait --for=delete pod -l app=postgres -n $NAMESPACE --timeout=60s --ignore-not-found=true

# Delete PVC (this will delete the data)
if [ "$1" == "--delete-data" ]; then
    print_warning "Deleting PostgreSQL PVC (this will delete all data)..."
    kubectl delete -f $K8S_DIR/postgres-pvc.yaml --ignore-not-found=true
else
    print_status "PostgreSQL PVC preserved. Use --delete-data flag to delete data."
fi

# Delete namespace
print_status "Deleting namespace: $NAMESPACE"
kubectl delete namespace $NAMESPACE --ignore-not-found=true

print_status "Undeployment completed successfully!"
echo ""
echo -e "${BLUE}📊 Remaining resources:${NC}"
kubectl get all -n $NAMESPACE --ignore-not-found=true
echo ""
print_status "Undeployment script completed!" 