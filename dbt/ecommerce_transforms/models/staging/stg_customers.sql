-- =============================================================================
-- Staging Model: Customers
-- =============================================================================
-- Cleans and standardizes customer data from the raw layer.
-- This model creates column-level lineage that OpenMetadata can track.

{{ config(
    materialized='view',
    schema='staging',
    tags=['staging', 'customers']
) }}

with source_customers as (
    select * from {{ source('raw', 'customers') }}
),

cleaned as (
    select
        -- Primary key
        customer_id,

        -- Name standardization
        coalesce(nullif(trim(first_name), ''), 'Unknown') as first_name,
        coalesce(nullif(trim(last_name), ''), 'Unknown') as last_name,
        concat(
            coalesce(nullif(trim(first_name), ''), 'Unknown'),
            ' ',
            coalesce(nullif(trim(last_name), ''), 'Unknown')
        ) as full_name,

        -- Email validation
        case
            when email like '%@%.%' then lower(trim(email))
            else null
        end as email,

        -- Phone standardization
        case
            when trim(phone) = '' then null
            else regexp_replace(phone, '[^0-9+]', '', 'g')
        end as phone,

        -- Date parsing
        case
            when date_of_birth ~ '^\d{4}-\d{2}-\d{2}$' then date_of_birth::date
            else null
        end as date_of_birth,

        -- Gender standardization
        case upper(trim(gender))
            when 'M' then 'Male'
            when 'F' then 'Female'
            when 'MALE' then 'Male'
            when 'FEMALE' then 'Female'
            else 'Other'
        end as gender,

        -- Address
        trim(address_line1) as address_line1,
        nullif(trim(address_line2), '') as address_line2,
        trim(city) as city,
        upper(trim(state)) as state_code,
        trim(postal_code) as postal_code,
        case upper(trim(country))
            when 'USA' then 'United States'
            when 'US' then 'United States'
            else initcap(trim(country))
        end as country,

        -- Account info
        case
            when registration_date ~ '^\d{4}-\d{2}-\d{2}' then registration_date::timestamp
            else null
        end as registration_date,
        lower(trim(account_status)) as account_status,
        case lower(trim(coalesce(loyalty_tier, 'standard')))
            when 'platinum' then 'Platinum'
            when 'gold' then 'Gold'
            when 'silver' then 'Silver'
            when 'bronze' then 'Bronze'
            else 'Standard'
        end as loyalty_tier,
        coalesce(marketing_consent, false) as marketing_consent,

        -- Metadata
        _extract_timestamp,
        _source_system,
        current_timestamp as _dbt_loaded_at

    from source_customers
)

select * from cleaned
