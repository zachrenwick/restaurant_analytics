{{ config(materialized='semantic_view') }}

TABLES (
  p AS {{ ref('fct_daily_venue_performance') }}
    PRIMARY KEY (daily_venue_shift_key)
    COMMENT = 'Pre-aggregated daily performance mart at date x venue x shift grain',
  d AS {{ ref('dim_date') }}
    PRIMARY KEY (date_key)
    COMMENT = 'Calendar date dimension',
  v AS {{ ref('dim_venue') }}
    PRIMARY KEY (venue_key)
    COMMENT = 'Conformed restaurant venue dimension',
  s AS {{ ref('dim_shift') }}
    PRIMARY KEY (shift_key)
    COMMENT = 'Conformed service shift dimension'
)

RELATIONSHIPS (
  p_to_d AS p (date_key) REFERENCES d,
  p_to_v AS p (venue_key) REFERENCES v,
  p_to_s AS p (shift_key) REFERENCES s
)

FACTS (
  p.walk_in_count AS p.walk_in_count COMMENT = 'Daily shift walk-in count',
  p.vip_reservations AS p.vip_reservations COMMENT = 'Daily shift VIP reservation count',
  p.total_estimated_tax AS p.total_estimated_tax COMMENT = 'Daily shift estimated tax',
  p.avg_check_size AS p.avg_check_size COMMENT = 'Average check size for the venue shift',
  p.avg_spend_per_cover AS p.avg_spend_per_cover COMMENT = 'Average spend per seated cover for the venue shift',
  p.avg_tip_pct AS p.avg_tip_pct COMMENT = 'Average tip percentage for the venue shift',
  p.avg_wait_minutes AS p.avg_wait_minutes COMMENT = 'Average seating wait time in minutes',
  p.avg_turn_time_minutes AS p.avg_turn_time_minutes COMMENT = 'Average table turn time in minutes',
  p.avg_rating AS p.avg_rating COMMENT = 'Average guest rating for the venue shift',
  p.rated_count AS p.rated_count COMMENT = 'Number of rated reservations for the venue shift'
)

DIMENSIONS (
  p.reservation_date AS p.reservation_date WITH SYNONYMS = ('service date', 'business date') COMMENT = 'Calendar date of service',
  d.date_day AS d.date_day COMMENT = 'Calendar date',
  d.day_name AS d.day_name COMMENT = 'Day of week abbreviation',
  d.month_num AS d.month_num COMMENT = 'Calendar month number (1-12)',
  d.month_name AS d.month_name COMMENT = 'Calendar month abbreviation',
  d.quarter_num AS d.quarter_num COMMENT = 'Calendar quarter number (1-4)',
  d.year_num AS d.year_num COMMENT = 'Calendar year',
  d.is_weekend AS d.is_weekend COMMENT = 'Whether the date falls on a weekend',
  v.venue_name AS v.venue_name WITH SYNONYMS = ('restaurant', 'location') COMMENT = 'Full display name of the restaurant venue',
  v.brand_name AS v.brand_name COMMENT = 'Restaurant brand name',
  v.location_name AS v.location_name COMMENT = 'Neighborhood or location name of the venue',
  s.shift_category AS s.shift_category WITH SYNONYMS = ('meal period', 'service period') COMMENT = 'Standardized service period (BRUNCH, LUNCH, DINNER, LATE_NIGHT)',
  s.shift_display_name AS s.shift_display_name COMMENT = 'Display name of the service shift'
)

METRICS (
  p.total_reservations AS SUM(p.total_reservations) WITH SYNONYMS = ('reservation count', 'bookings') COMMENT = 'Total reservations across venue shifts',
  p.completed_reservations AS SUM(p.completed_reservations) COMMENT = 'Total completed reservations',
  p.canceled_reservations AS SUM(p.canceled_reservations) COMMENT = 'Total canceled reservations',
  p.no_show_reservations AS SUM(p.no_show_reservations) COMMENT = 'Total no-show reservations',
  p.total_covers_booked AS SUM(p.total_covers_booked) COMMENT = 'Total covers booked',
  p.total_covers_seated AS SUM(p.total_covers_seated) WITH SYNONYMS = ('covers', 'seated guests') COMMENT = 'Total covers seated',
  p.total_net_revenue AS SUM(p.total_net_revenue) WITH SYNONYMS = ('net sales', 'net revenue') COMMENT = 'Total net revenue',
  p.total_gross_revenue AS SUM(p.total_gross_revenue) WITH SYNONYMS = ('gross sales', 'total revenue') COMMENT = 'Total gross revenue including tax and tip',
  p.total_tips AS SUM(p.total_tips) COMMENT = 'Total tips collected',
  p.completion_rate AS p.completed_reservations / NULLIF(p.total_reservations, 0) COMMENT = 'Overall reservation completion rate',
  p.cancellation_rate AS p.canceled_reservations / NULLIF(p.total_reservations, 0) COMMENT = 'Overall reservation cancellation rate',
  p.no_show_rate AS p.no_show_reservations / NULLIF(p.total_reservations, 0) COMMENT = 'Overall reservation no-show rate'
)

COMMENT = 'Daily venue and service shift performance semantic view covering reservations, covers, completion and cancellation rates, revenue, tips, wait times, turn times, and guest ratings.'

AI_VERIFIED_QUERIES (
  daily_revenue_by_venue_and_shift AS (
    QUESTION 'What is total net revenue by venue and shift?'
    ONBOARDING_QUESTION TRUE
    SQL 'SELECT v.venue_name, s.shift_category, SUM(p.total_net_revenue) AS total_net_revenue FROM p JOIN v ON p.venue_key = v.venue_key JOIN s ON p.shift_key = s.shift_key GROUP BY 1, 2 ORDER BY 3 DESC'
  )
)
