-- =============================================================================
-- MART LAYER: Customer Dimension (SCD Type 2)
-- =============================================================================
-- Slowly Changing Dimension Type 2 for customers
-- Tracks historical changes to customer attributes

SET search_path TO mart;

DROP TABLE IF EXISTS mart.dim_customer CASCADE;

-- Create customer dimension table with SCD Type 2 support
CREATE TABLE mart.dim_customer (
    -- Surrogate key
    customer_sk SERIAL PRIMARY KEY,

    -- Natural key
    customer_id VARCHAR(50) NOT NULL,

    -- Customer attributes
    first_name VARCHAR(100),
    last_name VARCHAR(100),
    full_name VARCHAR(201),
    email VARCHAR(255),
    has_valid_email BOOLEAN,
    phone VARCHAR(50),
    date_of_birth DATE,
    gender VARCHAR(20),

    -- Address (current)
    address_line1 VARCHAR(255),
    address_line2 VARCHAR(255),
    city VARCHAR(100),
    state_code VARCHAR(10),
    postal_code VARCHAR(20),
    country VARCHAR(100),

    -- Account attributes
    registration_date TIMESTAMP,
    account_status VARCHAR(50),
    is_active BOOLEAN,
    loyalty_tier VARCHAR(50),
    marketing_consent BOOLEAN,

    -- Derived attributes
    customer_segment VARCHAR(50),
    days_since_registration INTEGER,
    age_group VARCHAR(50),

    -- SCD Type 2 tracking
    effective_from TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    effective_to TIMESTAMP,
    is_current BOOLEAN NOT NULL DEFAULT true,
    version INTEGER NOT NULL DEFAULT 1,

    -- Audit
    source_system VARCHAR(50),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE mart.dim_customer IS 'Customer dimension with SCD Type 2 tracking for historical analysis';
COMMENT ON COLUMN mart.dim_customer.customer_sk IS 'Surrogate key for dimensional modeling';
COMMENT ON COLUMN mart.dim_customer.customer_id IS 'Natural key from source system';
COMMENT ON COLUMN mart.dim_customer.is_current IS 'Flag indicating the current active record';
COMMENT ON COLUMN mart.dim_customer.effective_from IS 'Start of validity period for this version';
COMMENT ON COLUMN mart.dim_customer.effective_to IS 'End of validity period (NULL for current)';

-- Create indexes for performance
CREATE INDEX idx_dim_customer_natural ON mart.dim_customer(customer_id);
CREATE INDEX idx_dim_customer_current ON mart.dim_customer(customer_id, is_current) WHERE is_current = true;
CREATE INDEX idx_dim_customer_effective ON mart.dim_customer(customer_id, effective_from, effective_to);
CREATE INDEX idx_dim_customer_segment ON mart.dim_customer(customer_segment);
CREATE INDEX idx_dim_customer_loyalty ON mart.dim_customer(loyalty_tier);

-- Load initial data from staging
INSERT INTO mart.dim_customer (
    customer_id, first_name, last_name, full_name, email, has_valid_email,
    phone, date_of_birth, gender, address_line1, address_line2, city,
    state_code, postal_code, country, registration_date, account_status,
    is_active, loyalty_tier, marketing_consent, customer_segment,
    days_since_registration, age_group, effective_from, is_current, source_system
)
SELECT
    customer_id,
    first_name,
    last_name,
    full_name,
    email,
    has_valid_email,
    phone,
    date_of_birth,
    gender,
    address_line1,
    address_line2,
    city,
    state_code,
    postal_code,
    country,
    registration_date,
    account_status,
    is_active,
    loyalty_tier,
    marketing_consent,

    -- Customer segment based on loyalty tier and activity
    CASE
        WHEN loyalty_tier = 'Platinum' THEN 'VIP'
        WHEN loyalty_tier = 'Gold' THEN 'High Value'
        WHEN loyalty_tier = 'Silver' THEN 'Regular'
        WHEN loyalty_tier = 'Bronze' THEN 'New'
        ELSE 'Standard'
    END as customer_segment,

    -- Days since registration
    EXTRACT(DAY FROM (CURRENT_TIMESTAMP - registration_date))::INTEGER as days_since_registration,

    -- Age group
    CASE
        WHEN date_of_birth IS NULL THEN 'Unknown'
        WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) < 25 THEN '18-24'
        WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) < 35 THEN '25-34'
        WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) < 45 THEN '35-44'
        WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) < 55 THEN '45-54'
        WHEN EXTRACT(YEAR FROM AGE(date_of_birth)) < 65 THEN '55-64'
        ELSE '65+'
    END as age_group,

    stg_loaded_at as effective_from,
    true as is_current,
    _source_system as source_system

FROM staging.stg_customers_mv;

-- Create view for current customers (commonly used)
DROP VIEW IF EXISTS mart.v_dim_customer_current CASCADE;

CREATE VIEW mart.v_dim_customer_current AS
SELECT
    customer_sk,
    customer_id,
    first_name,
    last_name,
    full_name,
    email,
    has_valid_email,
    phone,
    date_of_birth,
    gender,
    address_line1,
    address_line2,
    city,
    state_code,
    postal_code,
    country,
    registration_date,
    account_status,
    is_active,
    loyalty_tier,
    marketing_consent,
    customer_segment,
    days_since_registration,
    age_group
FROM mart.dim_customer
WHERE is_current = true;

COMMENT ON VIEW mart.v_dim_customer_current IS 'Current customer dimension records only';
