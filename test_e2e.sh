#!/bin/bash

# End-to-End Test Script for Booking Tickets System
# Tests the complete flow from API Gateway to User Service
# Usage: 
#   ./test_e2e.sh              # Start services and run tests
#   ./test_e2e.sh --no-start   # Run tests assuming services are already running

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
API_BASE_URL="http://localhost:8080"
USER_SVC_URL="localhost:9090"
POSTGRES_URL="localhost:5432"
COMPOSE_FILE="docker-compose.yml"

# Parse command line arguments
START_SERVICES=true
if [[ "$1" == "--no-start" ]]; then
    START_SERVICES=false
fi

# Test data
TEST_EMAIL="test@example.com"
TEST_USERNAME="testuser"
TEST_PASSWORD="password123"
TEST_EMAIL_2="test2@example.com"
TEST_USERNAME_2="testuser2"

# Global variables to store test results
REGISTER_RESPONSE=""
LOGIN_RESPONSE=""
ACCESS_TOKEN=""
REFRESH_TOKEN=""
USER_ID=""

# Helper functions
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

wait_for_service() {
    local service=$1
    local url=$2
    local max_attempts=30
    local attempt=1
    
    log_info "Waiting for $service to be ready..."
    
    while [ $attempt -le $max_attempts ]; do
        if curl -s "$url" > /dev/null 2>&1; then
            log_success "$service is ready!"
            return 0
        fi
        
        log_info "Attempt $attempt/$max_attempts: $service not ready yet, waiting..."
        sleep 2
        attempt=$((attempt + 1))
    done
    
    log_error "$service failed to start within expected time"
    return 1
}

wait_for_grpc_service() {
    local service=$1
    local host=$2
    local port=$3
    local max_attempts=30
    local attempt=1
    
    log_info "Waiting for $service (gRPC) to be ready..."
    
    while [ $attempt -le $max_attempts ]; do
        if timeout 5 bash -c "</dev/tcp/$host/$port" 2>/dev/null; then
            log_success "$service (gRPC) is ready!"
            return 0
        fi
        
        log_info "Attempt $attempt/$max_attempts: $service not ready yet, waiting..."
        sleep 2
        attempt=$((attempt + 1))
    done
    
    log_error "$service failed to start within expected time"
    return 1
}

extract_json_value() {
    local json=$1
    local key=$2
    echo "$json" | jq -r ".$key" 2>/dev/null || echo ""
}

test_health_endpoint() {
    log_info "Testing API Gateway health endpoint..."
    
    local response=$(curl -s -w "\n%{http_code}" "$API_BASE_URL/health")
    local body=$(echo "$response" | head -n 1)
    local status_code=$(echo "$response" | tail -n 1)
    
    if [ "$status_code" = "200" ]; then
        log_success "Health check passed"
        echo "$body" | jq .
    else
        log_error "Health check failed with status $status_code"
        return 1
    fi
}

test_user_registration() {
    log_info "Testing user registration..."
    
    local response=$(curl -s -w "\n%{http_code}" \
        -X POST "$API_BASE_URL/api/v1/auth/register" \
        -H "Content-Type: application/json" \
        -d "{
            \"email\": \"$TEST_EMAIL\",
            \"username\": \"$TEST_USERNAME\",
            \"password\": \"$TEST_PASSWORD\"
        }")
    
    local body=$(echo "$response" | head -n 1)
    local status_code=$(echo "$response" | tail -n 1)
    
    if [ "$status_code" = "201" ]; then
        log_success "User registration successful"
        USER_ID=$(extract_json_value "$body" "user.id")
        ACCESS_TOKEN=$(extract_json_value "$body" "access_token")
        REFRESH_TOKEN=$(extract_json_value "$body" "refresh_token")
        echo "$body" | jq .
    else
        log_error "User registration failed with status $status_code"
        echo "$body" | jq .
        return 1
    fi
}

test_user_login() {
    log_info "Testing user login..."
    
    local response=$(curl -s -w "\n%{http_code}" \
        -X POST "$API_BASE_URL/api/v1/auth/login" \
        -H "Content-Type: application/json" \
        -d "{
            \"email\": \"$TEST_EMAIL\",
            \"password\": \"$TEST_PASSWORD\"
        }")
    
    local body=$(echo "$response" | head -n 1)
    local status_code=$(echo "$response" | tail -n 1)
    
    if [ "$status_code" = "200" ]; then
        log_success "User login successful"
        ACCESS_TOKEN=$(extract_json_value "$body" "access_token")
        REFRESH_TOKEN=$(extract_json_value "$body" "refresh_token")
        echo "$body" | jq .
    else
        log_error "User login failed with status $status_code"
        echo "$body" | jq .
        return 1
    fi
}

test_token_refresh() {
    log_info "Testing token refresh..."
    
    local response=$(curl -s -w "\n%{http_code}" \
        -X POST "$API_BASE_URL/api/v1/auth/refresh" \
        -H "Content-Type: application/json" \
        -d "{
            \"refresh_token\": \"$REFRESH_TOKEN\"
        }")
    
    local body=$(echo "$response" | head -n 1)
    local status_code=$(echo "$response" | tail -n 1)
    
    if [ "$status_code" = "200" ]; then
        log_success "Token refresh successful"
        ACCESS_TOKEN=$(extract_json_value "$body" "access_token")
        echo "$body" | jq .
    else
        log_error "Token refresh failed with status $status_code"
        echo "$body" | jq .
        return 1
    fi
}

test_duplicate_registration() {
    log_info "Testing duplicate user registration (should fail)..."
    
    local response=$(curl -s -w "\n%{http_code}" \
        -X POST "$API_BASE_URL/api/v1/auth/register" \
        -H "Content-Type: application/json" \
        -d "{
            \"email\": \"$TEST_EMAIL\",
            \"username\": \"$TEST_USERNAME\",
            \"password\": \"$TEST_PASSWORD\"
        }")
    
    local body=$(echo "$response" | head -n 1)
    local status_code=$(echo "$response" | tail -n 1)
    
    if [ "$status_code" != "201" ]; then
        log_success "Duplicate registration correctly rejected"
        echo "$body" | jq .
    else
        log_error "Duplicate registration should have failed"
        echo "$body" | jq .
        return 1
    fi
}

test_second_user_registration() {
    log_info "Testing second user registration..."
    
    local response=$(curl -s -w "\n%{http_code}" \
        -X POST "$API_BASE_URL/api/v1/auth/register" \
        -H "Content-Type: application/json" \
        -d "{
            \"email\": \"$TEST_EMAIL_2\",
            \"username\": \"$TEST_USERNAME_2\",
            \"password\": \"$TEST_PASSWORD\"
        }")
    
    local body=$(echo "$response" | head -n 1)
    local status_code=$(echo "$response" | tail -n 1)
    
    if [ "$status_code" = "201" ]; then
        log_success "Second user registration successful"
        echo "$body" | jq .
    else
        log_error "Second user registration failed with status $status_code"
        echo "$body" | jq .
        return 1
    fi
}

test_invalid_login() {
    log_info "Testing invalid login (should fail)..."
    
    local response=$(curl -s -w "\n%{http_code}" \
        -X POST "$API_BASE_URL/api/v1/auth/login" \
        -H "Content-Type: application/json" \
        -d "{
            \"email\": \"$TEST_EMAIL\",
            \"password\": \"wrongpassword\"
        }")
    
    local body=$(echo "$response" | head -n 1)
    local status_code=$(echo "$response" | tail -n 1)
    
    if [ "$status_code" != "200" ]; then
        log_success "Invalid login correctly rejected"
        echo "$body" | jq .
    else
        log_error "Invalid login should have failed"
        echo "$body" | jq .
        return 1
    fi
}

test_invalid_refresh_token() {
    log_info "Testing invalid refresh token (should fail)..."
    
    local response=$(curl -s -w "\n%{http_code}" \
        -X POST "$API_BASE_URL/api/v1/auth/refresh" \
        -H "Content-Type: application/json" \
        -d "{
            \"refresh_token\": \"invalid-token\"
        }")
    
    local body=$(echo "$response" | head -n 1)
    local status_code=$(echo "$response" | tail -n 1)
    
    if [ "$status_code" != "200" ]; then
        log_success "Invalid refresh token correctly rejected"
        echo "$body" | jq .
    else
        log_error "Invalid refresh token should have failed"
        echo "$body" | jq .
        return 1
    fi
}

test_cleanup_expired_tokens() {
    log_info "Testing cleanup of expired tokens..."
    
    # This is a placeholder for future token cleanup testing
    log_success "Token cleanup test completed (placeholder)"
}

cleanup() {
    if [ "$START_SERVICES" = true ]; then
        log_info "Cleaning up test data..."
        
        # Stop and remove containers
        docker compose -f "$COMPOSE_FILE" down -v
        
        log_success "Cleanup completed"
    else
        log_info "Skipping cleanup (services were not started by this script)"
    fi
}

# Main test execution
main() {
    if [ "$START_SERVICES" = true ]; then
        echo -e "${BLUE}🚀 Starting End-to-End Test for Booking Tickets System${NC}"
        echo "=================================================="
        echo ""
        
        # Check if jq is installed
        if ! command -v jq &> /dev/null; then
            log_error "jq is required but not installed. Please install jq first."
            exit 1
        fi
        
        # Check if docker is available
        if ! command -v docker &> /dev/null; then
            log_error "docker is required but not installed. Please install docker first."
            exit 1
        fi
        
        # Set up cleanup on exit
        trap cleanup EXIT
        
        # Start services
        log_info "Starting services with docker compose..."
        docker compose -f "$COMPOSE_FILE" up -d
        
        # Wait for services to be ready
        wait_for_service "PostgreSQL" "http://$POSTGRES_URL"
        wait_for_grpc_service "User Service" "$USER_SVC_URL" "9090"
        wait_for_service "API Gateway" "$API_BASE_URL/health"
        
        echo ""
        log_success "All services are ready! Starting tests..."
        echo ""
    else
        echo -e "${BLUE}🧪 Running Endpoint Tests (services already running)${NC}"
        echo "=================================================="
        echo ""
        
        # Check if jq is installed
        if ! command -v jq &> /dev/null; then
            log_error "jq is required but not installed. Please install jq first."
            exit 1
        fi
        
        # Check if API gateway is accessible
        if ! curl -s "$API_BASE_URL/health" > /dev/null 2>&1; then
            log_error "API Gateway is not accessible at $API_BASE_URL"
            log_info "Please make sure the services are running:"
            log_info "1. Start with docker-compose: cd deployment && docker-compose up -d"
            log_info "2. Or start services individually"
            exit 1
        fi
        
        echo ""
        log_success "API Gateway is accessible! Starting tests..."
        echo ""
    fi
    
    # Run tests
    test_health_endpoint
    echo ""
    
    test_user_registration
    echo ""
    
    test_user_login
    echo ""
    
    test_token_refresh
    echo ""
    
    test_duplicate_registration
    echo ""
    
    test_second_user_registration
    echo ""
    
    test_invalid_login
    echo ""
    
    test_invalid_refresh_token
    echo ""
    
    test_cleanup_expired_tokens
    echo ""
    
    echo -e "${GREEN}✅ All tests completed successfully!${NC}"
    echo ""
    log_success "End-to-end test passed! The system is working correctly."
}

# Run the main function
main "$@" 