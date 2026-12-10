with reservations as (
    select
        seating_area_id,
        venue_id,
        venue_name,
        seating_area_name,
        min_price
    from {{ ref('slv_sevenrooms__reservations') }}
),

seating_areas as (
    select
        seating_area_id,
        max(venue_id) as venue_id,
        max(venue_name) as venue_name,
        max(seating_area_name) as seating_area_name,
        max(min_price is not null) as has_minimum_spend_policy,
        round(avg(min_price), 2) as typical_min_price
    from reservations
    group by seating_area_id
)

select
    {{ surrogate_key(['seating_area_id']) }} as seating_area_key,
    seating_area_id,
    {{ surrogate_key(['venue_id']) }} as venue_key,
    venue_id,
    venue_name,
    seating_area_name,
    has_minimum_spend_policy,
    typical_min_price
from seating_areas
