-- =============================================================================
-- Mart Model: Current Customer Dimension
-- =============================================================================
-- Customer dimension with derived attributes for analysis.

{{ config(
    materialized='table',
    schema='mart',
    tags=['mart', 'dimension', 'customers']
) }}

with customers as (
    select * from {{ ref('stg_customers') }}
),

orders as (
    select * from {{ ref('stg_orders') }}
),

customer_orders as (
    select
        customer_id,
        count(distinct order_id) as total_orders,
        sum(total_amount) as lifetime_value,
        min(order_date) as first_order_date,
        max(order_date) as last_order_date,
        avg(total_amount) as avg_order_value
    from orders
    group by 1
),

final as (
    select
        c.customer_id,
        c.first_name,
        c.last_name,
        c.full_name,
        c.email,
        c.phone,
        c.date_of_birth,
        c.gender,
        c.city,
        c.state_code,
        c.country,
        c.registration_date,
        c.account_status,
        c.loyalty_tier,
        c.marketing_consent,

        -- Order metrics
        coalesce(co.total_orders, 0) as total_orders,
        coalesce(co.lifetime_value, 0) as lifetime_value,
        co.first_order_date,
        co.last_order_date,
        coalesce(co.avg_order_value, 0) as avg_order_value,

        -- Derived: Customer segment
        case
            when coalesce(co.lifetime_value, 0) >= 5000 then 'VIP'
            when coalesce(co.lifetime_value, 0) >= 1000 then 'High Value'
            when coalesce(co.lifetime_value, 0) > 0 then 'Regular'
            else 'Prospect'
        end as value_segment,

        -- Derived: Activity status
        case
            when co.last_order_date >= current_date - interval '30 days' then 'Active'
            when co.last_order_date >= current_date - interval '90 days' then 'At Risk'
            when co.last_order_date is not null then 'Dormant'
            else 'Never Purchased'
        end as activity_status,

        -- Derived: Age group
        case
            when c.date_of_birth is null then 'Unknown'
            when extract(year from age(c.date_of_birth)) < 25 then '18-24'
            when extract(year from age(c.date_of_birth)) < 35 then '25-34'
            when extract(year from age(c.date_of_birth)) < 45 then '35-44'
            when extract(year from age(c.date_of_birth)) < 55 then '45-54'
            else '55+'
        end as age_group,

        current_timestamp as _dbt_loaded_at

    from customers c
    left join customer_orders co on c.customer_id = co.customer_id
)

select * from final
