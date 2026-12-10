with bronze as (
    select *
    from {{ ref('brz_sevenrooms__reservations') }}
    qualify row_number() over (
        partition by id
        order by updated desc nulls last
    ) = 1
),

cleaned as (
    select
        trim(id) as reservation_id,
        nullif(trim(reference_code), '') as reference_code,
        trim(venue_id) as venue_id,
        trim(venue_name) as venue_name,
        trim(venue_group_id) as venue_group_id,
        trim(venue_seating_area_id) as seating_area_id,
        trim(venue_seating_area_name) as seating_area_name,
        trim(client_id) as client_id,
        nullif(trim(first_name), '') as first_name,  -- noqa: RF04
        nullif(trim(last_name), '') as last_name,  -- noqa: RF04
        lower(nullif(trim(email), '')) as email,  -- noqa: RF04
        nullif(trim(phone_number), '') as phone_number,
        cast(date as date) as reservation_date,
        trim(arrival_time) as arrival_time,
        to_timestamp_tz(
            to_varchar(date, 'yyyy-mm-dd') || ' ' || trim(arrival_time) || ' +00:00',
            'yyyy-mm-dd hh24:mi:ss tzh:tzm'
        ) as scheduled_arrival_at,
        cast(duration as integer) as planned_duration_minutes,
        cast(max_guests as integer) as party_size,
        cast(seated_time as timestamp_tz) as seated_at,
        cast(left_time as timestamp_tz) as departed_at,
        upper(trim(status)) as status,
        trim(status_simple) as status_simple,
        upper(trim(shift_category)) as shift_category,
        trim(shift_persistent_id) as shift_persistent_id,
        cast(try_parse_json(table_numbers) as array) as table_numbers_array,
        trim(booked_by) as booked_by,
        upper(trim(reservation_type)) as reservation_type,
        coalesce(cast(is_vip as boolean), false) as is_vip,
        cast(try_parse_json(tags) as array) as tags_array,
        nullif(trim(notes), '') as notes,
        cast(min_price as number(10, 2)) as min_price,
        cast(total_net_payment as number(10, 2)) as total_net_payment,
        cast(total_tip as number(10, 2)) as total_tip,
        cast(total_payment as number(10, 2)) as total_payment,
        nullif(trim(pos_ticket_id), '') as pos_ticket_id,
        cast(rating as integer) as rating,
        cast(created as timestamp_tz) as created_at,
        cast(updated as timestamp_tz) as updated_at,
        cast(deleted as timestamp_tz) as canceled_at,
        _loaded_at
    from bronze
),

enriched as (
    select
        reservation_id,
        reference_code,
        venue_id,
        venue_name,
        venue_group_id,
        seating_area_id,
        seating_area_name,
        client_id,
        first_name,
        last_name,
        trim(coalesce(first_name, '') || ' ' || coalesce(last_name, '')) as full_name,
        email,
        phone_number,
        reservation_date,
        arrival_time,
        scheduled_arrival_at,
        planned_duration_minutes,
        party_size,
        seated_at,
        departed_at,
        status,
        status_simple,
        shift_category,
        shift_persistent_id,
        table_numbers_array,
        coalesce(array_size(table_numbers_array), 0) as table_count,
        booked_by,
        reservation_type,
        is_vip,
        tags_array,
        coalesce(array_size(tags_array), 0) as tag_count,
        notes,
        notes is not null as has_notes,
        min_price,
        total_net_payment,
        total_tip,
        total_payment,
        case
            when
                total_payment is not null
                and total_net_payment is not null
                and total_tip is not null
                then round(total_payment - total_net_payment - total_tip, 2)
        end as estimated_tax_amount,
        case
            when total_tip is not null and total_net_payment > 0
                then round(total_tip / total_net_payment, 4)
        end as tip_pct,
        case
            when total_net_payment is not null and party_size > 0
                then round(total_net_payment / party_size, 2)
        end as net_revenue_per_guest,
        pos_ticket_id,
        rating,
        created_at,
        updated_at,
        canceled_at,
        round(
            datediff('minute', created_at, scheduled_arrival_at) / 60.0,
            2
        ) as lead_time_hours,
        case
            when seated_at is not null
                then datediff('minute', scheduled_arrival_at, seated_at)
        end as seating_wait_minutes,
        case
            when seated_at is not null and departed_at is not null
                then datediff('minute', seated_at, departed_at)
        end as actual_duration_minutes,
        case
            when seated_at is not null and departed_at is not null
                then
                    datediff('minute', seated_at, departed_at)
                    - planned_duration_minutes
        end as duration_variance_minutes,
        status = 'COMPLETE' as is_completed,
        status = 'CANCELED' as is_canceled,
        status = 'NO_SHOW' as is_no_show,
        reservation_type = 'WALK_IN' as is_walk_in,
        min_price is not null as has_min_spend,
        case
            when min_price is not null and total_net_payment is not null
                then total_net_payment >= min_price
        end as met_min_spend,
        _loaded_at
    from cleaned
)

select *
from enriched
