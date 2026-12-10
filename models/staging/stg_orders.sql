with source as (
    select * from {{ source('pos', 'orders') }}
),

renamed as (
    select
        cast(order_id as varchar) as order_id,
        cast(location_id as varchar) as location_id,
        cast(ordered_at as timestamp_ntz) as ordered_at,
        cast(subtotal_cents as number(18, 2)) / 100 as subtotal_amount,
        cast(tax_cents as number(18, 2)) / 100 as tax_amount,
        cast(total_cents as number(18, 2)) / 100 as total_amount
    from source
)

select * from renamed
