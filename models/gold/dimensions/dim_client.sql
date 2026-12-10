with reservations as (
    select *
    from {{ ref('slv_sevenrooms__reservations') }}
),

latest_profile as (
    select
        client_id,
        first_name,
        last_name,
        full_name,
        email,
        phone_number,
        is_vip
    from reservations
    qualify row_number() over (
        partition by client_id
        order by updated_at desc nulls last, reservation_date desc
    ) = 1
),

lifetime_stats as (
    select
        client_id,
        min(reservation_date) as first_reservation_date,
        max(reservation_date) as last_reservation_date,
        count(*) as lifetime_reservation_count,
        sum(case when is_completed then 1 else 0 end) as lifetime_completed_visits,
        sum(case when is_canceled then 1 else 0 end) as lifetime_cancellations,
        sum(case when is_no_show then 1 else 0 end) as lifetime_no_shows,
        round(coalesce(sum(total_net_payment), 0), 2) as lifetime_net_spend,
        round(coalesce(sum(total_payment), 0), 2) as lifetime_gross_spend,
        round(avg(rating), 2) as avg_rating
    from reservations
    group by client_id
)

select
    {{ surrogate_key(['p.client_id']) }} as client_key,
    p.client_id,
    p.first_name,
    p.last_name,
    p.full_name,
    p.email,
    p.phone_number,
    p.email is not null as has_email,
    p.phone_number is not null as has_phone,
    p.is_vip,
    s.first_reservation_date,
    s.last_reservation_date,
    s.lifetime_reservation_count,
    s.lifetime_completed_visits,
    s.lifetime_cancellations,
    s.lifetime_no_shows,
    s.lifetime_net_spend,
    s.lifetime_gross_spend,
    s.avg_rating,
    case
        when p.is_vip then 'VIP'
        when s.lifetime_completed_visits >= 2 then 'Repeat'
        when s.lifetime_completed_visits = 1 then 'One-Time'
        else 'No Completed Visits'
    end as guest_segment
from latest_profile as p
inner join lifetime_stats as s
    on p.client_id = s.client_id
