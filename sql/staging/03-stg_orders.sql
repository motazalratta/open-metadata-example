-- =============================================================================
-- STAGING LAYER: Cleaned and Standardized Order Data
-- =============================================================================
-- Transforms raw order data by:
-- - Standardizing formats
-- - Type casting
-- - Calculating derived fields
-- - Validating relationships

SET search_path TO staging;

DROP VIEW IF EXISTS staging.stg_order_items CASCADE;
DROP VIEW IF EXISTS staging.stg_orders CASCADE;

-- Staging orders view
CREATE VIEW staging.stg_orders AS
SELECT
    -- Source metadata
    _extract_timestamp,
    _source_system,
    _batch_id,

    -- Primary key
    order_id,

    -- Foreign key
    customer_id,

    -- Order timing
    CASE
        WHEN order_date ~ '^\d{4}-\d{2}-\d{2}' THEN order_date::TIMESTAMP
        ELSE NULL
    END as order_timestamp,
    CASE
        WHEN order_date ~ '^\d{4}-\d{2}-\d{2}' THEN order_date::DATE
        ELSE NULL
    END as order_date,
    CASE
        WHEN order_date ~ '^\d{4}-\d{2}-\d{2}' THEN EXTRACT(YEAR FROM order_date::DATE)
        ELSE NULL
    END::INTEGER as order_year,
    CASE
        WHEN order_date ~ '^\d{4}-\d{2}-\d{2}' THEN EXTRACT(MONTH FROM order_date::DATE)
        ELSE NULL
    END::INTEGER as order_month,
    CASE
        WHEN order_date ~ '^\d{4}-\d{2}-\d{2}' THEN EXTRACT(QUARTER FROM order_date::DATE)
        ELSE NULL
    END::INTEGER as order_quarter,

    -- Order status
    LOWER(TRIM(order_status)) as order_status,
    CASE LOWER(TRIM(order_status))
        WHEN 'delivered' THEN 'completed'
        WHEN 'shipped' THEN 'in_transit'
        WHEN 'processing' THEN 'processing'
        WHEN 'pending' THEN 'pending'
        WHEN 'cancelled' THEN 'cancelled'
        ELSE 'unknown'
    END as order_status_category,

    -- Shipping address
    TRIM(shipping_address_line1) as shipping_address_line1,
    NULLIF(TRIM(shipping_address_line2), '') as shipping_address_line2,
    TRIM(shipping_city) as shipping_city,
    UPPER(TRIM(shipping_state)) as shipping_state,
    TRIM(shipping_postal_code) as shipping_postal_code,
    CASE UPPER(TRIM(shipping_country))
        WHEN 'USA' THEN 'United States'
        WHEN 'US' THEN 'United States'
        ELSE INITCAP(TRIM(shipping_country))
    END as shipping_country,

    -- Shipping method
    LOWER(TRIM(shipping_method)) as shipping_method,
    CASE
        WHEN shipping_cost ~ '^[0-9]+\.?[0-9]*$' THEN shipping_cost::DECIMAL(10,2)
        ELSE 0.00
    END as shipping_cost,

    -- Order amounts
    CASE
        WHEN subtotal ~ '^[0-9]+\.?[0-9]*$' THEN subtotal::DECIMAL(12,2)
        ELSE 0.00
    END as subtotal,
    CASE
        WHEN tax_amount ~ '^[0-9]+\.?[0-9]*$' THEN tax_amount::DECIMAL(10,2)
        ELSE 0.00
    END as tax_amount,
    CASE
        WHEN discount_amount ~ '^[0-9]+\.?[0-9]*$' THEN discount_amount::DECIMAL(10,2)
        ELSE 0.00
    END as discount_amount,
    CASE
        WHEN total_amount ~ '^[0-9]+\.?[0-9]*$' THEN total_amount::DECIMAL(12,2)
        ELSE 0.00
    END as total_amount,

    -- Payment
    LOWER(TRIM(payment_method)) as payment_method,
    LOWER(TRIM(payment_status)) as payment_status,
    CASE LOWER(TRIM(payment_status))
        WHEN 'paid' THEN true
        WHEN 'refunded' THEN false
        WHEN 'pending' THEN false
        ELSE false
    END as is_paid,

    -- Fulfillment dates
    CASE
        WHEN shipped_date ~ '^\d{4}-\d{2}-\d{2}' THEN shipped_date::TIMESTAMP
        ELSE NULL
    END as shipped_timestamp,
    CASE
        WHEN delivered_date ~ '^\d{4}-\d{2}-\d{2}' THEN delivered_date::TIMESTAMP
        ELSE NULL
    END as delivered_timestamp,

    -- Delivery metrics
    CASE
        WHEN shipped_date ~ '^\d{4}-\d{2}-\d{2}' AND order_date ~ '^\d{4}-\d{2}-\d{2}'
        THEN EXTRACT(EPOCH FROM (shipped_date::TIMESTAMP - order_date::TIMESTAMP)) / 86400
        ELSE NULL
    END::DECIMAL(10,2) as days_to_ship,
    CASE
        WHEN delivered_date ~ '^\d{4}-\d{2}-\d{2}' AND shipped_date ~ '^\d{4}-\d{2}-\d{2}'
        THEN EXTRACT(EPOCH FROM (delivered_date::TIMESTAMP - shipped_date::TIMESTAMP)) / 86400
        ELSE NULL
    END::DECIMAL(10,2) as days_in_transit,
    CASE
        WHEN delivered_date ~ '^\d{4}-\d{2}-\d{2}' AND order_date ~ '^\d{4}-\d{2}-\d{2}'
        THEN EXTRACT(EPOCH FROM (delivered_date::TIMESTAMP - order_date::TIMESTAMP)) / 86400
        ELSE NULL
    END::DECIMAL(10,2) as total_delivery_days,

    -- Audit
    CASE
        WHEN created_at ~ '^\d{4}-\d{2}-\d{2}' THEN created_at::TIMESTAMP
        ELSE NULL
    END as source_created_at,
    CASE
        WHEN updated_at ~ '^\d{4}-\d{2}-\d{2}' THEN updated_at::TIMESTAMP
        ELSE NULL
    END as source_updated_at,
    TRIM(notes) as notes,

    -- ETL metadata
    CURRENT_TIMESTAMP as stg_loaded_at

FROM raw.orders
WHERE order_id IS NOT NULL;

COMMENT ON VIEW staging.stg_orders IS 'Cleaned and standardized order header data with derived delivery metrics';

-- Staging order items view
CREATE VIEW staging.stg_order_items AS
SELECT
    -- Source metadata
    _extract_timestamp,
    _source_system,
    _batch_id,

    -- Keys
    order_item_id,
    order_id,
    product_id,
    sku,

    -- Quantities and amounts
    CASE
        WHEN quantity ~ '^[0-9]+$' THEN quantity::INTEGER
        ELSE 0
    END as quantity,
    CASE
        WHEN unit_price ~ '^[0-9]+\.?[0-9]*$' THEN unit_price::DECIMAL(10,2)
        ELSE 0.00
    END as unit_price,
    CASE
        WHEN discount_percent ~ '^[0-9]+\.?[0-9]*$' THEN discount_percent::DECIMAL(5,2)
        ELSE 0.00
    END as discount_percent,
    CASE
        WHEN line_total ~ '^[0-9]+\.?[0-9]*$' THEN line_total::DECIMAL(12,2)
        ELSE 0.00
    END as line_total,

    -- Calculated extended price (before discount)
    CASE
        WHEN quantity ~ '^[0-9]+$' AND unit_price ~ '^[0-9]+\.?[0-9]*$'
        THEN (quantity::INTEGER * unit_price::DECIMAL(10,2))
        ELSE 0.00
    END as extended_price,

    -- Calculated discount amount
    CASE
        WHEN quantity ~ '^[0-9]+$' AND unit_price ~ '^[0-9]+\.?[0-9]*$' AND discount_percent ~ '^[0-9]+\.?[0-9]*$'
        THEN ROUND((quantity::INTEGER * unit_price::DECIMAL(10,2) * discount_percent::DECIMAL(5,2) / 100), 2)
        ELSE 0.00
    END as line_discount_amount,

    -- Fulfillment
    LOWER(TRIM(fulfillment_status)) as fulfillment_status,
    TRIM(warehouse_location) as warehouse_location,

    -- Audit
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

FROM raw.order_items
WHERE order_item_id IS NOT NULL;

COMMENT ON VIEW staging.stg_order_items IS 'Cleaned and standardized order line items with calculated metrics';

-- Materialized versions
DROP MATERIALIZED VIEW IF EXISTS staging.stg_orders_mv CASCADE;
DROP MATERIALIZED VIEW IF EXISTS staging.stg_order_items_mv CASCADE;

CREATE MATERIALIZED VIEW staging.stg_orders_mv AS
SELECT * FROM staging.stg_orders;

CREATE UNIQUE INDEX idx_stg_orders_mv_id ON staging.stg_orders_mv(order_id);
CREATE INDEX idx_stg_orders_mv_customer ON staging.stg_orders_mv(customer_id);
CREATE INDEX idx_stg_orders_mv_date ON staging.stg_orders_mv(order_date);
CREATE INDEX idx_stg_orders_mv_status ON staging.stg_orders_mv(order_status);

CREATE MATERIALIZED VIEW staging.stg_order_items_mv AS
SELECT * FROM staging.stg_order_items;

CREATE UNIQUE INDEX idx_stg_order_items_mv_id ON staging.stg_order_items_mv(order_item_id);
CREATE INDEX idx_stg_order_items_mv_order ON staging.stg_order_items_mv(order_id);
CREATE INDEX idx_stg_order_items_mv_product ON staging.stg_order_items_mv(product_id);

COMMENT ON MATERIALIZED VIEW staging.stg_orders_mv IS 'Materialized staging orders for improved query performance';
COMMENT ON MATERIALIZED VIEW staging.stg_order_items_mv IS 'Materialized staging order items for improved query performance';
