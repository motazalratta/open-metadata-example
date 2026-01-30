-- =============================================================================
-- MART LAYER: Product Dimension
-- =============================================================================
-- Product dimension with hierarchy (Category > Subcategory > Product)

SET search_path TO mart;

DROP TABLE IF EXISTS mart.dim_product CASCADE;

CREATE TABLE mart.dim_product (
    -- Surrogate key
    product_sk SERIAL PRIMARY KEY,

    -- Natural key
    product_id VARCHAR(50) NOT NULL,
    sku VARCHAR(50),

    -- Product info
    product_name VARCHAR(255),
    description TEXT,

    -- Category hierarchy
    category_id VARCHAR(50),
    category_name VARCHAR(100),
    subcategory_id VARCHAR(50),
    subcategory_name VARCHAR(100),
    brand VARCHAR(100),

    -- Pricing
    unit_price DECIMAL(10,2),
    cost_price DECIMAL(10,2),
    currency VARCHAR(10),
    margin_percent DECIMAL(10,2),

    -- Price tier
    price_tier VARCHAR(50),

    -- Inventory
    stock_quantity INTEGER,
    reorder_level INTEGER,
    warehouse_location VARCHAR(50),
    stock_status VARCHAR(50),

    -- Physical attributes
    weight_kg DECIMAL(10,3),
    dimensions_cm VARCHAR(50),
    color VARCHAR(50),
    size VARCHAR(20),

    -- Status
    is_active BOOLEAN,
    lifecycle_status VARCHAR(50),
    launch_date DATE,
    discontinue_date DATE,

    -- Audit
    source_system VARCHAR(50),
    effective_from TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    effective_to TIMESTAMP,
    is_current BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE mart.dim_product IS 'Product dimension with category hierarchy and pricing tiers';
COMMENT ON COLUMN mart.dim_product.product_sk IS 'Surrogate key for dimensional modeling';
COMMENT ON COLUMN mart.dim_product.price_tier IS 'Derived price tier for analysis';
COMMENT ON COLUMN mart.dim_product.margin_percent IS 'Calculated profit margin percentage';

-- Indexes
CREATE UNIQUE INDEX idx_dim_product_current ON mart.dim_product(product_id) WHERE is_current = true;
CREATE INDEX idx_dim_product_sku ON mart.dim_product(sku);
CREATE INDEX idx_dim_product_category ON mart.dim_product(category_id, subcategory_id);
CREATE INDEX idx_dim_product_brand ON mart.dim_product(brand);
CREATE INDEX idx_dim_product_price_tier ON mart.dim_product(price_tier);
CREATE INDEX idx_dim_product_status ON mart.dim_product(lifecycle_status);

-- Load from staging
INSERT INTO mart.dim_product (
    product_id, sku, product_name, description, category_id, category_name,
    subcategory_id, subcategory_name, brand, unit_price, cost_price, currency,
    margin_percent, price_tier, stock_quantity, reorder_level, warehouse_location,
    stock_status, weight_kg, dimensions_cm, color, size, is_active, lifecycle_status,
    launch_date, discontinue_date, source_system, effective_from, is_current
)
SELECT
    product_id,
    sku,
    product_name,
    description,
    category_id,
    category_name,
    subcategory_id,
    subcategory_name,
    brand,
    unit_price,
    cost_price,
    currency,
    margin_percent,

    -- Derived price tier
    CASE
        WHEN unit_price IS NULL THEN 'Unknown'
        WHEN unit_price < 50 THEN 'Budget'
        WHEN unit_price < 200 THEN 'Mid-Range'
        WHEN unit_price < 1000 THEN 'Premium'
        ELSE 'Luxury'
    END as price_tier,

    stock_quantity,
    reorder_level,
    warehouse_location,
    stock_status,
    weight_kg,
    dimensions_cm,
    color,
    size,
    is_active,
    lifecycle_status,
    launch_date,
    discontinue_date,
    _source_system as source_system,
    stg_loaded_at as effective_from,
    true as is_current

FROM staging.stg_products_mv;

-- Category dimension (denormalized from product)
DROP TABLE IF EXISTS mart.dim_category CASCADE;

CREATE TABLE mart.dim_category (
    category_sk SERIAL PRIMARY KEY,
    category_id VARCHAR(50) NOT NULL,
    category_name VARCHAR(100),
    subcategory_id VARCHAR(50),
    subcategory_name VARCHAR(100),
    category_path VARCHAR(255),
    category_level INTEGER,
    is_leaf BOOLEAN,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE mart.dim_category IS 'Category hierarchy dimension for product classification';

INSERT INTO mart.dim_category (
    category_id, category_name, subcategory_id, subcategory_name,
    category_path, category_level, is_leaf
)
SELECT DISTINCT
    category_id,
    category_name,
    subcategory_id,
    subcategory_name,
    CONCAT(category_name, ' > ', COALESCE(subcategory_name, 'All')),
    CASE WHEN subcategory_id IS NOT NULL THEN 2 ELSE 1 END,
    subcategory_id IS NOT NULL
FROM staging.stg_products_mv
WHERE category_id IS NOT NULL;

CREATE UNIQUE INDEX idx_dim_category_unique ON mart.dim_category(category_id, subcategory_id);

-- Current product view
DROP VIEW IF EXISTS mart.v_dim_product_current CASCADE;

CREATE VIEW mart.v_dim_product_current AS
SELECT
    product_sk,
    product_id,
    sku,
    product_name,
    description,
    category_id,
    category_name,
    subcategory_id,
    subcategory_name,
    brand,
    unit_price,
    cost_price,
    margin_percent,
    price_tier,
    stock_quantity,
    stock_status,
    is_active,
    lifecycle_status
FROM mart.dim_product
WHERE is_current = true;

COMMENT ON VIEW mart.v_dim_product_current IS 'Current product dimension records for reporting';
