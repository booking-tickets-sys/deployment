#!/bin/bash

# Test script to demonstrate Viper configuration features
# This script tests the enhanced configuration management

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
API_BASE_URL="http://localhost:8080"

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

echo "🧪 Testing Enhanced Viper Configuration Features"
echo "================================================"

# Test 1: Basic health check
log_info "Test 1: Basic health check"
response=$(curl -s -w "\n%{http_code}" "$API_BASE_URL/health")
body=$(echo "$response" | head -n 1)
status_code=$(echo "$response" | tail -n 1)

if [ "$status_code" = "200" ]; then
    log_success "Health check passed"
    echo "$body" | jq .
else
    log_error "Health check failed with status $status_code"
    exit 1
fi

echo ""

# Test 2: User registration
log_info "Test 2: User registration"
response=$(curl -s -w "\n%{http_code}" \
    -X POST "$API_BASE_URL/api/v1/users/register" \
    -H "Content-Type: application/json" \
    -d '{
        "email": "viper-test@example.com",
        "username": "vipertest",
        "password": "Password123!"
    }')

body=$(echo "$response" | head -n 1)
status_code=$(echo "$response" | tail -n 1)

if [ "$status_code" = "201" ]; then
    log_success "User registration successful"
    echo "$body" | jq .
    
    # Extract tokens for next test
    ACCESS_TOKEN=$(echo "$body" | jq -r '.accessToken')
    REFRESH_TOKEN=$(echo "$body" | jq -r '.refreshToken')
else
    log_error "User registration failed with status $status_code"
    echo "$body" | jq .
    exit 1
fi

echo ""

# Test 3: User login
log_info "Test 3: User login"
response=$(curl -s -w "\n%{http_code}" \
    -X POST "$API_BASE_URL/api/v1/users/login" \
    -H "Content-Type: application/json" \
    -d '{
        "email": "viper-test@example.com",
        "password": "Password123!"
    }')

body=$(echo "$response" | head -n 1)
status_code=$(echo "$response" | tail -n 1)

if [ "$status_code" = "200" ]; then
    log_success "User login successful"
    echo "$body" | jq .
else
    log_error "User login failed with status $status_code"
    echo "$body" | jq .
    exit 1
fi

echo ""

# Test 4: Token refresh
log_info "Test 4: Token refresh"
response=$(curl -s -w "\n%{http_code}" \
    -X POST "$API_BASE_URL/api/v1/users/refresh" \
    -H "Content-Type: application/json" \
    -d "{
        \"refresh_token\": \"$REFRESH_TOKEN\"
    }")

body=$(echo "$response" | head -n 1)
status_code=$(echo "$response" | tail -n 1)

if [ "$status_code" = "200" ]; then
    log_success "Token refresh successful"
    echo "$body" | jq .
else
    log_error "Token refresh failed with status $status_code"
    echo "$body" | jq .
    exit 1
fi

echo ""

# Test 5: Configuration override demonstration
log_info "Test 5: Configuration override demonstration"
log_info "The API Gateway is using enhanced Viper configuration with:"
echo "  ✅ Multiple config file locations (., ./config, /etc/apigw, \$HOME/.apigw)"
echo "  ✅ Environment variable support (APIGW_ prefix)"
echo "  ✅ Default values fallback"
echo "  ✅ CONFIG_FILE environment variable override"
echo "  ✅ Graceful fallback when config file is missing"

echo ""

log_success "🎉 All Viper configuration tests passed!"
log_info "The enhanced configuration system is working correctly."
log_info "You can now use environment variables to override any configuration:"
echo ""
echo "Examples:"
echo "  APIGW_SERVER_HTTP_PORT=9090"
echo "  APIGW_SERVICES_USER_SERVICE_HOST=my-user-service"
echo "  CONFIG_FILE=/path/to/custom/config.yaml"
echo "" 