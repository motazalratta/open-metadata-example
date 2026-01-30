#!/bin/bash
# =============================================================================
# OpenMetadata Ingestion Runner Script
# =============================================================================
# This script runs all ingestion workflows in the correct order.
#
# Usage:
#   ./scripts/run-ingestion.sh [all|metadata|profiler|lineage|quality]
# =============================================================================

set -e

INGESTION_CONTAINER="openmetadata-ingestion"
INGESTION_PATH="/opt/airflow/dags/ingestion"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if container is running
check_container() {
    if ! docker ps --format '{{.Names}}' | grep -q "^${INGESTION_CONTAINER}$"; then
        log_error "Container ${INGESTION_CONTAINER} is not running."
        log_info "Please run 'docker compose up -d' first."
        exit 1
    fi
}

# Wait for OpenMetadata server to be ready
wait_for_server() {
    log_info "Waiting for OpenMetadata server to be ready..."
    local max_attempts=30
    local attempt=1

    while [ $attempt -le $max_attempts ]; do
        if docker exec ${INGESTION_CONTAINER} curl -s http://openmetadata-server:8585/api/v1/system/version > /dev/null 2>&1; then
            log_info "OpenMetadata server is ready!"
            return 0
        fi
        log_info "Attempt $attempt/$max_attempts - Server not ready, waiting..."
        sleep 10
        ((attempt++))
    done

    log_error "OpenMetadata server did not become ready in time."
    exit 1
}

# Run metadata ingestion
run_metadata() {
    log_info "Running PostgreSQL metadata ingestion..."
    docker exec ${INGESTION_CONTAINER} \
        metadata ingest -c ${INGESTION_PATH}/postgres_metadata.yaml
    log_info "Metadata ingestion completed."
}

# Run profiler
run_profiler() {
    log_info "Running PostgreSQL profiler..."
    docker exec ${INGESTION_CONTAINER} \
        metadata ingest -c ${INGESTION_PATH}/postgres_profiler.yaml
    log_info "Profiler completed."
}

# Run lineage ingestion
run_lineage() {
    log_info "Running PostgreSQL lineage ingestion..."
    docker exec ${INGESTION_CONTAINER} \
        metadata ingest -c ${INGESTION_PATH}/postgres_lineage.yaml
    log_info "Lineage ingestion completed."
}

# Run data quality tests
run_quality() {
    log_info "Running data quality tests..."
    docker exec ${INGESTION_CONTAINER} \
        metadata ingest -c ${INGESTION_PATH}/postgres_quality.yaml
    log_info "Data quality tests completed."
}

# Run Trino metadata ingestion
run_trino() {
    log_info "Running Trino metadata ingestion..."
    docker exec ${INGESTION_CONTAINER} \
        metadata ingest -c ${INGESTION_PATH}/trino_metadata.yaml
    log_info "Trino metadata ingestion completed."
}

# Run all ingestion workflows
run_all() {
    wait_for_server

    log_info "Starting full ingestion pipeline..."
    echo ""

    run_metadata
    echo ""

    log_info "Waiting 10 seconds before profiling..."
    sleep 10

    run_profiler
    echo ""

    log_info "Waiting 10 seconds before lineage..."
    sleep 10

    run_lineage
    echo ""

    # Optionally run Trino
    if docker ps --format '{{.Names}}' | grep -q "^trino$"; then
        run_trino
        echo ""
    fi

    log_info "All ingestion workflows completed successfully!"
    echo ""
    log_info "You can now access OpenMetadata at: http://localhost:8585"
}

# Main script
main() {
    check_container

    case "${1:-all}" in
        all)
            run_all
            ;;
        metadata)
            wait_for_server
            run_metadata
            ;;
        profiler)
            wait_for_server
            run_profiler
            ;;
        lineage)
            wait_for_server
            run_lineage
            ;;
        quality)
            wait_for_server
            run_quality
            ;;
        trino)
            wait_for_server
            run_trino
            ;;
        *)
            echo "Usage: $0 [all|metadata|profiler|lineage|quality|trino]"
            exit 1
            ;;
    esac
}

main "$@"
