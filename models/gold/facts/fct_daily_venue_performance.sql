with facts as (
    select *
    from {{ ref('fct_reservations') }}
),

aggregated as (
    select
        date_key,
        reservation_date,
        venue_key,
        shift_key,
        count(*) as total_reservations,
        sum(case when is_completed then 1 else 0 end) as completed_reservations,
        sum(case when is_canceled then 1 else 0 end) as canceled_reservations,
        sum(case when is_no_show then 1 else 0 end) as no_show_reservations,
        sum(case when is_walk_in then 1 else 0 end) as walk_in_count,
        sum(case when is_vip then 1 else 0 end) as vip_reservations,
        sum(party_size) as total_covers_booked,
        sum(case when seated_at is not null then party_size else 0 end) as total_covers_seated,
        round(coalesce(sum(total_net_payment), 0), 2) as total_net_revenue,
        round(coalesce(sum(estimated_tax_amount), 0), 2) as total_estimated_tax,
        round(coalesce(sum(total_tip), 0), 2) as total_tips,
        round(coalesce(sum(total_payment), 0), 2) as total_gross_revenue,
        round(avg(total_net_payment), 2) as avg_check_size,
        round(avg(tip_pct), 4) as avg_tip_pct,
        round(avg(seating_wait_minutes), 2) as avg_wait_minutes,
        round(avg(actual_duration_minutes), 2) as avg_turn_time_minutes,
        round(avg(rating), 2) as avg_rating,
        count(rating) as rated_count
    from facts
    group by
        date_key,
        reservation_date,
        venue_key,
        shift_key
)

select
    {{ surrogate_key(['date_key', 'venue_key', 'shift_key']) }} as daily_venue_shift_key,
    date_key,
    reservation_date,
    venue_key,
    shift_key,
    total_reservations,
    completed_reservations,
    canceled_reservations,
    no_show_reservations,
    walk_in_count,
    vip_reservations,
    total_covers_booked,
    total_covers_seated,
    round(
        completed_reservations / nullif(total_reservations, 0),
        4
    ) as completion_rate,
    round(
        canceled_reservations / nullif(total_reservations, 0),
        4
    ) as cancellation_rate,
    round(
        no_show_reservations / nullif(total_reservations, 0),
        4
    ) as no_show_rate,
    total_net_revenue,
    total_estimated_tax,
    total_tips,
    total_gross_revenue,
    avg_check_size,
    round(
        total_net_revenue / nullif(total_covers_seated, 0),
        2
    ) as avg_spend_per_cover,
    avg_tip_pct,
    avg_wait_minutes,
    avg_turn_time_minutes,
    avg_rating,
    rated_count
from aggregated
