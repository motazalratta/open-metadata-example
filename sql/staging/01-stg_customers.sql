-- =============================================================================
-- STAGING LAYER: Cleaned and Standardized Customer Data
-- =============================================================================
-- Transforms raw customer data by:
-- - Standardizing formats
-- - Handling data quality issues
-- - Deduplicating records
-- - Type casting

SET search_path TO staging;

DROP VIEW IF EXISTS staging.stg_customers CASCADE;

-- Create staging view with cleaned data
CREATE VIEW staging.stg_customers AS
WITH ranked_customers AS (
    -- Deduplicate by taking the most recent record per customer
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY customer_id
            ORDER BY _extract_timestamp DESC, updated_at DESC
        ) as row_num
    FROM raw.customers
),
cleaned_customers AS (
    SELECT
        -- Source metadata
        _extract_timestamp,
        _source_system,
        _batch_id,

        -- Primary key
        customer_id,

        -- Cleaned name fields
        COALESCE(NULLIF(TRIM(first_name), ''), 'Unknown') as first_name,
        COALESCE(NULLIF(TRIM(last_name), ''), 'Unknown') as last_name,
        CONCAT(
            COALESCE(NULLIF(TRIM(first_name), ''), 'Unknown'),
            ' ',
            COALESCE(NULLIF(TRIM(last_name), ''), 'Unknown')
        ) as full_name,

        -- Cleaned email (basic validation)
        CASE
            WHEN email LIKE '%@%.%' THEN LOWER(TRIM(email))
            ELSE NULL
        END as email,
        CASE
            WHEN email LIKE '%@%.%' THEN true
            ELSE false
        END as has_valid_email,

        -- Standardized phone
        CASE
            WHEN TRIM(phone) = '' THEN NULL
            ELSE REGEXP_REPLACE(phone, '[^0-9+]', '', 'g')
        END as phone,

        -- Parse and standardize date of birth
        CASE
            WHEN date_of_birth ~ '^\d{4}-\d{2}-\d{2}$' THEN date_of_birth::DATE
            WHEN date_of_birth ~ '^\d{2}/\d{2}/\d{4}$' THEN TO_DATE(date_of_birth, 'MM/DD/YYYY')
            ELSE NULL
        END as date_of_birth,

        -- Standardized gender
        CASE UPPER(TRIM(gender))
            WHEN 'M' THEN 'Male'
            WHEN 'F' THEN 'Female'
            WHEN 'MALE' THEN 'Male'
            WHEN 'FEMALE' THEN 'Female'
            ELSE 'Other'
        END as gender,

        -- Address fields (trimmed)
        TRIM(address_line1) as address_line1,
        NULLIF(TRIM(address_line2), '') as address_line2,
        TRIM(city) as city,
        UPPER(TRIM(state)) as state_code,
        TRIM(postal_code) as postal_code,
        CASE UPPER(TRIM(country))
            WHEN 'USA' THEN 'United States'
            WHEN 'UNITED STATES' THEN 'United States'
            WHEN 'US' THEN 'United States'
            ELSE INITCAP(TRIM(country))
        END as country,

        -- Standardized dates
        CASE
            WHEN registration_date ~ '^\d{4}-\d{2}-\d{2}' THEN registration_date::TIMESTAMP
            ELSE NULL
        END as registration_date,

        -- Standardized status
        LOWER(TRIM(account_status)) as account_status,
        CASE LOWER(TRIM(account_status))
            WHEN 'active' THEN true
            ELSE false
        END as is_active,

        -- Standardized loyalty tier
        CASE LOWER(TRIM(COALESCE(loyalty_tier, 'standard')))
            WHEN 'platinum' THEN 'Platinum'
            WHEN 'gold' THEN 'Gold'
            WHEN 'silver' THEN 'Silver'
            WHEN 'bronze' THEN 'Bronze'
            ELSE 'Standard'
        END as loyalty_tier,

        -- Boolean standardization
        COALESCE(marketing_consent, false) as marketing_consent,

        -- Activity tracking
        CASE
            WHEN last_activity_date ~ '^\d{4}-\d{2}-\d{2}' THEN last_activity_date::TIMESTAMP
            ELSE NULL
        END as last_activity_date,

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

    FROM ranked_customers
    WHERE row_num = 1
)
SELECT * FROM cleaned_customers;

COMMENT ON VIEW staging.stg_customers IS 'Cleaned and standardized customer data. Deduplicates source records and standardizes formats.';

-- Create a materialized version for performance (can be refreshed)
DROP MATERIALIZED VIEW IF EXISTS staging.stg_customers_mv CASCADE;

CREATE MATERIALIZED VIEW staging.stg_customers_mv AS
SELECT * FROM staging.stg_customers;

CREATE UNIQUE INDEX idx_stg_customers_mv_id ON staging.stg_customers_mv(customer_id);
CREATE INDEX idx_stg_customers_mv_email ON staging.stg_customers_mv(email);
CREATE INDEX idx_stg_customers_mv_loyalty ON staging.stg_customers_mv(loyalty_tier);

COMMENT ON MATERIALIZED VIEW staging.stg_customers_mv IS 'Materialized staging customers for improved query performance';
