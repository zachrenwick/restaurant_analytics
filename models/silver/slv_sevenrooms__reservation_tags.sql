with reservations as (
    select
        reservation_id,
        tags_array
    from {{ ref('slv_sevenrooms__reservations') }}
    where tag_count > 0
),

flattened as (
    select distinct
        r.reservation_id,
        trim(t.value::varchar) as tag_name
    from reservations as r,
        lateral flatten(input => r.tags_array) as t
    where nullif(trim(t.value::varchar), '') is not null
)

select
    {{ surrogate_key(['reservation_id', 'tag_name']) }} as reservation_tag_id,
    reservation_id,
    tag_name,
    case
        when tag_name in ('Vegetarian', 'Gluten-Free', 'Nut Allergy')
            then 'Dietary'
        when tag_name in ('Birthday', 'Anniversary', 'Business Dinner')
            then 'Occasion'
        when tag_name in ('Window Seat', 'High Chair')
            then 'Seating Preference'
        when tag_name in ('VIP', 'First Time')
            then 'Guest Profile'
        else 'Other'
    end as tag_category
from flattened
