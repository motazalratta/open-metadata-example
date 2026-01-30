#!/bin/bash
# =============================================================================
# Data Quality Issues Simulation Script
# =============================================================================
# This script simulates various data quality issues for demonstration
# purposes. It helps showcase OpenMetadata's data observability features.
#
# Usage:
#   ./scripts/simulate-data-issues.sh
# =============================================================================

set -e

PGHOST="${PGHOST:-postgres-warehouse}"
PGPORT="${PGPORT:-5432}"
PGUSER="${PGUSER:-warehouse_user}"
PGPASSWORD="${PGPASSWORD:-warehouse_password}"
PGDATABASE="${PGDATABASE:-ecommerce_dwh}"

export PGPASSWORD

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1"
}

log "Starting data quality issues simulation..."

# Simulate late data arrival (freshness issue)
log "Simulating late data arrival..."
psql -h ${PGHOST} -p ${PGPORT} -U ${PGUSER} -d ${PGDATABASE} <<EOF
-- Update freshness tracking to show stale data scenario
UPDATE quality.table_freshness
SET
    hours_since_update = hours_since_update + 48,
    is_stale = true,
    freshness_status = 'stale'
WHERE table_name = 'orders';

-- Add a note about the simulation
INSERT INTO quality.table_freshness (
    schema_name, table_name, last_record_timestamp, hours_since_update,
    expected_update_frequency_hours, is_stale, freshness_status,
    warning_threshold_hours, critical_threshold_hours
)
SELECT
    'raw', 'order_items',
    NOW() - INTERVAL '72 hours',
    72,
    24, true, 'critical',
    24, 48
WHERE NOT EXISTS (
    SELECT 1 FROM quality.table_freshness WHERE table_name = 'order_items'
);
EOF

# Simulate volume anomaly (sudden spike in data)
log "Simulating volume anomaly..."
psql -h ${PGHOST} -p ${PGPORT} -U ${PGUSER} -d ${PGDATABASE} <<EOF
-- Record volume spike scenario
INSERT INTO quality.table_volume (
    schema_name, table_name, row_count, previous_row_count,
    row_count_change, row_count_change_pct, volume_status, is_anomaly,
    expected_min_rows, expected_max_rows
)
VALUES
    ('raw', 'orders', 5000, 150, 4850, 3233.33, 'spike', true, 100, 500);
EOF

# Simulate null spike (data quality degradation)
log "Simulating null value spike..."
psql -h ${PGHOST} -p ${PGPORT} -U ${PGUSER} -d ${PGDATABASE} <<EOF
-- Record column quality issue
UPDATE quality.column_quality
SET
    null_count = total_rows * 0.15,
    null_percentage = 15.0,
    quality_score = 65.0,
    quality_status = 'poor'
WHERE column_name = 'email' AND table_name = 'customers';
EOF

# Simulate schema drift
log "Simulating schema drift detection..."
psql -h ${PGHOST} -p ${PGPORT} -U ${PGUSER} -d ${PGDATABASE} <<EOF
-- Record simulated schema changes
INSERT INTO quality.schema_changes (
    schema_name, table_name, change_type, column_name,
    old_value, new_value, impact_level, requires_action, action_notes
)
SELECT 'raw', 'customers', 'column_added', 'preferred_language',
       NULL, 'VARCHAR(50)', 'low', false,
       'New column for internationalization support'
WHERE NOT EXISTS (
    SELECT 1 FROM quality.schema_changes
    WHERE table_name = 'customers' AND column_name = 'preferred_language'
);

INSERT INTO quality.schema_changes (
    schema_name, table_name, change_type, column_name,
    old_value, new_value, impact_level, requires_action, action_notes
)
SELECT 'raw', 'orders', 'column_removed', 'legacy_order_ref',
       'VARCHAR(100)', NULL, 'medium', true,
       'Legacy reference column removed - verify no downstream dependencies'
WHERE NOT EXISTS (
    SELECT 1 FROM quality.schema_changes
    WHERE table_name = 'orders' AND column_name = 'legacy_order_ref'
);
EOF

log "Data quality issues simulation completed."
log ""
log "Simulated issues:"
log "  1. Stale orders data (72+ hours old)"
log "  2. Volume spike in orders (3000%+ increase)"
log "  3. Null spike in customer emails (15% nulls)"
log "  4. Schema changes (column added/removed)"
log ""
log "View these in the OpenMetadata UI under Data Quality."
