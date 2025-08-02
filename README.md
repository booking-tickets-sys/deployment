# 🎫 Booking Tickets System - Deployment Guide

This directory contains comprehensive deployment configurations for the Booking Tickets System, including Kubernetes manifests, Docker Compose setup, deployment scripts, and testing utilities.

## 📋 Table of Contents

- [📁 Directory Structure](#-directory-structure)
- [🚀 Quick Start](#-quick-start)
- [🧪 Testing](#-testing)
- [📋 Prerequisites](#-prerequisites)
- [🔧 Configuration](#-configuration)
- [🐳 Docker Images](#-docker-images)
- [☸️ Kubernetes Resources](#️-kubernetes-resources)
- [📊 Monitoring and Health Checks](#-monitoring-and-health-checks)
- [🔐 Security Considerations](#-security-considerations)
- [🚨 Troubleshooting](#-troubleshooting)
- [📈 Scaling](#-scaling)
- [🔄 CI/CD Integration](#-cicd-integration)
- [📚 Additional Resources](#-additional-resources)

## 📁 Directory Structure

```
deployment/
├── k8s/                    # Kubernetes manifests
│   ├── namespace.yaml      # Kubernetes namespace
│   ├── api-gateway-*.yaml  # API Gateway resources
│   ├── user-svc-*.yaml     # User Service resources
│   ├── postgres-*.yaml     # PostgreSQL resources
│   ├── ingress.yaml        # Ingress configuration
│   ├── kustomization.yaml  # Kustomize configuration
│   └── init.sql           # Database initialization
├── scripts/                # Deployment scripts
│   ├── deploy.sh          # Kubernetes deployment script
│   ├── undeploy.sh        # Kubernetes undeployment script
│   └── docker-build.sh    # Docker image build script
├── docker-compose.yml      # Local development setup
├── test_e2e.sh            # End-to-end testing script
├── test_viper_config.sh   # Viper configuration testing
├── E2E_TESTING.md         # End-to-end testing documentation
├── VIPER_CONFIG_TESTING.md # Viper configuration testing guide
├── DEPLOYMENT_SUMMARY.md  # Deployment overview
└── README.md              # This file
```

## 🚀 Quick Start

### Option 1: Local Development with Docker Compose

1. **Start all services locally:**
   ```bash
   cd deployment
   docker-compose up -d
   ```

2. **Access the services:**
   - API Gateway: http://localhost:8080
   - User Service (gRPC): localhost:9090
   - PostgreSQL: localhost:5432

3. **Run tests:**
   ```bash
   # Full end-to-end test (starts services automatically)
   ./test_e2e.sh
   
   # Test endpoints only (services must be running)
   ./test_e2e.sh --no-start
   
   # Test Viper configuration features
   ./test_viper_config.sh
   ```

4. **Stop services:**
   ```bash
   docker-compose down
   ```

### Option 2: Kubernetes Deployment

1. **Build Docker images:**
   ```bash
   cd deployment/scripts
   chmod +x *.sh
   ./docker-build.sh
   ```

2. **Deploy to Kubernetes:**
   ```bash
   ./deploy.sh
   ```

3. **Access the services:**
   ```bash
   # Port forward to access API Gateway
   kubectl port-forward -n booking-tickets svc/api-gateway-service 8080:80
   
   # Check service status
   kubectl get pods -n booking-tickets
   ```

4. **Undeploy:**
   ```bash
   # Undeploy (preserves data)
   ./undeploy.sh
   
   # Undeploy and delete all data
   ./undeploy.sh --delete-data
   ```

## 🧪 Testing

The deployment includes comprehensive testing utilities:

### Test Scripts

| Script | Purpose | Usage |
|--------|---------|-------|
| `test_e2e.sh` | Full end-to-end testing | `./test_e2e.sh` |
| `test_e2e.sh --no-start` | Test endpoints only | `./test_e2e.sh --no-start` |
| `test_viper_config.sh` | Viper configuration testing | `./test_viper_config.sh` |

### Test Coverage

- ✅ Health endpoint validation
- ✅ User registration and login
- ✅ Token refresh functionality
- ✅ Error handling and edge cases
- ✅ Configuration management testing
- ✅ Service connectivity verification

### Running Tests

```bash
# Make scripts executable
chmod +x test_*.sh

# Run all tests
./test_e2e.sh && ./test_viper_config.sh

# Quick endpoint test (services must be running)
./test_e2e.sh --no-start
```

## 📋 Prerequisites

### For Local Development
- **Docker** (v20.10+) and **Docker Compose** (v2.0+)
- **curl** and **jq** for testing
- **Make** (optional)

### For Kubernetes Deployment
- **kubectl** (v1.24+)
- **kustomize** (v4.0+, optional)
- **Docker** (v20.10+)
- **A Kubernetes cluster** (local or cloud)

### For Testing
- **jq** for JSON parsing
- **curl** for HTTP requests
- **bash** (v4.0+)

## 🔧 Configuration

### Environment Variables

The system uses the following environment variables:

| Variable | Description | Default | Required |
|----------|-------------|---------|----------|
| `GIN_MODE` | Gin framework mode | `release` | No |
| `CONFIG_FILE` | Configuration file path | `/app/config.yaml` | No |
| `POSTGRES_DB` | PostgreSQL database name | `users` | No |
| `POSTGRES_USER` | PostgreSQL username | `user` | No |
| `POSTGRES_PASSWORD` | PostgreSQL password | `password` | No |
| `APIGW_SERVER_HTTP_PORT` | API Gateway port | `8080` | No |
| `APIGW_SERVICES_USER_SERVICE_HOST` | User service host | `user-svc` | No |

### Configuration Files

Configuration is managed through Kubernetes ConfigMaps and mounted as files:

- **API Gateway**: `k8s/api-gateway-configmap.yaml`
- **User Service**: `k8s/user-svc-configmap.yaml`

### Viper Configuration Features

The system uses enhanced Viper configuration with:
- ✅ Multiple config file locations
- ✅ Environment variable support (`APIGW_` prefix)
- ✅ Default values fallback
- ✅ `CONFIG_FILE` environment variable override
- ✅ Graceful fallback when config file is missing

## 🐳 Docker Images

### Building Images

```bash
# Build all images
./scripts/docker-build.sh

# Build with custom registry and tag
./scripts/docker-build.sh --registry docker.io/username/ --tag v1.0.0
```

### Deployment and Cleanup

```bash
# Deploy to Kubernetes
./scripts/deploy.sh

# Undeploy from Kubernetes (preserves data)
./scripts/undeploy.sh

# Undeploy and delete all data
./scripts/undeploy.sh --delete-data
```

### Image Details

| Service | Image | Port | Description | Replicas |
|---------|-------|------|-------------|----------|
| API Gateway | `api-gateway:latest` | 8080 | HTTP API Gateway | 3 |
| User Service | `user-svc:latest` | 9090 | gRPC User Service | 2 |
| PostgreSQL | `postgres:15-alpine` | 5432 | Database | 1 |

## ☸️ Kubernetes Resources

### Namespace
- **Name**: `booking-tickets`
- **Purpose**: Isolates all system resources

### Deployments
- **API Gateway**: 3 replicas with health checks and rolling updates
- **User Service**: 2 replicas with gRPC health checks
- **PostgreSQL**: 1 replica with persistent storage

### Services
- **api-gateway-service**: ClusterIP for internal access
- **api-gateway-external**: LoadBalancer for external access
- **user-svc-service**: ClusterIP for gRPC communication
- **postgres-service**: ClusterIP for database access

### Ingress
- **HTTP**: `api-gateway.local`
- **HTTPS**: `api.yourdomain.com` (with TLS)

### Persistent Storage
- **PostgreSQL PVC**: 10Gi storage with ReadWriteOnce access

## 📊 Monitoring and Health Checks

### Health Check Endpoints
- **API Gateway**: `GET /health`
- **User Service**: gRPC health check on port 9090
- **PostgreSQL**: TCP health check on port 5432

### Resource Limits and Requests

| Service | CPU Request | CPU Limit | Memory Request | Memory Limit |
|---------|-------------|-----------|----------------|--------------|
| API Gateway | 100m | 500m | 128Mi | 256Mi |
| User Service | 200m | 1000m | 256Mi | 512Mi |
| PostgreSQL | 100m | 500m | 256Mi | 512Mi |

### Monitoring Commands

```bash
# Check pod status
kubectl get pods -n booking-tickets

# Check service endpoints
kubectl get endpoints -n booking-tickets

# Check resource usage
kubectl top pods -n booking-tickets

# Check events
kubectl get events -n booking-tickets --sort-by='.lastTimestamp'
```

## 🔐 Security Considerations

### Production Deployment

1. **Use secrets for sensitive data:**
   ```bash
   kubectl create secret generic db-secret \
     --from-literal=password=your-secure-password
   ```

2. **Enable TLS for ingress:**
   - Configure cert-manager
   - Use Let's Encrypt certificates
   - Enable HTTPS redirect

3. **Network policies:**
   - Restrict pod-to-pod communication
   - Use service mesh if needed
   - Implement network segmentation

4. **RBAC:**
   - Create service accounts
   - Assign minimal required permissions
   - Use namespace isolation

5. **Container security:**
   - Use non-root users
   - Implement security contexts
   - Regular security updates

## 🚨 Troubleshooting

### Common Issues

1. **Pods not starting:**
   ```bash
   kubectl describe pod <pod-name> -n booking-tickets
   kubectl logs <pod-name> -n booking-tickets
   ```

2. **Service connectivity:**
   ```bash
   kubectl get endpoints -n booking-tickets
   kubectl port-forward -n booking-tickets svc/<service-name> <local-port>:<service-port>
   ```

3. **Database connection:**
   ```bash
   kubectl exec -it <postgres-pod> -n booking-tickets -- psql -U user -d users
   ```

4. **Configuration issues:**
   ```bash
   # Test Viper configuration
   ./test_viper_config.sh
   
   # Check config maps
   kubectl get configmap -n booking-tickets
   kubectl describe configmap <configmap-name> -n booking-tickets
   ```

### Logs and Debugging

```bash
# API Gateway logs
kubectl logs -f deployment/api-gateway -n booking-tickets

# User Service logs
kubectl logs -f deployment/user-svc -n booking-tickets

# PostgreSQL logs
kubectl logs -f deployment/postgres -n booking-tickets

# Follow logs for all pods
kubectl logs -f -l app.kubernetes.io/name=booking-tickets-system -n booking-tickets
```

### Health Checks

```bash
# Test API Gateway health
curl http://localhost:8080/health

# Test service endpoints
kubectl get endpoints -n booking-tickets

# Check readiness probes
kubectl describe pod <pod-name> -n booking-tickets | grep -A 10 "Readiness"
```

## 📈 Scaling

### Horizontal Pod Autoscaling

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: api-gateway-hpa
  namespace: booking-tickets
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: api-gateway
  minReplicas: 3
  maxReplicas: 10
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
  - type: Resource
    resource:
      name: memory
      target:
        type: Utilization
        averageUtilization: 80
```

### Database Scaling
- Use managed PostgreSQL service (AWS RDS, GCP Cloud SQL, Azure Database)
- Implement read replicas for read-heavy workloads
- Consider connection pooling (PgBouncer)
- Implement database sharding for large-scale deployments

### Performance Optimization
- Enable HTTP/2 for API Gateway
- Use gRPC streaming for real-time features
- Implement caching layers (Redis)
- Use CDN for static assets

## 🔄 CI/CD Integration

### GitHub Actions Example

```yaml
name: Deploy to Kubernetes
on:
  push:
    branches: [main]
  pull_request:
    branches: [main]

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
    - uses: actions/checkout@v3
    - name: Run tests
      run: |
        cd deployment
        chmod +x test_*.sh
        ./test_e2e.sh --no-start

  deploy:
    needs: test
    runs-on: ubuntu-latest
    if: github.ref == 'refs/heads/main'
    steps:
    - uses: actions/checkout@v3
    - name: Build and push images
      run: |
        cd deployment/scripts
        chmod +x *.sh
        ./docker-build.sh --registry ${{ secrets.REGISTRY }} --tag ${{ github.sha }}
    - name: Deploy to Kubernetes
      run: |
        cd deployment/scripts
        ./deploy.sh
```

### GitLab CI Example

```yaml
stages:
  - test
  - build
  - deploy

test:
  stage: test
  script:
    - cd deployment
    - chmod +x test_*.sh
    - ./test_e2e.sh --no-start

build:
  stage: build
  script:
    - cd deployment/scripts
    - chmod +x *.sh
    - ./docker-build.sh --registry $CI_REGISTRY --tag $CI_COMMIT_SHA

deploy:
  stage: deploy
  script:
    - cd deployment/scripts
    - ./deploy.sh
  only:
    - main
```

## 📚 Additional Resources

### Documentation
- [E2E Testing Guide](E2E_TESTING.md) - Comprehensive testing documentation
- [Viper Configuration Testing](VIPER_CONFIG_TESTING.md) - Configuration management guide
- [Deployment Summary](DEPLOYMENT_SUMMARY.md) - Deployment overview and best practices

### External Resources
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Docker Compose Documentation](https://docs.docker.com/compose/)
- [Kustomize Documentation](https://kustomize.io/)
- [NGINX Ingress Controller](https://kubernetes.github.io/ingress-nginx/)
- [Viper Configuration Library](https://github.com/spf13/viper)

### Community
- [Kubernetes Slack](https://slack.k8s.io/)
- [Docker Community](https://www.docker.com/community/)
- [Go Community](https://golang.org/community/)

## 🤝 Contributing

When adding new deployment configurations:

1. **Follow existing conventions:**
   - Use consistent naming patterns
   - Add appropriate labels and annotations
   - Include health checks and resource limits

2. **Testing requirements:**
   - Test locally with Docker Compose first
   - Add appropriate test cases
   - Update documentation

3. **Documentation updates:**
   - Update this README with new information
   - Add relevant sections to other docs
   - Include examples and usage patterns

4. **Security considerations:**
   - Review security implications
   - Add appropriate RBAC rules
   - Consider network policies

---

**Need help?** Check the [troubleshooting section](#-troubleshooting) or open an issue in the repository. 