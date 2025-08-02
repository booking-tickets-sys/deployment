# End-to-End Testing Guide

This guide explains how to run end-to-end tests for the Booking Tickets System, testing the complete flow from the API Gateway to the User Service.

## Overview

The end-to-end tests verify that:
- All services can start and communicate properly
- User registration and authentication work correctly
- Token refresh and revocation work as expected
- Error handling works properly
- The complete data flow from API Gateway → User Service → Database is functional

## Prerequisites

Before running the tests, make sure you have the following installed:

1. **Docker and Docker Compose**
   ```bash
   # Check if installed
   docker --version
   docker-compose --version
   ```

2. **jq** (for JSON parsing)
   ```bash
   # On macOS
   brew install jq
   
   # On Ubuntu/Debian
   sudo apt-get install jq
   
   # On CentOS/RHEL
   sudo yum install jq
   ```

3. **curl** (usually pre-installed)

## Test Scripts

There are two test scripts available:

### 1. Full End-to-End Test (`test_e2e.sh`)

This script:
- Starts all services using docker-compose
- Waits for services to be healthy
- Runs comprehensive tests
- Cleans up by stopping all services

**Usage:**
```bash
cd deployment
./test_e2e.sh
```

### 2. Endpoint Test (using `test_e2e.sh`)

This script can test endpoints when services are already running:

**Usage:**
```bash
cd deployment
./test_e2e.sh --no-start
```

This mode:
- Assumes services are already running
- Tests only the API endpoints
- Useful for quick testing during development

## Manual Testing Steps

If you prefer to test manually, follow these steps:

### 1. Start the Services

```bash
cd deployment
docker-compose up -d
```

Wait for all services to be healthy:
- PostgreSQL (port 5432)
- User Service (port 9090)
- API Gateway (port 8080)

### 2. Test the Health Endpoint

```bash
curl http://localhost:8080/health
```

Expected response:
```json
{
  "status": "ok",
  "service": "api-gateway"
}
```

### 3. Test User Registration

```bash
curl -X POST http://localhost:8080/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@example.com",
    "username": "testuser",
    "password": "password123"
  }'
```

Expected response (status 201):
```json
{
  "user": {
    "id": "uuid",
    "email": "test@example.com",
    "username": "testuser",
    "created_at": "2024-01-01T00:00:00Z",
    "updated_at": "2024-01-01T00:00:00Z"
  },
  "access_token": "jwt-token",
  "refresh_token": "refresh-token"
}
```

### 4. Test User Login

```bash
curl -X POST http://localhost:8080/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@example.com",
    "password": "password123"
  }'
```

Expected response (status 200):
```json
{
  "user": {
    "id": "uuid",
    "email": "test@example.com",
    "username": "testuser",
    "created_at": "2024-01-01T00:00:00Z",
    "updated_at": "2024-01-01T00:00:00Z"
  },
  "access_token": "jwt-token",
  "refresh_token": "refresh-token"
}
```

### 5. Test Token Refresh

```bash
curl -X POST http://localhost:8080/api/v1/auth/refresh \
  -H "Content-Type: application/json" \
  -d '{
    "refresh_token": "your-refresh-token-here"
  }'
```

Expected response (status 200):
```json
{
  "access_token": "new-jwt-token"
}
```

### 6. Test Duplicate Registration (Should Fail)

```bash
curl -X POST http://localhost:8080/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@example.com",
    "username": "testuser",
    "password": "password123"
  }'
```

Expected response (status 400 or 409):
```json
{
  "error": "user already exists"
}
```

### 7. Test Invalid Login (Should Fail)

```bash
curl -X POST http://localhost:8080/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "test@example.com",
    "password": "wrongpassword"
  }'
```

Expected response (status 401):
```json
{
  "error": "invalid credentials"
}
```

### 8. Test Cleanup Expired Tokens

```bash
curl -X POST http://localhost:8080/api/v1/admin/cleanup-tokens
```

Expected response (status 200):
```json
{
  "success": true,
  "message": "cleanup completed",
  "tokens_removed": 0
}
```

## Test Coverage

The end-to-end tests cover:

### ✅ Happy Path Tests
- [x] Health check endpoint
- [x] User registration
- [x] User login
- [x] Token refresh
- [x] Multiple user registrations
- [x] Cleanup expired tokens

### ✅ Error Handling Tests
- [x] Duplicate user registration
- [x] Invalid login credentials
- [x] Invalid refresh token
- [x] Malformed request data

### ✅ Integration Tests
- [x] API Gateway → User Service communication
- [x] User Service → Database communication
- [x] gRPC communication
- [x] HTTP to gRPC protocol translation

## Troubleshooting

### Common Issues

1. **Services not starting**
   ```bash
   # Check logs
   docker-compose logs
   
   # Check specific service
   docker-compose logs user-svc
   ```

2. **Port conflicts**
   ```bash
   # Check what's using the ports
   lsof -i :8080
   lsof -i :9090
   lsof -i :5432
   ```

3. **Database connection issues**
   ```bash
   # Check if PostgreSQL is running
   docker-compose ps postgres
   
   # Check database logs
   docker-compose logs postgres
   ```

4. **gRPC connection issues**
   ```bash
   # Check if user service is accessible
   grpcurl -plaintext localhost:9090 list
   ```

### Debug Mode

To run tests with more verbose output:

```bash
# Enable debug mode
export DEBUG=1
./test_e2e.sh
```

### Clean Start

If you encounter issues, try a clean start:

```bash
# Stop and remove everything
docker-compose down -v
docker system prune -f

# Rebuild and start
docker-compose up --build -d
```

## Performance Testing

For performance testing, you can use tools like:

```bash
# Test with Apache Bench
ab -n 1000 -c 10 -p test_data.json -T application/json http://localhost:8080/api/v1/auth/login

# Test with wrk
wrk -t12 -c400 -d30s http://localhost:8080/health
```

## Continuous Integration

These tests can be integrated into CI/CD pipelines:

```yaml
# Example GitHub Actions step
- name: Run E2E Tests
  run: |
    cd deployment
    chmod +x test_e2e.sh
    ./test_e2e.sh
```

## Monitoring

During testing, you can monitor:

- **API Gateway logs**: `docker-compose logs -f api-gateway`
- **User Service logs**: `docker-compose logs -f user-svc`
- **Database logs**: `docker-compose logs -f postgres`
- **Network traffic**: Use Docker network inspection tools

## Next Steps

After successful end-to-end testing:

1. **Load Testing**: Test with higher concurrent users
2. **Security Testing**: Test authentication and authorization
3. **Database Testing**: Test with larger datasets
4. **Integration Testing**: Test with other services in the system 