with locations as (
    select * from {{ ref('stg_locations') }}
),

order_summary as (
    select
        location_id,
        count(*) as lifetime_order_count,
        sum(total_amount) as lifetime_revenue,
        min(ordered_at) as first_order_at,
        max(ordered_at) as last_order_at
    from {{ ref('stg_orders') }}
    group by 1
),

final as (
    select
        locations.location_id,
        locations.location_name,
        locations.opened_at,
        coalesce(order_summary.lifetime_order_count, 0) as lifetime_order_count,
        coalesce(order_summary.lifetime_revenue, 0) as lifetime_revenue,
        order_summary.first_order_at,
        order_summary.last_order_at
    from locations
    left join order_summary
        on locations.location_id = order_summary.location_id
)

select * from final
