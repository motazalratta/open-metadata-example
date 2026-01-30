-- =============================================================================
-- MART LAYER: Orders Fact Table
-- =============================================================================
-- Transactional fact table for order analysis

SET search_path TO mart;

DROP TABLE IF EXISTS mart.fact_order_item CASCADE;
DROP TABLE IF EXISTS mart.fact_order CASCADE;

-- Order header fact
CREATE TABLE mart.fact_order (
    -- Surrogate key
    order_sk SERIAL PRIMARY KEY,

    -- Natural key
    order_id VARCHAR(50) NOT NULL,

    -- Dimension keys
    customer_sk INTEGER REFERENCES mart.dim_customer(customer_sk),
    order_date_sk INTEGER REFERENCES mart.dim_date(date_sk),
    ship_date_sk INTEGER REFERENCES mart.dim_date(date_sk),
    delivery_date_sk INTEGER REFERENCES mart.dim_date(date_sk),

    -- Degenerate dimensions
    order_number VARCHAR(50),
    payment_method VARCHAR(50),
    shipping_method VARCHAR(50),
    order_status VARCHAR(50),
    payment_status VARCHAR(50),

    -- Shipping location (for geographic analysis)
    shipping_city VARCHAR(100),
    shipping_state VARCHAR(10),
    shipping_postal_code VARCHAR(20),
    shipping_country VARCHAR(100),

    -- Measures
    item_count INTEGER,
    subtotal DECIMAL(12,2),
    tax_amount DECIMAL(10,2),
    discount_amount DECIMAL(10,2),
    shipping_cost DECIMAL(10,2),
    total_amount DECIMAL(12,2),

    -- Derived measures
    net_revenue DECIMAL(12,2),  -- subtotal - discount
    average_item_value DECIMAL(10,2),

    -- Delivery metrics
    days_to_ship DECIMAL(10,2),
    days_in_transit DECIMAL(10,2),
    total_delivery_days DECIMAL(10,2),

    -- Flags
    is_paid BOOLEAN,
    is_delivered BOOLEAN,
    is_cancelled BOOLEAN,
    has_discount BOOLEAN,

    -- Audit
    source_system VARCHAR(50),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE mart.fact_order IS 'Order transaction fact table for sales analysis';
COMMENT ON COLUMN mart.fact_order.order_sk IS 'Surrogate key';
COMMENT ON COLUMN mart.fact_order.customer_sk IS 'Foreign key to customer dimension';
COMMENT ON COLUMN mart.fact_order.order_date_sk IS 'Foreign key to date dimension (order date)';
COMMENT ON COLUMN mart.fact_order.net_revenue IS 'Subtotal minus discounts';

-- Order line item fact
CREATE TABLE mart.fact_order_item (
    -- Surrogate key
    order_item_sk SERIAL PRIMARY KEY,

    -- Natural key
    order_item_id VARCHAR(50) NOT NULL,

    -- Parent order
    order_sk INTEGER REFERENCES mart.fact_order(order_sk),
    order_id VARCHAR(50),

    -- Dimension keys
    product_sk INTEGER REFERENCES mart.dim_product(product_sk),
    order_date_sk INTEGER REFERENCES mart.dim_date(date_sk),

    -- Degenerate dimensions
    sku VARCHAR(50),
    fulfillment_status VARCHAR(50),
    warehouse_location VARCHAR(50),

    -- Measures
    quantity INTEGER,
    unit_price DECIMAL(10,2),
    extended_price DECIMAL(12,2),
    discount_percent DECIMAL(5,2),
    discount_amount DECIMAL(10,2),
    line_total DECIMAL(12,2),

    -- Derived
    unit_cost DECIMAL(10,2),
    line_profit DECIMAL(12,2),
    profit_margin DECIMAL(5,2),

    -- Audit
    source_system VARCHAR(50),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE mart.fact_order_item IS 'Order line item fact for product-level sales analysis';

-- Indexes for fact_order
CREATE INDEX idx_fact_order_customer ON mart.fact_order(customer_sk);
CREATE INDEX idx_fact_order_date ON mart.fact_order(order_date_sk);
CREATE INDEX idx_fact_order_status ON mart.fact_order(order_status);
CREATE INDEX idx_fact_order_natural ON mart.fact_order(order_id);

-- Indexes for fact_order_item
CREATE INDEX idx_fact_order_item_order ON mart.fact_order_item(order_sk);
CREATE INDEX idx_fact_order_item_product ON mart.fact_order_item(product_sk);
CREATE INDEX idx_fact_order_item_date ON mart.fact_order_item(order_date_sk);

-- Load fact_order from staging
INSERT INTO mart.fact_order (
    order_id, customer_sk, order_date_sk, ship_date_sk, delivery_date_sk,
    order_number, payment_method, shipping_method, order_status, payment_status,
    shipping_city, shipping_state, shipping_postal_code, shipping_country,
    item_count, subtotal, tax_amount, discount_amount, shipping_cost, total_amount,
    net_revenue, average_item_value, days_to_ship, days_in_transit, total_delivery_days,
    is_paid, is_delivered, is_cancelled, has_discount, source_system
)
SELECT
    o.order_id,
    c.customer_sk,
    od.date_sk as order_date_sk,
    sd.date_sk as ship_date_sk,
    dd.date_sk as delivery_date_sk,
    o.order_id as order_number,
    o.payment_method,
    o.shipping_method,
    o.order_status,
    o.payment_status,
    o.shipping_city,
    o.shipping_state,
    o.shipping_postal_code,
    o.shipping_country,

    -- Item count (from items table)
    (SELECT COUNT(*) FROM staging.stg_order_items_mv i WHERE i.order_id = o.order_id)::INTEGER,

    o.subtotal,
    o.tax_amount,
    o.discount_amount,
    o.shipping_cost,
    o.total_amount,
    o.subtotal - o.discount_amount as net_revenue,
    CASE
        WHEN (SELECT COUNT(*) FROM staging.stg_order_items_mv i WHERE i.order_id = o.order_id) > 0
        THEN o.subtotal / (SELECT COUNT(*) FROM staging.stg_order_items_mv i WHERE i.order_id = o.order_id)
        ELSE 0
    END as average_item_value,
    o.days_to_ship,
    o.days_in_transit,
    o.total_delivery_days,
    o.is_paid,
    o.order_status = 'delivered' as is_delivered,
    o.order_status = 'cancelled' as is_cancelled,
    o.discount_amount > 0 as has_discount,
    o._source_system

FROM staging.stg_orders_mv o
LEFT JOIN mart.dim_customer c ON o.customer_id = c.customer_id AND c.is_current = true
LEFT JOIN mart.dim_date od ON o.order_date = od.date_actual
LEFT JOIN mart.dim_date sd ON o.shipped_timestamp::DATE = sd.date_actual
LEFT JOIN mart.dim_date dd ON o.delivered_timestamp::DATE = dd.date_actual;

-- Load fact_order_item
INSERT INTO mart.fact_order_item (
    order_item_id, order_sk, order_id, product_sk, order_date_sk,
    sku, fulfillment_status, warehouse_location,
    quantity, unit_price, extended_price, discount_percent, discount_amount, line_total,
    unit_cost, line_profit, profit_margin, source_system
)
SELECT
    i.order_item_id,
    fo.order_sk,
    i.order_id,
    p.product_sk,
    fo.order_date_sk,
    i.sku,
    i.fulfillment_status,
    i.warehouse_location,
    i.quantity,
    i.unit_price,
    i.extended_price,
    i.discount_percent,
    i.line_discount_amount,
    i.line_total,
    p.cost_price as unit_cost,
    (i.line_total - COALESCE(p.cost_price, 0) * i.quantity) as line_profit,
    CASE
        WHEN COALESCE(p.cost_price, 0) > 0
        THEN ROUND((i.line_total - p.cost_price * i.quantity) / (p.cost_price * i.quantity) * 100, 2)
        ELSE NULL
    END as profit_margin,
    i._source_system

FROM staging.stg_order_items_mv i
LEFT JOIN mart.fact_order fo ON i.order_id = fo.order_id
LEFT JOIN mart.dim_product p ON i.product_id = p.product_id AND p.is_current = true;
