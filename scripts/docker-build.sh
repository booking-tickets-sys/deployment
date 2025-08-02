#!/bin/bash

# Docker build script for Booking Tickets System
# This script builds Docker images for all services

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
REGISTRY=""
TAG="latest"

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

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --registry)
            REGISTRY="$2"
            shift 2
            ;;
        --tag)
            TAG="$2"
            shift 2
            ;;
        --help)
            echo "Usage: $0 [--registry REGISTRY] [--tag TAG]"
            echo "  --registry: Docker registry (e.g., docker.io/username)"
            echo "  --tag: Image tag (default: latest)"
            exit 0
            ;;
        *)
            print_error "Unknown option: $1"
            exit 1
            ;;
    esac
done

echo -e "${BLUE}🐳 Building Docker Images for Booking Tickets System${NC}"
echo "======================================================"

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    print_error "Docker is not installed. Please install Docker first."
    exit 1
fi

# Build API Gateway
print_status "Building API Gateway image..."
cd ../apigw
docker build -t ${REGISTRY}api-gateway:${TAG} .
print_status "API Gateway image built successfully"

# Build User Service
print_status "Building User Service image..."
cd ../user-svc
docker build -t ${REGISTRY}user-svc:${TAG} .
print_status "User Service image built successfully"

# Go back to deployment directory
cd ../deployment

# Show built images
print_status "Docker images built successfully!"
echo ""
echo -e "${BLUE}📦 Built Images:${NC}"
docker images | grep -E "(api-gateway|user-svc)"

# Push images if registry is specified
if [ -n "$REGISTRY" ]; then
    echo ""
    print_warning "Registry specified. Pushing images..."
    
    print_status "Pushing API Gateway image..."
    docker push ${REGISTRY}api-gateway:${TAG}
    
    print_status "Pushing User Service image..."
    docker push ${REGISTRY}user-svc:${TAG}
    
    print_status "Images pushed successfully!"
fi

echo ""
print_status "Docker build script completed!" 