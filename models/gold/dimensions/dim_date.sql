with date_bounds as (
    select
        least(
            min(reservation_date),
            min(cast(created_at as date))
        ) as min_date,
        greatest(
            max(reservation_date),
            max(cast(created_at as date))
        ) as max_date
    from {{ ref('slv_sevenrooms__reservations') }}
),

spine as (
    select
        dateadd(
            'day',
            row_number() over (order by seq4()) - 1,
            dateadd('day', -30, b.min_date)
        ) as date_day,
        dateadd('day', 30, b.max_date) as upper_bound
    from table(generator(rowcount => 365)),
        date_bounds as b
)

select
    cast(to_varchar(date_day, 'yyyymmdd') as integer) as date_key,
    date_day,
    dayofweekiso(date_day) as day_of_week_num,
    dayname(date_day) as day_name,
    day(date_day) as day_of_month,
    cast(date_trunc('week', date_day) as date) as week_start_date,
    month(date_day) as month_num,
    monthname(date_day) as month_name,
    quarter(date_day) as quarter_num,
    year(date_day) as year_num,
    dayofweekiso(date_day) in (6, 7) as is_weekend
from spine
where date_day <= upper_bound
