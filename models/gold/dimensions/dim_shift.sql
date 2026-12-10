with shifts as (
    select distinct
        shift_persistent_id,
        shift_category
    from {{ ref('slv_sevenrooms__reservations') }}
)

select
    {{ surrogate_key(['shift_persistent_id']) }} as shift_key,
    shift_persistent_id,
    shift_category,
    case shift_category
        when 'BRUNCH' then 'Brunch'
        when 'LUNCH' then 'Lunch'
        when 'DINNER' then 'Dinner'
        when 'LATE_NIGHT' then 'Late Night'
        else initcap(replace(shift_category, '_', ' '))
    end as shift_display_name,
    case shift_category
        when 'BRUNCH' then 1
        when 'LUNCH' then 2
        when 'DINNER' then 3
        when 'LATE_NIGHT' then 4
        else 99
    end as shift_sort_order
from shifts
