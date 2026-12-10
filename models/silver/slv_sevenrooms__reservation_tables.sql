with reservations as (
    select
        reservation_id,
        venue_id,
        seating_area_id,
        reservation_date,
        table_numbers_array
    from {{ ref('slv_sevenrooms__reservations') }}
    where table_count > 0
),

flattened as (
    select
        r.reservation_id,
        r.venue_id,
        r.seating_area_id,
        r.reservation_date,
        trim(cast(t.value as varchar)) as table_number,
        cast(t.index + 1 as integer) as table_position
    from reservations as r,
        lateral flatten(input => r.table_numbers_array) as t
    where nullif(trim(cast(t.value as varchar)), '') is not null
)

select
    {{ surrogate_key(['reservation_id', 'table_number']) }} as reservation_table_id,
    reservation_id,
    venue_id,
    seating_area_id,
    reservation_date,
    table_number,
    table_position
from flattened
