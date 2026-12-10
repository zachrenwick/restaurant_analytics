with tags as (
    select distinct
        tag_name,
        tag_category
    from {{ ref('slv_sevenrooms__reservation_tags') }}
)

select
    {{ surrogate_key(['tag_name']) }} as tag_key,
    tag_name,
    tag_category
from tags
