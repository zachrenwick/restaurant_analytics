with orders as (
    select * from {{ ref('stg_orders') }}
),

locations as (
    select * from {{ ref('stg_locations') }}
),

final as (
    select
        orders.order_id,
        orders.location_id,
        locations.location_name,
        orders.ordered_at,
        cast(orders.ordered_at as date) as order_date,
        orders.subtotal_amount,
        orders.tax_amount,
        orders.total_amount
    from orders
    left join locations
        on orders.location_id = locations.location_id
)

select * from final
