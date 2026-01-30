-- =============================================================================
-- RAW LAYER: Products Source Data
-- =============================================================================
-- Simulates raw data extracted from product catalog system

SET search_path TO raw;

DROP TABLE IF EXISTS raw.products CASCADE;

CREATE TABLE raw.products (
    _extract_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    _source_system VARCHAR(50) DEFAULT 'catalog_v3',
    _batch_id VARCHAR(36),

    product_id VARCHAR(50),
    sku VARCHAR(50),
    product_name VARCHAR(255),
    description TEXT,
    category_id VARCHAR(50),
    category_name VARCHAR(100),
    subcategory_id VARCHAR(50),
    subcategory_name VARCHAR(100),
    brand VARCHAR(100),

    -- Pricing (strings from source)
    unit_price VARCHAR(20),
    cost_price VARCHAR(20),
    currency VARCHAR(10),

    -- Inventory
    stock_quantity VARCHAR(20),
    reorder_level VARCHAR(20),
    warehouse_location VARCHAR(50),

    -- Product attributes
    weight_kg VARCHAR(20),
    dimensions_cm VARCHAR(50),
    color VARCHAR(50),
    size VARCHAR(20),

    -- Status
    is_active VARCHAR(10),
    launch_date VARCHAR(30),
    discontinue_date VARCHAR(30),

    -- Metadata
    created_at VARCHAR(30),
    updated_at VARCHAR(30)
);

COMMENT ON TABLE raw.products IS 'Raw product catalog data from inventory management system';

INSERT INTO raw.products (
    _batch_id, product_id, sku, product_name, description, category_id, category_name,
    subcategory_id, subcategory_name, brand, unit_price, cost_price, currency,
    stock_quantity, reorder_level, warehouse_location, weight_kg, dimensions_cm,
    color, size, is_active, launch_date, discontinue_date, created_at, updated_at
) VALUES
    -- Electronics
    ('batch-001', 'P001', 'ELEC-PHONE-001', 'SmartPhone Pro X', 'Latest flagship smartphone with advanced features', 'CAT001', 'Electronics', 'SUB001', 'Mobile Phones', 'TechBrand', '999.99', '650.00', 'USD', '500', '50', 'WH-A1', '0.185', '15x7x0.8', 'Black', NULL, 'true', '2023-01-15', NULL, '2023-01-10', '2024-01-05'),
    ('batch-001', 'P002', 'ELEC-PHONE-002', 'SmartPhone Lite', 'Budget-friendly smartphone', 'CAT001', 'Electronics', 'SUB001', 'Mobile Phones', 'TechBrand', '499.99', '320.00', 'USD', '800', '100', 'WH-A1', '0.165', '14x6.5x0.75', 'Silver', NULL, 'true', '2023-03-20', NULL, '2023-03-15', '2024-01-08'),
    ('batch-001', 'P003', 'ELEC-LAPTOP-001', 'ProBook 15', 'Professional laptop for business users', 'CAT001', 'Electronics', 'SUB002', 'Laptops', 'CompuTech', '1299.99', '850.00', 'USD', '200', '25', 'WH-A2', '1.8', '35x24x1.8', 'Space Gray', '15"', 'true', '2022-09-01', NULL, '2022-08-25', '2024-01-10'),
    ('batch-001', 'P004', 'ELEC-LAPTOP-002', 'GamerBook Ultra', 'High-performance gaming laptop', 'CAT001', 'Electronics', 'SUB002', 'Laptops', 'GameTech', '2499.99', '1800.00', 'USD', '75', '10', 'WH-A2', '2.5', '38x26x2.5', 'Black', '17"', 'true', '2023-06-15', NULL, '2023-06-10', '2024-01-12'),
    ('batch-001', 'P005', 'ELEC-TABLET-001', 'TabletMax 10', '10-inch tablet for entertainment', 'CAT001', 'Electronics', 'SUB003', 'Tablets', 'TechBrand', '599.99', '380.00', 'USD', '350', '40', 'WH-A1', '0.45', '25x17x0.6', 'White', '10"', 'true', '2023-02-28', NULL, '2023-02-20', '2024-01-06'),

    -- Clothing
    ('batch-001', 'P006', 'CLTH-SHIRT-001', 'Classic Cotton Shirt', 'Premium cotton dress shirt', 'CAT002', 'Clothing', 'SUB004', 'Shirts', 'FashionCo', '79.99', '35.00', 'USD', '1000', '150', 'WH-B1', '0.3', '40x30x2', 'White', 'M', 'true', '2022-04-01', NULL, '2022-03-25', '2024-01-03'),
    ('batch-001', 'P007', 'CLTH-SHIRT-002', 'Classic Cotton Shirt', 'Premium cotton dress shirt', 'CAT002', 'Clothing', 'SUB004', 'Shirts', 'FashionCo', '79.99', '35.00', 'USD', '850', '150', 'WH-B1', '0.3', '40x30x2', 'Blue', 'M', 'true', '2022-04-01', NULL, '2022-03-25', '2024-01-03'),
    ('batch-001', 'P008', 'CLTH-JEANS-001', 'Slim Fit Jeans', 'Modern slim fit denim jeans', 'CAT002', 'Clothing', 'SUB005', 'Pants', 'DenimWorld', '89.99', '40.00', 'USD', '600', '80', 'WH-B1', '0.5', '35x25x3', 'Dark Blue', '32', 'true', '2022-06-15', NULL, '2022-06-10', '2024-01-07'),
    ('batch-001', 'P009', 'CLTH-JACKET-001', 'Winter Down Jacket', 'Warm winter jacket with down filling', 'CAT002', 'Clothing', 'SUB006', 'Outerwear', 'WinterWear', '199.99', '95.00', 'USD', '300', '50', 'WH-B2', '0.8', '60x50x10', 'Navy', 'L', 'true', '2022-10-01', NULL, '2022-09-25', '2024-01-04'),

    -- Home & Garden
    ('batch-001', 'P010', 'HOME-FURN-001', 'Modern Coffee Table', 'Contemporary glass coffee table', 'CAT003', 'Home & Garden', 'SUB007', 'Furniture', 'HomeStyle', '299.99', '150.00', 'USD', '50', '10', 'WH-C1', '25.0', '120x60x45', 'Clear/Chrome', NULL, 'true', '2021-08-10', NULL, '2021-08-05', '2024-01-02'),
    ('batch-001', 'P011', 'HOME-LIGHT-001', 'LED Floor Lamp', 'Adjustable LED floor lamp', 'CAT003', 'Home & Garden', 'SUB008', 'Lighting', 'BrightHome', '129.99', '55.00', 'USD', '200', '30', 'WH-C1', '3.5', '30x30x160', 'Brass', NULL, 'true', '2022-01-20', NULL, '2022-01-15', '2024-01-05'),
    ('batch-001', 'P012', 'HOME-DECOR-001', 'Ceramic Vase Set', 'Set of 3 decorative ceramic vases', 'CAT003', 'Home & Garden', 'SUB009', 'Decor', 'ArtCraft', '59.99', '22.00', 'USD', '400', '60', 'WH-C2', '2.0', '25x25x30', 'White', NULL, 'true', '2022-05-01', NULL, '2022-04-25', '2024-01-08'),

    -- Sports & Outdoors
    ('batch-001', 'P013', 'SPRT-BIKE-001', 'Mountain Bike Pro', 'Professional mountain bike', 'CAT004', 'Sports & Outdoors', 'SUB010', 'Cycling', 'BikeWorld', '1499.99', '900.00', 'USD', '30', '5', 'WH-D1', '12.0', '180x60x100', 'Red', 'L', 'true', '2022-07-01', NULL, '2022-06-25', '2024-01-10'),
    ('batch-001', 'P014', 'SPRT-CAMP-001', 'Camping Tent 4P', '4-person waterproof camping tent', 'CAT004', 'Sports & Outdoors', 'SUB011', 'Camping', 'OutdoorPro', '249.99', '120.00', 'USD', '150', '20', 'WH-D1', '4.5', '50x20x20', 'Green', NULL, 'true', '2021-05-15', NULL, '2021-05-10', '2024-01-06'),
    ('batch-001', 'P015', 'SPRT-FITNESS-001', 'Adjustable Dumbbell Set', 'Adjustable weight dumbbell set', 'CAT004', 'Sports & Outdoors', 'SUB012', 'Fitness', 'FitGear', '399.99', '200.00', 'USD', '100', '15', 'WH-D2', '25.0', '40x20x20', 'Black', NULL, 'true', '2022-02-01', NULL, '2022-01-25', '2024-01-09'),

    -- Books & Media
    ('batch-001', 'P016', 'BOOK-FICT-001', 'The Great Adventure', 'Bestselling fiction novel', 'CAT005', 'Books & Media', 'SUB013', 'Fiction', 'BookHouse', '24.99', '8.00', 'USD', '500', '100', 'WH-E1', '0.4', '22x15x3', NULL, NULL, 'true', '2023-05-01', NULL, '2023-04-25', '2024-01-03'),
    ('batch-001', 'P017', 'BOOK-TECH-001', 'Data Engineering Handbook', 'Complete guide to data engineering', 'CAT005', 'Books & Media', 'SUB014', 'Technology', 'TechPress', '49.99', '18.00', 'USD', '300', '50', 'WH-E1', '0.6', '25x18x4', NULL, NULL, 'true', '2023-08-15', NULL, '2023-08-10', '2024-01-11'),

    -- Discontinued products
    ('batch-001', 'P018', 'ELEC-PHONE-OLD', 'SmartPhone Classic', 'Previous generation smartphone', 'CAT001', 'Electronics', 'SUB001', 'Mobile Phones', 'TechBrand', '299.99', '180.00', 'USD', '0', '0', 'WH-A1', '0.175', '14x6x0.9', 'Black', NULL, 'false', '2020-01-15', '2023-06-01', '2020-01-10', '2023-06-01'),

    -- Products with data issues
    ('batch-001', 'P019', 'ELEC-ACC-001', 'Wireless Charger', 'Fast wireless charging pad', 'CAT001', 'Electronics', 'SUB015', 'Accessories', 'TechBrand', '49.99', NULL, 'USD', '-5', '10', 'WH-A1', '0.15', '10x10x1', 'Black', NULL, 'true', '2023-04-01', NULL, '2023-03-28', '2024-01-07'),  -- Negative stock, null cost
    ('batch-001', 'P020', 'MISC-001', NULL, 'Mystery product without name', 'CAT099', 'Unknown', NULL, NULL, NULL, '9.99', '5.00', 'USD', '1000', NULL, NULL, NULL, NULL, NULL, NULL, 'true', NULL, NULL, '2024-01-01', '2024-01-01');  -- Missing product name

CREATE INDEX idx_raw_products_product_id ON raw.products(product_id);
CREATE INDEX idx_raw_products_category ON raw.products(category_id);
CREATE INDEX idx_raw_products_sku ON raw.products(sku);
