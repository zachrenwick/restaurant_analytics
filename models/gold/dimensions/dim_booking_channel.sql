with channels as (
    select distinct
        booked_by,
        reservation_type
    from {{ ref('slv_sevenrooms__reservations') }}
)

select
    {{ surrogate_key(['booked_by', 'reservation_type']) }} as booking_channel_key,
    booked_by,
    reservation_type,
    case
        when reservation_type = 'WALK_IN' then 'Walk-In'
        when booked_by in ('SevenRooms Widget', 'Google Reserve', 'Instagram')
            then 'Digital Self-Service'
        else 'Direct Staff'
    end as channel_group
from channels
