{{ config(materialized='semantic_view') }}

TABLES (
  daily_performance AS {{ ref('fct_daily_venue_performance') }}
    PRIMARY KEY (daily_venue_shift_key)
    COMMENT = 'Pre-aggregated daily performance mart at date x venue x shift grain',
  calendar_dates AS {{ ref('dim_date') }}
    PRIMARY KEY (date_key)
    COMMENT = 'Calendar date dimension',
  venues AS {{ ref('dim_venue') }}
    PRIMARY KEY (venue_key)
    COMMENT = 'Conformed restaurant venue dimension',
  service_shifts AS {{ ref('dim_shift') }}
    PRIMARY KEY (shift_key)
    COMMENT = 'Conformed service shift dimension'
)

RELATIONSHIPS (
  daily_performance_to_calendar_dates AS daily_performance (date_key) REFERENCES calendar_dates,
  daily_performance_to_venues AS daily_performance (venue_key) REFERENCES venues,
  daily_performance_to_service_shifts AS daily_performance (shift_key) REFERENCES service_shifts
)

FACTS (
  daily_performance.walk_in_count AS daily_performance.walk_in_count COMMENT = 'Daily shift walk-in count',
  daily_performance.vip_reservations AS daily_performance.vip_reservations COMMENT = 'Daily shift VIP reservation count',
  daily_performance.total_estimated_tax AS daily_performance.total_estimated_tax COMMENT = 'Daily shift estimated tax',
  daily_performance.avg_check_size AS daily_performance.avg_check_size COMMENT = 'Average check size for the venue shift',
  daily_performance.avg_spend_per_cover AS daily_performance.avg_spend_per_cover COMMENT = 'Average spend per seated cover for the venue shift',
  daily_performance.avg_tip_pct AS daily_performance.avg_tip_pct COMMENT = 'Average tip percentage for the venue shift',
  daily_performance.avg_wait_minutes AS daily_performance.avg_wait_minutes COMMENT = 'Average seating wait time in minutes',
  daily_performance.avg_turn_time_minutes AS daily_performance.avg_turn_time_minutes COMMENT = 'Average table turn time in minutes',
  daily_performance.avg_rating AS daily_performance.avg_rating COMMENT = 'Average guest rating for the venue shift',
  daily_performance.rated_count AS daily_performance.rated_count COMMENT = 'Number of rated reservations for the venue shift'
)

DIMENSIONS (
  daily_performance.reservation_date AS daily_performance.reservation_date WITH SYNONYMS = ('service date', 'business date') COMMENT = 'Calendar date of service',
  calendar_dates.date_day AS calendar_dates.date_day COMMENT = 'Calendar date',
  calendar_dates.day_name AS calendar_dates.day_name COMMENT = 'Day of week abbreviation',
  calendar_dates.month_num AS calendar_dates.month_num COMMENT = 'Calendar month number (1-12)',
  calendar_dates.month_name AS calendar_dates.month_name COMMENT = 'Calendar month abbreviation',
  calendar_dates.quarter_num AS calendar_dates.quarter_num COMMENT = 'Calendar quarter number (1-4)',
  calendar_dates.year_num AS calendar_dates.year_num COMMENT = 'Calendar year',
  calendar_dates.is_weekend AS calendar_dates.is_weekend COMMENT = 'Whether the date falls on a weekend',
  venues.venue_name AS venues.venue_name WITH SYNONYMS = ('restaurant', 'location') COMMENT = 'Full display name of the restaurant venue',
  venues.brand_name AS venues.brand_name COMMENT = 'Restaurant brand name',
  venues.location_name AS venues.location_name COMMENT = 'Neighborhood or location name of the venue',
  service_shifts.shift_category AS service_shifts.shift_category WITH SYNONYMS = ('meal period', 'service period') COMMENT = 'Standardized service period (BRUNCH, LUNCH, DINNER, LATE_NIGHT)',
  service_shifts.shift_display_name AS service_shifts.shift_display_name COMMENT = 'Display name of the service shift'
)

METRICS (
  daily_performance.total_reservations AS SUM(daily_performance.total_reservations) WITH SYNONYMS = ('reservation count', 'bookings') COMMENT = 'Total reservations across venue shifts',
  daily_performance.completed_reservations AS SUM(daily_performance.completed_reservations) COMMENT = 'Total completed reservations',
  daily_performance.canceled_reservations AS SUM(daily_performance.canceled_reservations) COMMENT = 'Total canceled reservations',
  daily_performance.no_show_reservations AS SUM(daily_performance.no_show_reservations) COMMENT = 'Total no-show reservations',
  daily_performance.total_covers_booked AS SUM(daily_performance.total_covers_booked) COMMENT = 'Total covers booked',
  daily_performance.total_covers_seated AS SUM(daily_performance.total_covers_seated) WITH SYNONYMS = ('covers', 'seated guests') COMMENT = 'Total covers seated',
  daily_performance.total_net_revenue AS SUM(daily_performance.total_net_revenue) WITH SYNONYMS = ('net sales', 'net revenue') COMMENT = 'Total net revenue',
  daily_performance.total_gross_revenue AS SUM(daily_performance.total_gross_revenue) WITH SYNONYMS = ('gross sales', 'total revenue') COMMENT = 'Total gross revenue including tax and tip',
  daily_performance.total_tips AS SUM(daily_performance.total_tips) COMMENT = 'Total tips collected',
  daily_performance.completion_rate AS daily_performance.completed_reservations / NULLIF(daily_performance.total_reservations, 0) COMMENT = 'Overall reservation completion rate',
  daily_performance.cancellation_rate AS daily_performance.canceled_reservations / NULLIF(daily_performance.total_reservations, 0) COMMENT = 'Overall reservation cancellation rate',
  daily_performance.no_show_rate AS daily_performance.no_show_reservations / NULLIF(daily_performance.total_reservations, 0) COMMENT = 'Overall reservation no-show rate'
)

COMMENT = 'Daily venue and service shift performance semantic view covering reservations, covers, completion and cancellation rates, revenue, tips, wait times, turn times, and guest ratings.'

AI_VERIFIED_QUERIES (
  daily_revenue_by_venue_and_shift AS (
    QUESTION 'What is total net revenue by venue and shift?'
    ONBOARDING_QUESTION TRUE
    SQL 'SELECT venues.venue_name, service_shifts.shift_category, SUM(daily_performance.total_net_revenue) AS total_net_revenue FROM daily_performance JOIN venues ON daily_performance.venue_key = venues.venue_key JOIN service_shifts ON daily_performance.shift_key = service_shifts.shift_key GROUP BY 1, 2 ORDER BY 3 DESC'
  )
)
