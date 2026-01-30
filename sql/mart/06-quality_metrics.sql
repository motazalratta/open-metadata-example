-- =============================================================================
-- QUALITY SCHEMA: Data Quality Monitoring Tables
-- =============================================================================
-- Tables for tracking data quality metrics over time

SET search_path TO quality;

-- =============================================================================
-- Table Freshness Tracking
-- =============================================================================
DROP TABLE IF EXISTS quality.table_freshness CASCADE;

CREATE TABLE quality.table_freshness (
    id SERIAL PRIMARY KEY,
    schema_name VARCHAR(100) NOT NULL,
    table_name VARCHAR(100) NOT NULL,
    check_timestamp TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    -- Freshness metrics
    last_record_timestamp TIMESTAMP,
    hours_since_update DECIMAL(10,2),
    expected_update_frequency_hours INTEGER,

    -- Status
    is_stale BOOLEAN,
    freshness_status VARCHAR(50),  -- fresh, warning, stale, critical

    -- Thresholds used
    warning_threshold_hours INTEGER,
    critical_threshold_hours INTEGER
);

COMMENT ON TABLE quality.table_freshness IS 'Tracks data freshness for monitoring late data arrivals';

-- Insert initial freshness data
INSERT INTO quality.table_freshness (
    schema_name, table_name, last_record_timestamp, hours_since_update,
    expected_update_frequency_hours, is_stale, freshness_status,
    warning_threshold_hours, critical_threshold_hours
)
SELECT
    'raw' as schema_name,
    'customers' as table_name,
    MAX(_extract_timestamp) as last_record_timestamp,
    EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - MAX(_extract_timestamp))) / 3600 as hours_since_update,
    24 as expected_update_frequency_hours,
    EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - MAX(_extract_timestamp))) / 3600 > 24 as is_stale,
    CASE
        WHEN EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - MAX(_extract_timestamp))) / 3600 <= 24 THEN 'fresh'
        WHEN EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - MAX(_extract_timestamp))) / 3600 <= 48 THEN 'warning'
        ELSE 'stale'
    END as freshness_status,
    24 as warning_threshold_hours,
    48 as critical_threshold_hours
FROM raw.customers
UNION ALL
SELECT
    'raw', 'orders', MAX(_extract_timestamp),
    EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - MAX(_extract_timestamp))) / 3600,
    24, EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - MAX(_extract_timestamp))) / 3600 > 24,
    CASE
        WHEN EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - MAX(_extract_timestamp))) / 3600 <= 24 THEN 'fresh'
        WHEN EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - MAX(_extract_timestamp))) / 3600 <= 48 THEN 'warning'
        ELSE 'stale'
    END,
    24, 48
FROM raw.orders
UNION ALL
SELECT
    'raw', 'products', MAX(_extract_timestamp),
    EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - MAX(_extract_timestamp))) / 3600,
    168, EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - MAX(_extract_timestamp))) / 3600 > 168,
    CASE
        WHEN EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - MAX(_extract_timestamp))) / 3600 <= 168 THEN 'fresh'
        WHEN EXTRACT(EPOCH FROM (CURRENT_TIMESTAMP - MAX(_extract_timestamp))) / 3600 <= 336 THEN 'warning'
        ELSE 'stale'
    END,
    168, 336
FROM raw.products;

-- =============================================================================
-- Volume Tracking
-- =============================================================================
DROP TABLE IF EXISTS quality.table_volume CASCADE;

CREATE TABLE quality.table_volume (
    id SERIAL PRIMARY KEY,
    schema_name VARCHAR(100) NOT NULL,
    table_name VARCHAR(100) NOT NULL,
    check_timestamp TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    -- Volume metrics
    row_count BIGINT,
    previous_row_count BIGINT,
    row_count_change BIGINT,
    row_count_change_pct DECIMAL(10,2),

    -- Status
    volume_status VARCHAR(50),  -- normal, spike, drop, anomaly
    is_anomaly BOOLEAN,

    -- Thresholds
    expected_min_rows BIGINT,
    expected_max_rows BIGINT
);

COMMENT ON TABLE quality.table_volume IS 'Tracks table row counts for volume monitoring';

-- Insert volume data
INSERT INTO quality.table_volume (
    schema_name, table_name, row_count, previous_row_count,
    row_count_change, row_count_change_pct, volume_status, is_anomaly,
    expected_min_rows, expected_max_rows
)
SELECT
    'raw', 'customers',
    (SELECT COUNT(*) FROM raw.customers),
    (SELECT COUNT(*) FROM raw.customers) - 2,  -- Simulated previous
    2,
    2.0 / NULLIF((SELECT COUNT(*) FROM raw.customers) - 2, 0) * 100,
    'normal', false,
    10, 10000
UNION ALL
SELECT
    'raw', 'orders',
    (SELECT COUNT(*) FROM raw.orders),
    (SELECT COUNT(*) FROM raw.orders) - 3,
    3,
    3.0 / NULLIF((SELECT COUNT(*) FROM raw.orders) - 3, 0) * 100,
    'normal', false,
    5, 5000
UNION ALL
SELECT
    'raw', 'products',
    (SELECT COUNT(*) FROM raw.products),
    (SELECT COUNT(*) FROM raw.products),
    0,
    0,
    'normal', false,
    10, 1000;

-- =============================================================================
-- Column-Level Quality Metrics
-- =============================================================================
DROP TABLE IF EXISTS quality.column_quality CASCADE;

CREATE TABLE quality.column_quality (
    id SERIAL PRIMARY KEY,
    schema_name VARCHAR(100) NOT NULL,
    table_name VARCHAR(100) NOT NULL,
    column_name VARCHAR(100) NOT NULL,
    check_timestamp TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    -- Null analysis
    total_rows BIGINT,
    null_count BIGINT,
    null_percentage DECIMAL(5,2),
    expected_null_percentage DECIMAL(5,2),

    -- Uniqueness
    distinct_count BIGINT,
    uniqueness_ratio DECIMAL(5,4),
    has_duplicates BOOLEAN,

    -- For numeric columns
    min_value DECIMAL(20,4),
    max_value DECIMAL(20,4),
    avg_value DECIMAL(20,4),
    stddev_value DECIMAL(20,4),

    -- For string columns
    min_length INTEGER,
    max_length INTEGER,
    avg_length DECIMAL(10,2),

    -- Pattern validation
    pattern_match_count BIGINT,
    pattern_match_pct DECIMAL(5,2),
    expected_pattern VARCHAR(255),

    -- Quality score
    quality_score DECIMAL(5,2),  -- 0-100
    quality_status VARCHAR(50)   -- good, warning, poor
);

COMMENT ON TABLE quality.column_quality IS 'Column-level data quality metrics for profiling';

-- Insert sample column quality data
INSERT INTO quality.column_quality (
    schema_name, table_name, column_name, total_rows, null_count, null_percentage,
    expected_null_percentage, distinct_count, uniqueness_ratio, has_duplicates,
    quality_score, quality_status
)
SELECT
    'raw', 'customers', 'email',
    COUNT(*), COUNT(*) - COUNT(email), ROUND(100.0 * (COUNT(*) - COUNT(email)) / COUNT(*), 2),
    0, COUNT(DISTINCT email), ROUND(COUNT(DISTINCT email)::DECIMAL / COUNT(*), 4), false,
    95.0, 'good'
FROM raw.customers
UNION ALL
SELECT
    'raw', 'customers', 'first_name',
    COUNT(*), COUNT(*) - COUNT(first_name), ROUND(100.0 * (COUNT(*) - COUNT(first_name)) / COUNT(*), 2),
    0, COUNT(DISTINCT first_name), ROUND(COUNT(DISTINCT first_name)::DECIMAL / COUNT(*), 4), true,
    CASE WHEN COUNT(*) - COUNT(first_name) = 0 THEN 100.0 ELSE 75.0 END, 'warning'
FROM raw.customers
UNION ALL
SELECT
    'raw', 'products', 'product_name',
    COUNT(*), COUNT(*) - COUNT(product_name), ROUND(100.0 * (COUNT(*) - COUNT(product_name)) / COUNT(*), 2),
    0, COUNT(DISTINCT product_name), ROUND(COUNT(DISTINCT product_name)::DECIMAL / COUNT(*), 4), true,
    CASE WHEN COUNT(*) - COUNT(product_name) = 0 THEN 100.0 ELSE 70.0 END,
    CASE WHEN COUNT(*) - COUNT(product_name) = 0 THEN 'good' ELSE 'poor' END
FROM raw.products
UNION ALL
SELECT
    'raw', 'orders', 'order_id',
    COUNT(*), 0, 0, 0,
    COUNT(DISTINCT order_id), ROUND(COUNT(DISTINCT order_id)::DECIMAL / COUNT(*), 4), false,
    100.0, 'good'
FROM raw.orders;

-- =============================================================================
-- Schema Change Tracking
-- =============================================================================
DROP TABLE IF EXISTS quality.schema_changes CASCADE;

CREATE TABLE quality.schema_changes (
    id SERIAL PRIMARY KEY,
    detected_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    schema_name VARCHAR(100) NOT NULL,
    table_name VARCHAR(100) NOT NULL,

    change_type VARCHAR(50) NOT NULL,  -- column_added, column_removed, type_changed, constraint_changed
    column_name VARCHAR(100),
    old_value TEXT,
    new_value TEXT,

    -- Impact assessment
    impact_level VARCHAR(20),  -- low, medium, high, critical
    requires_action BOOLEAN,
    action_notes TEXT,

    -- Resolution
    resolved_at TIMESTAMP,
    resolved_by VARCHAR(100),
    resolution_notes TEXT
);

COMMENT ON TABLE quality.schema_changes IS 'Tracks schema modifications for drift detection';

-- Insert simulated schema change
INSERT INTO quality.schema_changes (
    schema_name, table_name, change_type, column_name, old_value, new_value,
    impact_level, requires_action, action_notes
) VALUES
    ('raw', 'customers', 'column_added', 'loyalty_points', NULL, 'INTEGER',
     'low', false, 'New loyalty points tracking column added to source'),
    ('raw', 'products', 'type_changed', 'unit_price', 'VARCHAR(20)', 'DECIMAL(10,2)',
     'medium', true, 'Source system migrated to proper decimal type');

-- =============================================================================
-- Data Quality Summary View
-- =============================================================================
DROP VIEW IF EXISTS quality.v_quality_summary CASCADE;

CREATE VIEW quality.v_quality_summary AS
SELECT
    cq.schema_name,
    cq.table_name,
    COUNT(DISTINCT cq.column_name) as columns_checked,
    AVG(cq.quality_score) as avg_quality_score,
    SUM(CASE WHEN cq.quality_status = 'poor' THEN 1 ELSE 0 END) as poor_quality_columns,
    SUM(CASE WHEN cq.quality_status = 'warning' THEN 1 ELSE 0 END) as warning_columns,
    tf.freshness_status,
    tf.hours_since_update,
    tv.row_count,
    tv.volume_status,
    CASE
        WHEN AVG(cq.quality_score) >= 90 AND tf.freshness_status = 'fresh' THEN 'Healthy'
        WHEN AVG(cq.quality_score) >= 70 OR tf.freshness_status = 'warning' THEN 'Needs Attention'
        ELSE 'Critical'
    END as overall_status
FROM quality.column_quality cq
LEFT JOIN quality.table_freshness tf ON cq.schema_name = tf.schema_name AND cq.table_name = tf.table_name
LEFT JOIN quality.table_volume tv ON cq.schema_name = tv.schema_name AND cq.table_name = tv.table_name
GROUP BY cq.schema_name, cq.table_name, tf.freshness_status, tf.hours_since_update, tv.row_count, tv.volume_status;

COMMENT ON VIEW quality.v_quality_summary IS 'Consolidated data quality overview per table';
