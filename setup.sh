#!/bin/bash

# Firebase Replacement Stack Setup Script
# This script sets up a complete self-hosted Firebase replacement

set -e

echo "🚀 Setting up Firebase Replacement Stack with Docker"
echo "=================================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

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

print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    print_error "Docker is not installed. Please install Docker first."
    exit 1
fi

# Check if Docker Compose is installed
if ! command -v docker-compose &> /dev/null; then
    print_error "Docker Compose is not installed. Please install Docker Compose first."
    exit 1
fi

print_status "Docker and Docker Compose are installed"

# Create necessary directories
print_info "Creating necessary directories..."
mkdir -p nginx/ssl
mkdir -p monitoring
mkdir -p logging
mkdir -p data/postgres
mkdir -p data/redis
mkdir -p data/grafana
mkdir -p data/prometheus
mkdir -p data/elasticsearch
mkdir -p data/minio

# Create nginx configuration
print_info "Creating Nginx configuration..."
cat > nginx/nginx.conf << 'EOF'
events {
    worker_connections 1024;
}

http {
    upstream gotify {
        server gotify:80;
    }
    
    upstream unipush {
        server unipush:8080;
    }
    
    upstream plausible {
        server plausible:8000;
    }
    
    upstream grafana {
        server grafana:3000;
    }
    
    upstream sentry {
        server sentry:9000;
    }
    
    upstream kibana {
        server kibana:5601;
    }
    
    upstream api {
        server api-server:3000;
    }

    server {
        listen 80;
        server_name localhost;

        # Gotify
        location /gotify/ {
            proxy_pass http://gotify/;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
        }

        # UniPush
        location /unipush/ {
            proxy_pass http://unipush/;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
        }

        # Plausible Analytics
        location /analytics/ {
            proxy_pass http://plausible/;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
        }

        # Grafana
        location /monitoring/ {
            proxy_pass http://grafana/;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
        }

        # Sentry
        location /crash/ {
            proxy_pass http://sentry/;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
        }

        # Kibana
        location /logs/ {
            proxy_pass http://kibana/;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
        }

        # API Server
        location /api/ {
            proxy_pass http://api/;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
        }

        # Health check
        location /health {
            proxy_pass http://api/health;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
        }
    }
}
EOF

# Create Prometheus configuration
print_info "Creating Prometheus configuration..."
cat > monitoring/prometheus.yml << 'EOF'
global:
  scrape_interval: 15s

scrape_configs:
  - job_name: 'prometheus'
    static_configs:
      - targets: ['localhost:9090']

  - job_name: 'api-server'
    static_configs:
      - targets: ['api-server:3000']

  - job_name: 'gotify'
    static_configs:
      - targets: ['gotify:80']

  - job_name: 'unipush'
    static_configs:
      - targets: ['unipush:8080']
EOF

# Create Logstash configuration
print_info "Creating Logstash configuration..."
cat > logging/logstash.conf << 'EOF'
input {
  beats {
    port => 5044
  }
}

filter {
  if [fields][service] == "api" {
    json {
      source => "message"
    }
  }
}

output {
  elasticsearch {
    hosts => ["elasticsearch:9200"]
    index => "logs-%{+YYYY.MM.dd}"
  }
}
EOF

# Create environment file
print_info "Creating environment configuration..."
cat > .env << 'EOF'
# Database Configuration
POSTGRES_PASSWORD=postgres123
POSTGRES_USER=postgres
POSTGRES_DB=app_analytics

# Redis Configuration
REDIS_PASSWORD=redis123

# MinIO Configuration
MINIO_ROOT_USER=minioadmin
MINIO_ROOT_PASSWORD=minioadmin123

# JWT Configuration
JWT_SECRET=your-super-secret-jwt-key-change-this-in-production

# API Configuration
API_PORT=3000
NODE_ENV=production

# Notification Services
GOTIFY_DEFAULTUSER_PASS=admin123
UNIPUSH_JWT_SECRET=your-unipush-jwt-secret

# Monitoring
GRAFANA_ADMIN_PASSWORD=admin123
PROMETHEUS_RETENTION_TIME=30d

# Logging
ELASTICSEARCH_HEAP_SIZE=512m
EOF

# Set permissions
chmod +x database/init-multiple-databases.sh

print_status "Configuration files created"

# Pull Docker images
print_info "Pulling Docker images..."
docker-compose pull

print_status "Docker images pulled"

# Start services
print_info "Starting services..."
docker-compose up -d

print_status "Services started"

# Wait for services to be ready
print_info "Waiting for services to be ready..."
sleep 30

# Check service health
print_info "Checking service health..."

# Check API server
if curl -f http://localhost:8095/health > /dev/null 2>&1; then
    print_status "API Server is healthy"
else
    print_warning "API Server is not responding"
fi

# Check Gotify
if curl -f http://localhost:8080/health > /dev/null 2>&1; then
    print_status "Gotify is healthy"
else
    print_warning "Gotify is not responding"
fi

# Check Grafana
if curl -f http://localhost:8084/api/health > /dev/null 2>&1; then
    print_status "Grafana is healthy"
else
    print_warning "Grafana is not responding"
fi

print_info "Setup completed!"
echo ""
echo "🌐 Service URLs:"
echo "=================="
echo "API Server:        http://localhost:8095"
echo "Gotify:            http://localhost:8080"
echo "UniPush:           http://localhost:8081"
echo "Plausible:         http://localhost:8083"
echo "Grafana:           http://localhost:8084"
echo "Prometheus:        http://localhost:8085"
echo "Sentry:            http://localhost:8086"
echo "Kibana:            http://localhost:8089"
echo "MinIO Console:     http://localhost:8093"
echo "Nginx Proxy:       http://localhost"
echo ""
echo "🔑 Default Credentials:"
echo "======================="
echo "Gotify:            admin / admin123"
echo "Grafana:           admin / admin123"
echo "MinIO:             minioadmin / minioadmin123"
echo "Sentry:            Check logs for admin credentials"
echo ""
echo "📱 Flutter App Configuration:"
echo "============================="
echo "Update your Flutter app to use:"
echo "API Base URL: http://localhost:8095"
echo ""
echo "🚀 Next Steps:"
echo "=============="
echo "1. Update your Flutter app configuration"
echo "2. Configure SSL certificates in nginx/ssl/"
echo "3. Set up proper authentication"
echo "4. Configure monitoring dashboards"
echo "5. Set up backup strategies"
echo ""
echo "📊 Monitoring:"
echo "=============="
echo "View logs: docker-compose logs -f"
echo "Stop services: docker-compose down"
echo "Restart services: docker-compose restart"
echo "Update services: docker-compose pull && docker-compose up -d"
