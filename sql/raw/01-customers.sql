-- =============================================================================
-- RAW LAYER: Customers Source Data
-- =============================================================================
-- Simulates raw data extracted from an operational CRM system
-- Contains data quality issues that will be cleaned in staging

SET search_path TO raw;

-- Drop existing table if exists
DROP TABLE IF EXISTS raw.customers CASCADE;

-- Create raw customers table
CREATE TABLE raw.customers (
    _extract_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    _source_system VARCHAR(50) DEFAULT 'crm_v2',
    _batch_id VARCHAR(36),

    customer_id VARCHAR(50),
    first_name VARCHAR(100),
    last_name VARCHAR(100),
    email VARCHAR(255),
    phone VARCHAR(50),
    date_of_birth VARCHAR(20),  -- String format from source
    gender VARCHAR(20),

    -- Address fields (denormalized from source)
    address_line1 VARCHAR(255),
    address_line2 VARCHAR(255),
    city VARCHAR(100),
    state VARCHAR(100),
    postal_code VARCHAR(20),
    country VARCHAR(100),

    -- Account info
    registration_date VARCHAR(30),  -- String format from source
    account_status VARCHAR(50),
    loyalty_tier VARCHAR(50),
    marketing_consent BOOLEAN,

    -- Metadata
    last_activity_date VARCHAR(30),
    created_at VARCHAR(30),
    updated_at VARCHAR(30)
);

-- Add table comment
COMMENT ON TABLE raw.customers IS 'Raw customer data extracted from CRM system. Contains unvalidated data with potential quality issues.';

-- Add column comments
COMMENT ON COLUMN raw.customers._extract_timestamp IS 'Timestamp when the record was extracted';
COMMENT ON COLUMN raw.customers._source_system IS 'Source system identifier';
COMMENT ON COLUMN raw.customers._batch_id IS 'ETL batch identifier';
COMMENT ON COLUMN raw.customers.customer_id IS 'Unique customer identifier from source system';

-- Insert sample data with intentional data quality issues
INSERT INTO raw.customers (
    _batch_id, customer_id, first_name, last_name, email, phone,
    date_of_birth, gender, address_line1, address_line2, city, state,
    postal_code, country, registration_date, account_status, loyalty_tier,
    marketing_consent, last_activity_date, created_at, updated_at
) VALUES
    -- Normal records
    ('batch-001', 'C001', 'John', 'Smith', 'john.smith@email.com', '+1-555-0101', '1985-03-15', 'Male', '123 Main St', 'Apt 4B', 'New York', 'NY', '10001', 'USA', '2020-01-15 10:30:00', 'active', 'gold', true, '2024-01-10 15:30:00', '2020-01-15', '2024-01-10'),
    ('batch-001', 'C002', 'Jane', 'Doe', 'jane.doe@email.com', '+1-555-0102', '1990-07-22', 'Female', '456 Oak Ave', NULL, 'Los Angeles', 'CA', '90001', 'USA', '2020-02-20 14:45:00', 'active', 'platinum', true, '2024-01-12 09:15:00', '2020-02-20', '2024-01-12'),
    ('batch-001', 'C003', 'Bob', 'Johnson', 'bob.johnson@email.com', '+1-555-0103', '1978-11-30', 'Male', '789 Pine Rd', 'Suite 100', 'Chicago', 'IL', '60601', 'USA', '2019-06-10 09:00:00', 'active', 'silver', false, '2024-01-08 11:45:00', '2019-06-10', '2024-01-08'),

    -- Records with data quality issues
    ('batch-001', 'C004', 'Alice', 'Williams', 'alice.williams@email.com', '5550104', '03/25/1992', 'F', '321 Elm St', NULL, 'Houston', 'TX', '77001', 'United States', '2021-03-05', 'ACTIVE', 'Gold', true, '2024-01-05', '2021-03-05', '2024-01-05'),  -- Inconsistent formats
    ('batch-001', 'C005', 'Charlie', 'Brown', 'charlie.brown@email', '+1-555-0105', '1988-12-01', 'male', '654 Maple Dr', NULL, 'Phoenix', 'AZ', '85001', 'USA', '2020-08-12 16:20:00', 'active', NULL, true, '2023-12-20 14:00:00', '2020-08-12', '2023-12-20'),  -- Invalid email, null tier
    ('batch-001', 'C006', NULL, 'Davis', 'davis@email.com', '+1-555-0106', '1995-05-18', 'Male', '987 Cedar Ln', 'Bldg A', 'Philadelphia', 'PA', '19101', 'USA', '2022-01-30 11:15:00', 'suspended', 'bronze', false, '2023-11-15 10:30:00', '2022-01-30', '2023-11-15'),  -- Missing first name
    ('batch-001', 'C007', 'Diana', 'Miller', 'diana.miller@email.com', '+1-555-0107', '1982-09-08', 'Female', '147 Birch Way', NULL, 'San Antonio', 'TX', '78201', 'USA', '2019-11-20 08:45:00', 'active', 'gold', true, '2024-01-15 16:45:00', '2019-11-20', '2024-01-15'),
    ('batch-001', 'C008', 'Edward', 'Wilson', 'edward.wilson@email.com', '', '1975-02-28', 'Male', '258 Spruce Ct', NULL, 'San Diego', 'CA', '92101', 'USA', '2020-05-08 13:30:00', 'active', 'silver', true, '2024-01-11 12:00:00', '2020-05-08', '2024-01-11'),  -- Empty phone
    ('batch-001', 'C009', 'Fiona', 'Moore', 'fiona.moore@email.com', '+1-555-0109', '1998-06-14', 'Female', '369 Walnut Blvd', 'Unit 5', 'Dallas', 'TX', '75201', 'USA', '2021-07-25 10:00:00', 'active', 'platinum', true, '2024-01-14 08:30:00', '2021-07-25', '2024-01-14'),
    ('batch-001', 'C010', 'George', 'Taylor', 'george.taylor@email.com', '+1-555-0110', '1970-01-01', 'M', '741 Ash St', NULL, 'San Jose', 'CA', '95101', 'USA', '2018-09-15 15:00:00', 'inactive', 'bronze', false, '2022-06-30 09:45:00', '2018-09-15', '2022-06-30'),  -- Inactive customer

    -- Duplicate-like records (same customer, different extract)
    ('batch-002', 'C001', 'John', 'Smith', 'john.smith@newemail.com', '+1-555-0101', '1985-03-15', 'Male', '123 Main St', 'Apt 4B', 'New York', 'NY', '10001', 'USA', '2020-01-15 10:30:00', 'active', 'platinum', true, '2024-01-15 10:00:00', '2020-01-15', '2024-01-15'),  -- Email changed, tier upgraded

    -- More realistic data
    ('batch-001', 'C011', 'Hannah', 'Anderson', 'hannah.a@email.com', '+1-555-0111', '1993-04-22', 'Female', '852 Oak Park', NULL, 'Austin', 'TX', '78701', 'USA', '2021-02-14 09:30:00', 'active', 'gold', true, '2024-01-13 14:20:00', '2021-02-14', '2024-01-13'),
    ('batch-001', 'C012', 'Ivan', 'Thomas', 'ivan.thomas@email.com', '+1-555-0112', '1987-08-05', 'Male', '963 Pine Grove', 'Apt 12', 'Jacksonville', 'FL', '32201', 'USA', '2020-09-30 11:45:00', 'active', 'silver', false, '2024-01-09 16:15:00', '2020-09-30', '2024-01-09'),
    ('batch-001', 'C013', 'Julia', 'Jackson', 'julia.jackson@email.com', '+1-555-0113', '1991-12-18', 'Female', '159 Maple Heights', NULL, 'Fort Worth', 'TX', '76101', 'USA', '2022-04-10 14:00:00', 'active', 'gold', true, '2024-01-16 11:30:00', '2022-04-10', '2024-01-16'),
    ('batch-001', 'C014', 'Kevin', 'White', 'kevin.white@email.com', '+1-555-0114', '1983-06-30', 'Male', '267 Cedar Ridge', 'Suite 5A', 'Columbus', 'OH', '43201', 'USA', '2019-12-05 16:30:00', 'active', 'platinum', true, '2024-01-14 09:45:00', '2019-12-05', '2024-01-14'),
    ('batch-001', 'C015', 'Laura', 'Harris', 'laura.harris@email.com', '+1-555-0115', '1996-10-25', 'Female', '378 Birch Lane', NULL, 'Charlotte', 'NC', '28201', 'USA', '2021-08-20 10:15:00', 'active', 'silver', true, '2024-01-12 15:00:00', '2021-08-20', '2024-01-12');

-- Create index for performance
CREATE INDEX idx_raw_customers_customer_id ON raw.customers(customer_id);
CREATE INDEX idx_raw_customers_batch_id ON raw.customers(_batch_id);
