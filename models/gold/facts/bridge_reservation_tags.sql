with reservation_tags as (
    select
        reservation_id,
        tag_name
    from {{ ref('slv_sevenrooms__reservation_tags') }}
)

select
    {{ surrogate_key(['reservation_id', 'tag_name']) }} as reservation_tag_key,
    {{ surrogate_key(['reservation_id']) }} as reservation_key,
    {{ surrogate_key(['tag_name']) }} as tag_key,
    reservation_id,
    tag_name
from reservation_tags
