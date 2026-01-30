-- =============================================================================
-- STAGING LAYER: Cleaned and Standardized Product Data
-- =============================================================================
-- Transforms raw product data by:
-- - Standardizing formats
-- - Type casting numeric fields
-- - Handling data quality issues
-- - Extracting dimensions

SET search_path TO staging;

DROP VIEW IF EXISTS staging.stg_products CASCADE;

CREATE VIEW staging.stg_products AS
SELECT
    -- Source metadata
    _extract_timestamp,
    _source_system,
    _batch_id,

    -- Primary key
    product_id,
    sku,

    -- Product info (cleaned)
    COALESCE(NULLIF(TRIM(product_name), ''), 'Unknown Product') as product_name,
    TRIM(description) as description,

    -- Category hierarchy
    category_id,
    COALESCE(TRIM(category_name), 'Uncategorized') as category_name,
    subcategory_id,
    TRIM(subcategory_name) as subcategory_name,

    -- Brand
    COALESCE(TRIM(brand), 'Generic') as brand,

    -- Pricing (type cast with validation)
    CASE
        WHEN unit_price ~ '^[0-9]+\.?[0-9]*$' THEN unit_price::DECIMAL(10,2)
        ELSE NULL
    END as unit_price,
    CASE
        WHEN cost_price ~ '^[0-9]+\.?[0-9]*$' THEN cost_price::DECIMAL(10,2)
        ELSE NULL
    END as cost_price,
    COALESCE(UPPER(TRIM(currency)), 'USD') as currency,

    -- Calculated margin
    CASE
        WHEN unit_price ~ '^[0-9]+\.?[0-9]*$' AND cost_price ~ '^[0-9]+\.?[0-9]*$'
            AND cost_price::DECIMAL > 0
        THEN ROUND((unit_price::DECIMAL - cost_price::DECIMAL) / cost_price::DECIMAL * 100, 2)
        ELSE NULL
    END as margin_percent,

    -- Inventory (with data quality handling)
    CASE
        WHEN stock_quantity ~ '^-?[0-9]+$' THEN GREATEST(stock_quantity::INTEGER, 0)
        ELSE 0
    END as stock_quantity,
    CASE
        WHEN stock_quantity ~ '^-?[0-9]+$' AND stock_quantity::INTEGER < 0 THEN true
        ELSE false
    END as has_stock_data_issue,
    CASE
        WHEN reorder_level ~ '^[0-9]+$' THEN reorder_level::INTEGER
        ELSE 0
    END as reorder_level,
    TRIM(warehouse_location) as warehouse_location,

    -- Stock status
    CASE
        WHEN stock_quantity ~ '^-?[0-9]+$' AND reorder_level ~ '^[0-9]+$' THEN
            CASE
                WHEN GREATEST(stock_quantity::INTEGER, 0) = 0 THEN 'out_of_stock'
                WHEN GREATEST(stock_quantity::INTEGER, 0) <= reorder_level::INTEGER THEN 'low_stock'
                ELSE 'in_stock'
            END
        ELSE 'unknown'
    END as stock_status,

    -- Physical attributes
    CASE
        WHEN weight_kg ~ '^[0-9]+\.?[0-9]*$' THEN weight_kg::DECIMAL(10,3)
        ELSE NULL
    END as weight_kg,
    TRIM(dimensions_cm) as dimensions_cm,
    TRIM(color) as color,
    TRIM(size) as size,

    -- Status flags
    CASE LOWER(TRIM(is_active))
        WHEN 'true' THEN true
        WHEN 'false' THEN false
        WHEN '1' THEN true
        WHEN '0' THEN false
        ELSE true
    END as is_active,

    -- Lifecycle dates
    CASE
        WHEN launch_date ~ '^\d{4}-\d{2}-\d{2}' THEN launch_date::DATE
        ELSE NULL
    END as launch_date,
    CASE
        WHEN discontinue_date ~ '^\d{4}-\d{2}-\d{2}' THEN discontinue_date::DATE
        ELSE NULL
    END as discontinue_date,

    -- Product lifecycle status
    CASE
        WHEN discontinue_date IS NOT NULL AND discontinue_date ~ '^\d{4}-\d{2}-\d{2}'
            AND discontinue_date::DATE <= CURRENT_DATE THEN 'discontinued'
        WHEN launch_date IS NOT NULL AND launch_date ~ '^\d{4}-\d{2}-\d{2}'
            AND launch_date::DATE > CURRENT_DATE THEN 'upcoming'
        WHEN LOWER(TRIM(is_active)) = 'true' THEN 'active'
        ELSE 'inactive'
    END as lifecycle_status,

    -- Audit dates
    CASE
        WHEN created_at ~ '^\d{4}-\d{2}-\d{2}' THEN created_at::TIMESTAMP
        ELSE NULL
    END as source_created_at,
    CASE
        WHEN updated_at ~ '^\d{4}-\d{2}-\d{2}' THEN updated_at::TIMESTAMP
        ELSE NULL
    END as source_updated_at,

    -- ETL metadata
    CURRENT_TIMESTAMP as stg_loaded_at

FROM raw.products
WHERE product_id IS NOT NULL;

COMMENT ON VIEW staging.stg_products IS 'Cleaned and standardized product catalog data with derived metrics';

-- Materialized version
DROP MATERIALIZED VIEW IF EXISTS staging.stg_products_mv CASCADE;

CREATE MATERIALIZED VIEW staging.stg_products_mv AS
SELECT * FROM staging.stg_products;

CREATE UNIQUE INDEX idx_stg_products_mv_id ON staging.stg_products_mv(product_id);
CREATE INDEX idx_stg_products_mv_sku ON staging.stg_products_mv(sku);
CREATE INDEX idx_stg_products_mv_category ON staging.stg_products_mv(category_id);
CREATE INDEX idx_stg_products_mv_stock ON staging.stg_products_mv(stock_status);

COMMENT ON MATERIALIZED VIEW staging.stg_products_mv IS 'Materialized staging products for improved query performance';
