-- =============================================================================
-- MART LAYER: Aggregate Tables and Analytical Views
-- =============================================================================
-- Pre-computed aggregates for reporting and dashboards

SET search_path TO mart;

-- =============================================================================
-- Daily Sales Aggregate
-- =============================================================================
DROP TABLE IF EXISTS mart.agg_daily_sales CASCADE;

CREATE TABLE mart.agg_daily_sales (
    date_sk INTEGER PRIMARY KEY REFERENCES mart.dim_date(date_sk),
    date_actual DATE NOT NULL,
    year_month VARCHAR(10),
    year_quarter VARCHAR(10),

    -- Order metrics
    order_count INTEGER,
    item_count INTEGER,
    customer_count INTEGER,
    new_customer_count INTEGER,

    -- Revenue metrics
    gross_revenue DECIMAL(14,2),
    discount_amount DECIMAL(12,2),
    net_revenue DECIMAL(14,2),
    tax_collected DECIMAL(12,2),
    shipping_revenue DECIMAL(12,2),
    total_revenue DECIMAL(14,2),

    -- Average metrics
    avg_order_value DECIMAL(10,2),
    avg_items_per_order DECIMAL(5,2),
    avg_discount_percent DECIMAL(5,2),

    -- Fulfillment metrics
    orders_shipped INTEGER,
    orders_delivered INTEGER,
    orders_cancelled INTEGER,
    avg_delivery_days DECIMAL(5,2),

    -- Calculated at load time
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE mart.agg_daily_sales IS 'Daily aggregated sales metrics for trend analysis';

-- Populate daily sales aggregate
INSERT INTO mart.agg_daily_sales (
    date_sk, date_actual, year_month, year_quarter,
    order_count, item_count, customer_count, new_customer_count,
    gross_revenue, discount_amount, net_revenue, tax_collected,
    shipping_revenue, total_revenue, avg_order_value, avg_items_per_order,
    avg_discount_percent, orders_shipped, orders_delivered, orders_cancelled,
    avg_delivery_days
)
SELECT
    d.date_sk,
    d.date_actual,
    d.year_month,
    d.year_quarter,

    COUNT(DISTINCT fo.order_sk) as order_count,
    SUM(fo.item_count) as item_count,
    COUNT(DISTINCT fo.customer_sk) as customer_count,
    COUNT(DISTINCT CASE
        WHEN c.registration_date::DATE = d.date_actual THEN c.customer_sk
    END) as new_customer_count,

    SUM(fo.subtotal) as gross_revenue,
    SUM(fo.discount_amount) as discount_amount,
    SUM(fo.net_revenue) as net_revenue,
    SUM(fo.tax_amount) as tax_collected,
    SUM(fo.shipping_cost) as shipping_revenue,
    SUM(fo.total_amount) as total_revenue,

    AVG(fo.total_amount) as avg_order_value,
    AVG(fo.item_count) as avg_items_per_order,
    AVG(CASE WHEN fo.subtotal > 0 THEN fo.discount_amount / fo.subtotal * 100 ELSE 0 END) as avg_discount_percent,

    COUNT(DISTINCT CASE WHEN fo.order_status IN ('shipped', 'delivered') THEN fo.order_sk END) as orders_shipped,
    COUNT(DISTINCT CASE WHEN fo.is_delivered THEN fo.order_sk END) as orders_delivered,
    COUNT(DISTINCT CASE WHEN fo.is_cancelled THEN fo.order_sk END) as orders_cancelled,
    AVG(fo.total_delivery_days) as avg_delivery_days

FROM mart.dim_date d
LEFT JOIN mart.fact_order fo ON d.date_sk = fo.order_date_sk
LEFT JOIN mart.dim_customer c ON fo.customer_sk = c.customer_sk
WHERE d.date_actual <= CURRENT_DATE
GROUP BY d.date_sk, d.date_actual, d.year_month, d.year_quarter
HAVING COUNT(fo.order_sk) > 0;

CREATE INDEX idx_agg_daily_sales_date ON mart.agg_daily_sales(date_actual);
CREATE INDEX idx_agg_daily_sales_month ON mart.agg_daily_sales(year_month);

-- =============================================================================
-- Product Performance Aggregate
-- =============================================================================
DROP TABLE IF EXISTS mart.agg_product_performance CASCADE;

CREATE TABLE mart.agg_product_performance (
    product_sk INTEGER PRIMARY KEY REFERENCES mart.dim_product(product_sk),
    product_id VARCHAR(50),
    product_name VARCHAR(255),
    category_name VARCHAR(100),
    subcategory_name VARCHAR(100),
    brand VARCHAR(100),

    -- Sales metrics
    total_orders INTEGER,
    total_quantity_sold INTEGER,
    total_revenue DECIMAL(14,2),
    total_profit DECIMAL(14,2),
    avg_selling_price DECIMAL(10,2),
    avg_profit_margin DECIMAL(5,2),

    -- Order metrics
    avg_order_quantity DECIMAL(5,2),
    unique_customers INTEGER,

    -- Time-based
    first_order_date DATE,
    last_order_date DATE,
    days_since_last_sale INTEGER,

    -- Ranking
    revenue_rank INTEGER,
    quantity_rank INTEGER,

    -- Calculated
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE mart.agg_product_performance IS 'Product-level aggregated performance metrics';

-- Populate product performance
INSERT INTO mart.agg_product_performance (
    product_sk, product_id, product_name, category_name, subcategory_name, brand,
    total_orders, total_quantity_sold, total_revenue, total_profit, avg_selling_price,
    avg_profit_margin, avg_order_quantity, unique_customers, first_order_date,
    last_order_date, days_since_last_sale, revenue_rank, quantity_rank
)
SELECT
    p.product_sk,
    p.product_id,
    p.product_name,
    p.category_name,
    p.subcategory_name,
    p.brand,

    COUNT(DISTINCT foi.order_sk) as total_orders,
    SUM(foi.quantity) as total_quantity_sold,
    SUM(foi.line_total) as total_revenue,
    SUM(foi.line_profit) as total_profit,
    AVG(foi.unit_price) as avg_selling_price,
    AVG(foi.profit_margin) as avg_profit_margin,
    AVG(foi.quantity) as avg_order_quantity,
    COUNT(DISTINCT fo.customer_sk) as unique_customers,

    MIN(d.date_actual) as first_order_date,
    MAX(d.date_actual) as last_order_date,
    CURRENT_DATE - MAX(d.date_actual) as days_since_last_sale,

    RANK() OVER (ORDER BY SUM(foi.line_total) DESC NULLS LAST) as revenue_rank,
    RANK() OVER (ORDER BY SUM(foi.quantity) DESC NULLS LAST) as quantity_rank

FROM mart.dim_product p
LEFT JOIN mart.fact_order_item foi ON p.product_sk = foi.product_sk
LEFT JOIN mart.fact_order fo ON foi.order_sk = fo.order_sk
LEFT JOIN mart.dim_date d ON fo.order_date_sk = d.date_sk
WHERE p.is_current = true
GROUP BY p.product_sk, p.product_id, p.product_name, p.category_name,
         p.subcategory_name, p.brand;

CREATE INDEX idx_agg_product_category ON mart.agg_product_performance(category_name);
CREATE INDEX idx_agg_product_brand ON mart.agg_product_performance(brand);

-- =============================================================================
-- Customer Lifetime Value View
-- =============================================================================
DROP VIEW IF EXISTS mart.v_customer_lifetime_value CASCADE;

CREATE VIEW mart.v_customer_lifetime_value AS
SELECT
    c.customer_sk,
    c.customer_id,
    c.full_name,
    c.email,
    c.loyalty_tier,
    c.customer_segment,
    c.registration_date,

    -- Order metrics
    COUNT(DISTINCT fo.order_sk) as total_orders,
    SUM(fo.item_count) as total_items,

    -- Revenue metrics
    COALESCE(SUM(fo.total_amount), 0) as lifetime_revenue,
    COALESCE(AVG(fo.total_amount), 0) as avg_order_value,
    COALESCE(MAX(fo.total_amount), 0) as max_order_value,
    COALESCE(MIN(fo.total_amount), 0) as min_order_value,

    -- Time-based
    MIN(d.date_actual) as first_purchase_date,
    MAX(d.date_actual) as last_purchase_date,
    CURRENT_DATE - MAX(d.date_actual) as days_since_last_purchase,
    CASE
        WHEN COUNT(fo.order_sk) > 1
        THEN (MAX(d.date_actual) - MIN(d.date_actual)) / (COUNT(fo.order_sk) - 1)
        ELSE NULL
    END::INTEGER as avg_days_between_orders,

    -- Status
    CASE
        WHEN MAX(d.date_actual) >= CURRENT_DATE - INTERVAL '30 days' THEN 'Active'
        WHEN MAX(d.date_actual) >= CURRENT_DATE - INTERVAL '90 days' THEN 'At Risk'
        WHEN MAX(d.date_actual) >= CURRENT_DATE - INTERVAL '180 days' THEN 'Dormant'
        WHEN MAX(d.date_actual) IS NOT NULL THEN 'Churned'
        ELSE 'Never Purchased'
    END as customer_status,

    -- CLV Tier
    CASE
        WHEN COALESCE(SUM(fo.total_amount), 0) >= 5000 THEN 'High'
        WHEN COALESCE(SUM(fo.total_amount), 0) >= 1000 THEN 'Medium'
        WHEN COALESCE(SUM(fo.total_amount), 0) > 0 THEN 'Low'
        ELSE 'No Revenue'
    END as clv_tier

FROM mart.dim_customer c
LEFT JOIN mart.fact_order fo ON c.customer_sk = fo.customer_sk
LEFT JOIN mart.dim_date d ON fo.order_date_sk = d.date_sk
WHERE c.is_current = true
GROUP BY c.customer_sk, c.customer_id, c.full_name, c.email,
         c.loyalty_tier, c.customer_segment, c.registration_date;

COMMENT ON VIEW mart.v_customer_lifetime_value IS 'Customer lifetime value metrics for retention analysis';

-- =============================================================================
-- Sales by Category View (Lineage: Shows transformation from raw -> staging -> mart)
-- =============================================================================
DROP VIEW IF EXISTS mart.v_sales_by_category CASCADE;

CREATE VIEW mart.v_sales_by_category AS
SELECT
    p.category_name,
    p.subcategory_name,
    d.year_actual,
    d.quarter_actual,
    d.month_actual,
    d.month_name,

    COUNT(DISTINCT fo.order_sk) as order_count,
    COUNT(DISTINCT fo.customer_sk) as unique_customers,
    SUM(foi.quantity) as units_sold,
    SUM(foi.line_total) as revenue,
    SUM(foi.line_profit) as profit,
    AVG(foi.profit_margin) as avg_margin

FROM mart.fact_order_item foi
JOIN mart.fact_order fo ON foi.order_sk = fo.order_sk
JOIN mart.dim_product p ON foi.product_sk = p.product_sk
JOIN mart.dim_date d ON fo.order_date_sk = d.date_sk
GROUP BY p.category_name, p.subcategory_name,
         d.year_actual, d.quarter_actual, d.month_actual, d.month_name;

COMMENT ON VIEW mart.v_sales_by_category IS 'Monthly sales breakdown by product category';

-- =============================================================================
-- Executive Dashboard View (Complex lineage across multiple tables)
-- =============================================================================
DROP VIEW IF EXISTS mart.v_executive_dashboard CASCADE;

CREATE VIEW mart.v_executive_dashboard AS
WITH daily_metrics AS (
    SELECT
        date_actual,
        year_month,
        order_count,
        net_revenue,
        customer_count,
        new_customer_count
    FROM mart.agg_daily_sales
),
monthly_totals AS (
    SELECT
        year_month,
        SUM(order_count) as total_orders,
        SUM(net_revenue) as total_revenue,
        SUM(customer_count) as total_customers,
        SUM(new_customer_count) as new_customers
    FROM daily_metrics
    GROUP BY year_month
)
SELECT
    mt.year_month,
    mt.total_orders,
    mt.total_revenue,
    mt.total_customers,
    mt.new_customers,
    mt.total_revenue / NULLIF(mt.total_orders, 0) as avg_order_value,
    LAG(mt.total_revenue) OVER (ORDER BY mt.year_month) as prev_month_revenue,
    (mt.total_revenue - LAG(mt.total_revenue) OVER (ORDER BY mt.year_month)) /
        NULLIF(LAG(mt.total_revenue) OVER (ORDER BY mt.year_month), 0) * 100 as revenue_growth_pct
FROM monthly_totals mt
ORDER BY mt.year_month;

COMMENT ON VIEW mart.v_executive_dashboard IS 'High-level executive metrics with month-over-month comparison';
