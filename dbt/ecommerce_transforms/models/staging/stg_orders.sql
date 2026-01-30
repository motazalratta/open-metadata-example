-- =============================================================================
-- Staging Model: Orders
-- =============================================================================
-- Cleans and standardizes order data from the raw layer.

{{ config(
    materialized='view',
    schema='staging',
    tags=['staging', 'orders']
) }}

with source_orders as (
    select * from {{ source('raw', 'orders') }}
),

cleaned as (
    select
        -- Primary key
        order_id,

        -- Foreign key
        customer_id,

        -- Order timing
        case
            when order_date ~ '^\d{4}-\d{2}-\d{2}' then order_date::timestamp
            else null
        end as order_timestamp,
        case
            when order_date ~ '^\d{4}-\d{2}-\d{2}' then order_date::date
            else null
        end as order_date,

        -- Status
        lower(trim(order_status)) as order_status,

        -- Shipping
        trim(shipping_city) as shipping_city,
        upper(trim(shipping_state)) as shipping_state,
        trim(shipping_postal_code) as shipping_postal_code,
        lower(trim(shipping_method)) as shipping_method,
        case
            when shipping_cost ~ '^[0-9]+\.?[0-9]*$' then shipping_cost::decimal(10,2)
            else 0.00
        end as shipping_cost,

        -- Amounts
        case
            when subtotal ~ '^[0-9]+\.?[0-9]*$' then subtotal::decimal(12,2)
            else 0.00
        end as subtotal,
        case
            when tax_amount ~ '^[0-9]+\.?[0-9]*$' then tax_amount::decimal(10,2)
            else 0.00
        end as tax_amount,
        case
            when discount_amount ~ '^[0-9]+\.?[0-9]*$' then discount_amount::decimal(10,2)
            else 0.00
        end as discount_amount,
        case
            when total_amount ~ '^[0-9]+\.?[0-9]*$' then total_amount::decimal(12,2)
            else 0.00
        end as total_amount,

        -- Payment
        lower(trim(payment_method)) as payment_method,
        lower(trim(payment_status)) as payment_status,

        -- Dates
        case
            when shipped_date ~ '^\d{4}-\d{2}-\d{2}' then shipped_date::timestamp
            else null
        end as shipped_timestamp,
        case
            when delivered_date ~ '^\d{4}-\d{2}-\d{2}' then delivered_date::timestamp
            else null
        end as delivered_timestamp,

        -- Metadata
        _extract_timestamp,
        _source_system,
        current_timestamp as _dbt_loaded_at

    from source_orders
)

select * from cleaned
