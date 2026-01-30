-- =============================================================================
-- Mart Model: Daily Sales Fact
-- =============================================================================
-- Aggregated daily sales metrics combining orders and customer data.
-- Demonstrates complex lineage from staging -> mart.

{{ config(
    materialized='table',
    schema='mart',
    tags=['mart', 'sales', 'daily']
) }}

with orders as (
    select * from {{ ref('stg_orders') }}
),

customers as (
    select * from {{ ref('stg_customers') }}
),

daily_metrics as (
    select
        o.order_date,
        extract(year from o.order_date) as order_year,
        extract(month from o.order_date) as order_month,
        extract(quarter from o.order_date) as order_quarter,

        -- Order metrics
        count(distinct o.order_id) as order_count,
        count(distinct o.customer_id) as customer_count,

        -- Revenue metrics
        sum(o.subtotal) as gross_revenue,
        sum(o.discount_amount) as total_discounts,
        sum(o.subtotal - o.discount_amount) as net_revenue,
        sum(o.tax_amount) as tax_collected,
        sum(o.shipping_cost) as shipping_revenue,
        sum(o.total_amount) as total_revenue,

        -- Averages
        avg(o.total_amount) as avg_order_value,

        -- Fulfillment
        count(distinct case when o.order_status = 'delivered' then o.order_id end) as delivered_orders,
        count(distinct case when o.order_status = 'cancelled' then o.order_id end) as cancelled_orders,

        -- Customer segments
        count(distinct case when c.loyalty_tier = 'Platinum' then c.customer_id end) as platinum_customers,
        count(distinct case when c.loyalty_tier = 'Gold' then c.customer_id end) as gold_customers

    from orders o
    left join customers c on o.customer_id = c.customer_id
    where o.order_date is not null
    group by 1, 2, 3, 4
)

select
    order_date,
    order_year,
    order_month,
    order_quarter,
    order_count,
    customer_count,
    gross_revenue,
    total_discounts,
    net_revenue,
    tax_collected,
    shipping_revenue,
    total_revenue,
    avg_order_value,
    delivered_orders,
    cancelled_orders,
    platinum_customers,
    gold_customers,
    -- Derived metrics
    case when order_count > 0 then round(net_revenue / order_count, 2) else 0 end as revenue_per_order,
    case when customer_count > 0 then round(net_revenue / customer_count, 2) else 0 end as revenue_per_customer,
    current_timestamp as _dbt_loaded_at
from daily_metrics
order by order_date desc
