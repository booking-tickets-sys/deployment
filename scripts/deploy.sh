#!/bin/bash

# Deployment script for Booking Tickets System
# This script deploys the entire system to Kubernetes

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

echo -e "${BLUE}🚀 Deploying Booking Tickets System to Kubernetes${NC}"
echo "=================================================="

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

# Check if kustomize is installed
if ! command -v kustomize &> /dev/null; then
    print_warning "kustomize is not installed. Installing kustomize..."
    if [[ "$OSTYPE" == "darwin"* ]]; then
        brew install kustomize
    else
        curl -s "https://raw.githubusercontent.com/kubernetes-sigs/kustomize/master/hack/install_kustomize.sh" | bash
    fi
fi

# Create namespace
print_status "Creating namespace: $NAMESPACE"
kubectl apply -f $K8S_DIR/namespace.yaml

# Wait for namespace to be ready
kubectl wait --for=condition=Active namespace/$NAMESPACE --timeout=30s

# Deploy PostgreSQL
print_status "Deploying PostgreSQL..."
kubectl apply -f $K8S_DIR/postgres-pvc.yaml
kubectl apply -f $K8S_DIR/postgres-deployment.yaml
kubectl apply -f $K8S_DIR/postgres-service.yaml

# Wait for PostgreSQL to be ready
print_status "Waiting for PostgreSQL to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/postgres -n $NAMESPACE

# Deploy User Service
print_status "Deploying User Service..."
kubectl apply -f $K8S_DIR/user-svc-configmap.yaml
kubectl apply -f $K8S_DIR/user-svc-deployment.yaml
kubectl apply -f $K8S_DIR/user-svc-service.yaml

# Wait for User Service to be ready
print_status "Waiting for User Service to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/user-svc -n $NAMESPACE

# Deploy API Gateway
print_status "Deploying API Gateway..."
kubectl apply -f $K8S_DIR/api-gateway-configmap.yaml
kubectl apply -f $K8S_DIR/api-gateway-deployment.yaml
kubectl apply -f $K8S_DIR/api-gateway-service.yaml

# Wait for API Gateway to be ready
print_status "Waiting for API Gateway to be ready..."
kubectl wait --for=condition=available --timeout=300s deployment/api-gateway -n $NAMESPACE

# Deploy Ingress (optional)
if [ "$1" == "--with-ingress" ]; then
    print_status "Deploying Ingress..."
    kubectl apply -f $K8S_DIR/ingress.yaml
fi

# Show deployment status
print_status "Deployment completed successfully!"
echo ""
echo -e "${BLUE}📊 Deployment Status:${NC}"
kubectl get pods -n $NAMESPACE
echo ""
echo -e "${BLUE}🌐 Services:${NC}"
kubectl get services -n $NAMESPACE
echo ""
echo -e "${BLUE}🔗 Access Information:${NC}"
echo "API Gateway (ClusterIP): kubectl port-forward -n $NAMESPACE svc/api-gateway-service 8080:80"
echo "API Gateway (LoadBalancer): kubectl get svc api-gateway-external -n $NAMESPACE"
echo "User Service (gRPC): kubectl port-forward -n $NAMESPACE svc/user-svc-service 9090:9090"
echo "PostgreSQL: kubectl port-forward -n $NAMESPACE svc/postgres-service 5432:5432"
echo ""
print_status "Deployment script completed!" 