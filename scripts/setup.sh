#!/bin/bash
# =============================================================================
# OpenMetadata Local Demo - Setup Script
# =============================================================================
# Complete setup script that starts all services and runs initial ingestion.
#
# Usage:
#   ./scripts/setup.sh
# =============================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_header() { echo -e "\n${BLUE}========================================${NC}"; echo -e "${BLUE}$1${NC}"; echo -e "${BLUE}========================================${NC}\n"; }

cd "$PROJECT_DIR"

log_header "OpenMetadata Local Demo Setup"

# Check Docker
log_info "Checking Docker availability..."
if ! command -v docker &> /dev/null; then
    log_error "Docker is not installed. Please install Docker first."
    exit 1
fi

if ! docker info &> /dev/null; then
    log_error "Docker daemon is not running. Please start Docker."
    exit 1
fi

log_info "Docker is available."

# Check Docker Compose
log_info "Checking Docker Compose..."
if ! docker compose version &> /dev/null; then
    log_error "Docker Compose is not available. Please install Docker Compose."
    exit 1
fi

log_info "Docker Compose is available."

# Make scripts executable
chmod +x scripts/*.sh 2>/dev/null || true
chmod +x config/postgres-init.sh 2>/dev/null || true

log_header "Starting Services"

# Pull images first
log_info "Pulling Docker images (this may take a while on first run)..."
docker compose pull

# Start services
log_info "Starting all services..."
docker compose up -d

log_header "Waiting for Services to Initialize"

# Wait for MySQL
log_info "Waiting for MySQL to be ready..."
until docker exec openmetadata-mysql mysqladmin ping -h localhost -u root -popenmetadata_password --silent 2>/dev/null; do
    sleep 5
    echo -n "."
done
echo ""
log_info "MySQL is ready."

# Wait for Elasticsearch
log_info "Waiting for Elasticsearch to be ready..."
until curl -s http://localhost:9200/_cluster/health 2>/dev/null | grep -q '"status":"green"\|"status":"yellow"'; do
    sleep 5
    echo -n "."
done
echo ""
log_info "Elasticsearch is ready."

# Wait for PostgreSQL warehouse
log_info "Waiting for PostgreSQL warehouse to be ready..."
until docker exec postgres-warehouse pg_isready -U warehouse_user -d ecommerce_dwh 2>/dev/null; do
    sleep 5
    echo -n "."
done
echo ""
log_info "PostgreSQL warehouse is ready."

# Wait for OpenMetadata server
log_info "Waiting for OpenMetadata server to be ready (this takes 2-3 minutes)..."
max_attempts=60
attempt=1
while [ $attempt -le $max_attempts ]; do
    if curl -s http://localhost:8585/api/v1/system/version > /dev/null 2>&1; then
        echo ""
        log_info "OpenMetadata server is ready!"
        break
    fi
    echo -n "."
    sleep 10
    ((attempt++))
done

if [ $attempt -gt $max_attempts ]; then
    echo ""
    log_error "OpenMetadata server did not start in time. Check logs with: docker logs openmetadata-server"
    exit 1
fi

# Wait for ingestion service
log_info "Waiting for Ingestion service (Airflow) to be ready..."
max_attempts=30
attempt=1
while [ $attempt -le $max_attempts ]; do
    if curl -s http://localhost:8080/health > /dev/null 2>&1; then
        echo ""
        log_info "Ingestion service is ready!"
        break
    fi
    echo -n "."
    sleep 10
    ((attempt++))
done

if [ $attempt -gt $max_attempts ]; then
    echo ""
    log_warn "Ingestion service may not be fully ready. Continuing anyway..."
fi

log_header "Running Initial Metadata Ingestion"

# Give services a moment to fully initialize
sleep 30

# Run metadata ingestion
log_info "Running metadata ingestion..."
./scripts/run-ingestion.sh metadata || log_warn "Metadata ingestion encountered issues. You may need to re-run later."

# Run profiler (optional, can be slow)
log_info "Running data profiler..."
./scripts/run-ingestion.sh profiler || log_warn "Profiler encountered issues. You can re-run later."

# Run lineage extraction
log_info "Running lineage extraction..."
./scripts/run-ingestion.sh lineage || log_warn "Lineage extraction encountered issues. You can re-run later."

log_header "Setup Complete!"

echo ""
log_info "OpenMetadata Local Demo is now running!"
echo ""
echo "Access Points:"
echo "  - OpenMetadata UI:    http://localhost:8585"
echo "  - Airflow UI:         http://localhost:8080 (admin/admin)"
echo "  - PostgreSQL:         localhost:5432 (warehouse_user/warehouse_password)"
echo "  - Elasticsearch:      http://localhost:9200"
echo "  - Trino:              http://localhost:8084"
echo ""
echo "Quick Commands:"
echo "  - View logs:          docker compose logs -f [service-name]"
echo "  - Stop services:      docker compose down"
echo "  - Re-run ingestion:   ./scripts/run-ingestion.sh all"
echo "  - Simulate DQ issues: ./scripts/simulate-data-issues.sh"
echo ""
log_info "Explore the data catalog at http://localhost:8585"
