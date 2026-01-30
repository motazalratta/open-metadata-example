-- =============================================================================
-- RAW LAYER: Orders and Order Items Source Data
-- =============================================================================
-- Simulates raw transactional data from e-commerce order system

SET search_path TO raw;

DROP TABLE IF EXISTS raw.order_items CASCADE;
DROP TABLE IF EXISTS raw.orders CASCADE;

-- Orders table
CREATE TABLE raw.orders (
    _extract_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    _source_system VARCHAR(50) DEFAULT 'ecommerce_v2',
    _batch_id VARCHAR(36),

    order_id VARCHAR(50),
    customer_id VARCHAR(50),
    order_date VARCHAR(30),
    order_status VARCHAR(50),

    -- Shipping info
    shipping_address_line1 VARCHAR(255),
    shipping_address_line2 VARCHAR(255),
    shipping_city VARCHAR(100),
    shipping_state VARCHAR(100),
    shipping_postal_code VARCHAR(20),
    shipping_country VARCHAR(100),
    shipping_method VARCHAR(50),
    shipping_cost VARCHAR(20),

    -- Order totals (strings from source)
    subtotal VARCHAR(20),
    tax_amount VARCHAR(20),
    discount_amount VARCHAR(20),
    total_amount VARCHAR(20),

    -- Payment
    payment_method VARCHAR(50),
    payment_status VARCHAR(50),

    -- Dates
    shipped_date VARCHAR(30),
    delivered_date VARCHAR(30),

    -- Metadata
    created_at VARCHAR(30),
    updated_at VARCHAR(30),
    notes TEXT
);

COMMENT ON TABLE raw.orders IS 'Raw order header data from e-commerce transaction system';

-- Order Items table
CREATE TABLE raw.order_items (
    _extract_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    _source_system VARCHAR(50) DEFAULT 'ecommerce_v2',
    _batch_id VARCHAR(36),

    order_item_id VARCHAR(50),
    order_id VARCHAR(50),
    product_id VARCHAR(50),
    sku VARCHAR(50),

    quantity VARCHAR(10),
    unit_price VARCHAR(20),
    discount_percent VARCHAR(10),
    line_total VARCHAR(20),

    -- Fulfillment
    fulfillment_status VARCHAR(50),
    warehouse_location VARCHAR(50),

    created_at VARCHAR(30),
    updated_at VARCHAR(30)
);

COMMENT ON TABLE raw.order_items IS 'Raw order line item data from e-commerce transaction system';

-- Insert sample orders
INSERT INTO raw.orders (
    _batch_id, order_id, customer_id, order_date, order_status,
    shipping_address_line1, shipping_address_line2, shipping_city, shipping_state,
    shipping_postal_code, shipping_country, shipping_method, shipping_cost,
    subtotal, tax_amount, discount_amount, total_amount,
    payment_method, payment_status, shipped_date, delivered_date,
    created_at, updated_at, notes
) VALUES
    -- Completed orders
    ('batch-001', 'ORD-2024-0001', 'C001', '2024-01-05 10:30:00', 'delivered', '123 Main St', 'Apt 4B', 'New York', 'NY', '10001', 'USA', 'express', '15.99', '1499.98', '119.99', '0.00', '1635.96', 'credit_card', 'paid', '2024-01-06 14:00:00', '2024-01-08 11:30:00', '2024-01-05 10:30:00', '2024-01-08 11:30:00', 'Gift wrapped'),
    ('batch-001', 'ORD-2024-0002', 'C002', '2024-01-06 14:45:00', 'delivered', '456 Oak Ave', NULL, 'Los Angeles', 'CA', '90001', 'USA', 'standard', '9.99', '599.99', '49.49', '59.99', '599.48', 'paypal', 'paid', '2024-01-08 09:00:00', '2024-01-12 16:45:00', '2024-01-06 14:45:00', '2024-01-12 16:45:00', NULL),
    ('batch-001', 'ORD-2024-0003', 'C003', '2024-01-07 09:15:00', 'delivered', '789 Pine Rd', 'Suite 100', 'Chicago', 'IL', '60601', 'USA', 'express', '15.99', '89.99', '7.19', '0.00', '113.17', 'credit_card', 'paid', '2024-01-08 10:30:00', '2024-01-10 14:00:00', '2024-01-07 09:15:00', '2024-01-10 14:00:00', NULL),
    ('batch-001', 'ORD-2024-0004', 'C004', '2024-01-08 11:00:00', 'shipped', '321 Elm St', NULL, 'Houston', 'TX', '77001', 'USA', 'standard', '9.99', '299.99', '24.74', '30.00', '304.72', 'credit_card', 'paid', '2024-01-10 08:00:00', NULL, '2024-01-08 11:00:00', '2024-01-10 08:00:00', 'Handle with care'),
    ('batch-001', 'ORD-2024-0005', 'C005', '2024-01-09 16:30:00', 'processing', '654 Maple Dr', NULL, 'Phoenix', 'AZ', '85001', 'USA', 'standard', '9.99', '159.98', '13.19', '0.00', '183.16', 'debit_card', 'paid', NULL, NULL, '2024-01-09 16:30:00', '2024-01-09 16:30:00', NULL),

    -- More orders for volume
    ('batch-001', 'ORD-2024-0006', 'C007', '2024-01-10 08:45:00', 'delivered', '147 Birch Way', NULL, 'San Antonio', 'TX', '78201', 'USA', 'express', '15.99', '2599.98', '214.49', '259.99', '2570.47', 'credit_card', 'paid', '2024-01-11 09:00:00', '2024-01-13 15:30:00', '2024-01-10 08:45:00', '2024-01-13 15:30:00', 'VIP customer'),
    ('batch-001', 'ORD-2024-0007', 'C009', '2024-01-11 13:20:00', 'delivered', '369 Walnut Blvd', 'Unit 5', 'Dallas', 'TX', '75201', 'USA', 'standard', '9.99', '179.98', '14.84', '0.00', '204.81', 'paypal', 'paid', '2024-01-13 10:00:00', '2024-01-16 11:00:00', '2024-01-11 13:20:00', '2024-01-16 11:00:00', NULL),
    ('batch-001', 'ORD-2024-0008', 'C011', '2024-01-12 10:00:00', 'delivered', '852 Oak Park', NULL, 'Austin', 'TX', '78701', 'USA', 'express', '15.99', '1799.98', '148.49', '179.99', '1784.47', 'credit_card', 'paid', '2024-01-13 14:00:00', '2024-01-15 09:45:00', '2024-01-12 10:00:00', '2024-01-15 09:45:00', NULL),
    ('batch-001', 'ORD-2024-0009', 'C012', '2024-01-13 15:45:00', 'shipped', '963 Pine Grove', 'Apt 12', 'Jacksonville', 'FL', '32201', 'USA', 'standard', '9.99', '449.97', '37.12', '44.99', '452.09', 'debit_card', 'paid', '2024-01-15 11:00:00', NULL, '2024-01-13 15:45:00', '2024-01-15 11:00:00', NULL),
    ('batch-001', 'ORD-2024-0010', 'C014', '2024-01-14 09:30:00', 'processing', '267 Cedar Ridge', 'Suite 5A', 'Columbus', 'OH', '43201', 'USA', 'express', '15.99', '649.98', '53.62', '0.00', '719.59', 'credit_card', 'paid', NULL, NULL, '2024-01-14 09:30:00', '2024-01-14 09:30:00', NULL),

    -- Orders with issues
    ('batch-001', 'ORD-2024-0011', 'C015', '2024-01-14 14:00:00', 'cancelled', '378 Birch Lane', NULL, 'Charlotte', 'NC', '28201', 'USA', 'standard', '9.99', '199.99', '16.49', '0.00', '226.47', 'credit_card', 'refunded', NULL, NULL, '2024-01-14 14:00:00', '2024-01-15 10:00:00', 'Customer requested cancellation'),
    ('batch-001', 'ORD-2024-0012', 'C001', '2024-01-15 11:30:00', 'pending', '123 Main St', 'Apt 4B', 'New York', 'NY', '10001', 'USA', 'express', '15.99', '999.99', '82.49', '100.00', '998.47', 'credit_card', 'pending', NULL, NULL, '2024-01-15 11:30:00', '2024-01-15 11:30:00', NULL),  -- Payment pending

    -- Historical orders (for trend analysis)
    ('batch-001', 'ORD-2023-0500', 'C002', '2023-12-15 10:00:00', 'delivered', '456 Oak Ave', NULL, 'Los Angeles', 'CA', '90001', 'USA', 'standard', '9.99', '349.99', '28.87', '0.00', '388.85', 'paypal', 'paid', '2023-12-17 09:00:00', '2023-12-20 14:30:00', '2023-12-15 10:00:00', '2023-12-20 14:30:00', 'Holiday order'),
    ('batch-001', 'ORD-2023-0501', 'C003', '2023-12-20 14:30:00', 'delivered', '789 Pine Rd', 'Suite 100', 'Chicago', 'IL', '60601', 'USA', 'express', '15.99', '599.99', '49.49', '60.00', '605.47', 'credit_card', 'paid', '2023-12-21 10:00:00', '2023-12-23 11:00:00', '2023-12-20 14:30:00', '2023-12-23 11:00:00', 'Christmas gift'),
    ('batch-001', 'ORD-2023-0502', 'C007', '2023-12-28 09:15:00', 'delivered', '147 Birch Way', NULL, 'San Antonio', 'TX', '78201', 'USA', 'standard', '9.99', '129.99', '10.72', '0.00', '150.70', 'debit_card', 'paid', '2023-12-30 08:00:00', '2024-01-02 16:00:00', '2023-12-28 09:15:00', '2024-01-02 16:00:00', NULL);

-- Insert order items
INSERT INTO raw.order_items (
    _batch_id, order_item_id, order_id, product_id, sku,
    quantity, unit_price, discount_percent, line_total,
    fulfillment_status, warehouse_location, created_at, updated_at
) VALUES
    -- ORD-2024-0001 items
    ('batch-001', 'OI-0001-001', 'ORD-2024-0001', 'P001', 'ELEC-PHONE-001', '1', '999.99', '0', '999.99', 'delivered', 'WH-A1', '2024-01-05 10:30:00', '2024-01-08 11:30:00'),
    ('batch-001', 'OI-0001-002', 'ORD-2024-0001', 'P002', 'ELEC-PHONE-002', '1', '499.99', '0', '499.99', 'delivered', 'WH-A1', '2024-01-05 10:30:00', '2024-01-08 11:30:00'),

    -- ORD-2024-0002 items
    ('batch-001', 'OI-0002-001', 'ORD-2024-0002', 'P005', 'ELEC-TABLET-001', '1', '599.99', '10', '599.99', 'delivered', 'WH-A1', '2024-01-06 14:45:00', '2024-01-12 16:45:00'),

    -- ORD-2024-0003 items
    ('batch-001', 'OI-0003-001', 'ORD-2024-0003', 'P008', 'CLTH-JEANS-001', '1', '89.99', '0', '89.99', 'delivered', 'WH-B1', '2024-01-07 09:15:00', '2024-01-10 14:00:00'),

    -- ORD-2024-0004 items
    ('batch-001', 'OI-0004-001', 'ORD-2024-0004', 'P010', 'HOME-FURN-001', '1', '299.99', '10', '299.99', 'shipped', 'WH-C1', '2024-01-08 11:00:00', '2024-01-10 08:00:00'),

    -- ORD-2024-0005 items
    ('batch-001', 'OI-0005-001', 'ORD-2024-0005', 'P006', 'CLTH-SHIRT-001', '2', '79.99', '0', '159.98', 'processing', 'WH-B1', '2024-01-09 16:30:00', '2024-01-09 16:30:00'),

    -- ORD-2024-0006 items (large order)
    ('batch-001', 'OI-0006-001', 'ORD-2024-0006', 'P003', 'ELEC-LAPTOP-001', '1', '1299.99', '10', '1299.99', 'delivered', 'WH-A2', '2024-01-10 08:45:00', '2024-01-13 15:30:00'),
    ('batch-001', 'OI-0006-002', 'ORD-2024-0006', 'P003', 'ELEC-LAPTOP-001', '1', '1299.99', '10', '1299.99', 'delivered', 'WH-A2', '2024-01-10 08:45:00', '2024-01-13 15:30:00'),

    -- ORD-2024-0007 items
    ('batch-001', 'OI-0007-001', 'ORD-2024-0007', 'P006', 'CLTH-SHIRT-001', '1', '79.99', '0', '79.99', 'delivered', 'WH-B1', '2024-01-11 13:20:00', '2024-01-16 11:00:00'),
    ('batch-001', 'OI-0007-002', 'ORD-2024-0007', 'P007', 'CLTH-SHIRT-002', '1', '79.99', '0', '79.99', 'delivered', 'WH-B1', '2024-01-11 13:20:00', '2024-01-16 11:00:00'),
    ('batch-001', 'OI-0007-003', 'ORD-2024-0007', 'P016', 'BOOK-FICT-001', '1', '24.99', '20', '19.99', 'delivered', 'WH-E1', '2024-01-11 13:20:00', '2024-01-16 11:00:00'),

    -- ORD-2024-0008 items
    ('batch-001', 'OI-0008-001', 'ORD-2024-0008', 'P013', 'SPRT-BIKE-001', '1', '1499.99', '10', '1499.99', 'delivered', 'WH-D1', '2024-01-12 10:00:00', '2024-01-15 09:45:00'),
    ('batch-001', 'OI-0008-002', 'ORD-2024-0008', 'P010', 'HOME-FURN-001', '1', '299.99', '0', '299.99', 'delivered', 'WH-C1', '2024-01-12 10:00:00', '2024-01-15 09:45:00'),

    -- ORD-2024-0009 items
    ('batch-001', 'OI-0009-001', 'ORD-2024-0009', 'P014', 'SPRT-CAMP-001', '1', '249.99', '10', '249.99', 'shipped', 'WH-D1', '2024-01-13 15:45:00', '2024-01-15 11:00:00'),
    ('batch-001', 'OI-0009-002', 'ORD-2024-0009', 'P009', 'CLTH-JACKET-001', '1', '199.99', '0', '199.99', 'shipped', 'WH-B2', '2024-01-13 15:45:00', '2024-01-15 11:00:00'),

    -- ORD-2024-0010 items
    ('batch-001', 'OI-0010-001', 'ORD-2024-0010', 'P005', 'ELEC-TABLET-001', '1', '599.99', '0', '599.99', 'processing', 'WH-A1', '2024-01-14 09:30:00', '2024-01-14 09:30:00'),
    ('batch-001', 'OI-0010-002', 'ORD-2024-0010', 'P019', 'ELEC-ACC-001', '1', '49.99', '0', '49.99', 'processing', 'WH-A1', '2024-01-14 09:30:00', '2024-01-14 09:30:00'),

    -- ORD-2024-0011 items (cancelled)
    ('batch-001', 'OI-0011-001', 'ORD-2024-0011', 'P009', 'CLTH-JACKET-001', '1', '199.99', '0', '199.99', 'cancelled', 'WH-B2', '2024-01-14 14:00:00', '2024-01-15 10:00:00'),

    -- ORD-2024-0012 items
    ('batch-001', 'OI-0012-001', 'ORD-2024-0012', 'P001', 'ELEC-PHONE-001', '1', '999.99', '10', '999.99', 'pending', 'WH-A1', '2024-01-15 11:30:00', '2024-01-15 11:30:00'),

    -- Historical order items
    ('batch-001', 'OI-0500-001', 'ORD-2023-0500', 'P014', 'SPRT-CAMP-001', '1', '249.99', '0', '249.99', 'delivered', 'WH-D1', '2023-12-15 10:00:00', '2023-12-20 14:30:00'),
    ('batch-001', 'OI-0500-002', 'ORD-2023-0500', 'P015', 'SPRT-FITNESS-001', '1', '399.99', '25', '99.99', 'delivered', 'WH-D2', '2023-12-15 10:00:00', '2023-12-20 14:30:00'),
    ('batch-001', 'OI-0501-001', 'ORD-2023-0501', 'P005', 'ELEC-TABLET-001', '1', '599.99', '10', '599.99', 'delivered', 'WH-A1', '2023-12-20 14:30:00', '2023-12-23 11:00:00'),
    ('batch-001', 'OI-0502-001', 'ORD-2023-0502', 'P011', 'HOME-LIGHT-001', '1', '129.99', '0', '129.99', 'delivered', 'WH-C1', '2023-12-28 09:15:00', '2024-01-02 16:00:00');

CREATE INDEX idx_raw_orders_order_id ON raw.orders(order_id);
CREATE INDEX idx_raw_orders_customer_id ON raw.orders(customer_id);
CREATE INDEX idx_raw_orders_order_date ON raw.orders(order_date);
CREATE INDEX idx_raw_order_items_order_id ON raw.order_items(order_id);
CREATE INDEX idx_raw_order_items_product_id ON raw.order_items(product_id);
