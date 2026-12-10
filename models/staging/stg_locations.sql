with source as (
    select * from {{ source('pos', 'locations') }}
),

renamed as (
    select
        cast(location_id as varchar) as location_id,
        trim(location_name) as location_name,
        cast(opened_at as date) as opened_at
    from source
)

select * from renamed
