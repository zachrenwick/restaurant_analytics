with reservations as (
    select
        venue_id,
        venue_name,
        venue_group_id,
        seating_area_id
    from {{ ref('slv_sevenrooms__reservations') }}
),

tables_per_venue as (
    select
        venue_id,
        count(distinct table_number) as distinct_table_count
    from {{ ref('slv_sevenrooms__reservation_tables') }}
    group by venue_id
),

venues as (
    select
        venue_id,
        max(venue_name) as venue_name,
        max(venue_group_id) as venue_group_id,
        count(distinct seating_area_id) as seating_area_count
    from reservations
    group by venue_id
)

select
    {{ surrogate_key(['v.venue_id']) }} as venue_key,
    v.venue_id,
    v.venue_name,
    trim(split_part(v.venue_name, ' - ', 1)) as brand_name,
    trim(split_part(v.venue_name, ' - ', 2)) as location_name,
    v.venue_group_id,
    v.seating_area_count,
    coalesce(t.distinct_table_count, 0) as distinct_table_count
from venues as v
left join tables_per_venue as t
    on v.venue_id = t.venue_id
