{{ config(materialized='semantic_view') }}

TABLES (
  r AS {{ ref('fct_reservations') }}
    PRIMARY KEY (reservation_key)
    COMMENT = 'Core transactional fact table at 1 row per reservation',
  brt AS {{ ref('bridge_reservation_tags') }}
    PRIMARY KEY (reservation_tag_key)
    COMMENT = 'Many-to-many bridge connecting reservations to tags',
  d AS {{ ref('dim_date') }}
    PRIMARY KEY (date_key)
    COMMENT = 'Calendar date dimension for scheduled reservation dates',
  v AS {{ ref('dim_venue') }}
    PRIMARY KEY (venue_key)
    COMMENT = 'Conformed restaurant venue dimension',
  sa AS {{ ref('dim_seating_area') }}
    PRIMARY KEY (seating_area_key)
    COMMENT = 'Conformed seating area dimension',
  c AS {{ ref('dim_client') }}
    PRIMARY KEY (client_key)
    COMMENT = 'Conformed guest dimension with lifetime engagement attributes',
  bc AS {{ ref('dim_booking_channel') }}
    PRIMARY KEY (booking_channel_key)
    COMMENT = 'Conformed booking channel and reservation type dimension',
  s AS {{ ref('dim_shift') }}
    PRIMARY KEY (shift_key)
    COMMENT = 'Conformed service shift dimension',
  t AS {{ ref('dim_tag') }}
    PRIMARY KEY (tag_key)
    COMMENT = 'Conformed reservation tag dimension'
)

RELATIONSHIPS (
  r_to_d AS r (date_key) REFERENCES d,
  r_to_v AS r (venue_key) REFERENCES v,
  r_to_sa AS r (seating_area_key) REFERENCES sa,
  r_to_c AS r (client_key) REFERENCES c,
  r_to_bc AS r (booking_channel_key) REFERENCES bc,
  r_to_s AS r (shift_key) REFERENCES s,
  brt_to_r AS brt (reservation_key) REFERENCES r,
  brt_to_t AS brt (tag_key) REFERENCES t
)

FACTS (
  r.party_size AS r.party_size COMMENT = 'Number of guests (covers) on the reservation',
  r.total_net_payment AS r.total_net_payment COMMENT = 'Net payment amount excluding tax and tip',
  r.estimated_tax_amount AS r.estimated_tax_amount COMMENT = 'Estimated tax amount on the reservation',
  r.total_tip AS r.total_tip COMMENT = 'Tip amount paid on the reservation',
  r.total_payment AS r.total_payment COMMENT = 'Gross payment amount including tax and tip',
  r.tip_pct AS r.tip_pct COMMENT = 'Tip percentage relative to net payment',
  r.net_revenue_per_guest AS r.net_revenue_per_guest COMMENT = 'Net payment divided by party size',
  r.seating_wait_minutes AS r.seating_wait_minutes COMMENT = 'Minutes waited between scheduled arrival and seating',
  r.actual_duration_minutes AS r.actual_duration_minutes COMMENT = 'Actual dining duration in minutes',
  r.planned_duration_minutes AS r.planned_duration_minutes COMMENT = 'Planned dining duration in minutes',
  r.duration_variance_minutes AS r.duration_variance_minutes COMMENT = 'Difference between actual and planned duration in minutes',
  r.lead_time_hours AS r.lead_time_hours COMMENT = 'Hours between booking creation and scheduled arrival',
  r.rating AS r.rating COMMENT = 'Post-visit guest rating'
)

DIMENSIONS (
  r.reservation_id AS r.reservation_id COMMENT = 'Natural SevenRooms reservation identifier',
  r.reservation_date AS r.reservation_date WITH SYNONYMS = ('booking date', 'visit date') COMMENT = 'Scheduled reservation date',
  r.status AS r.status WITH SYNONYMS = ('reservation status') COMMENT = 'Detailed reservation lifecycle status (COMPLETE, BOOKED, SEATED, CANCELED, NO_SHOW)',
  r.status_simple AS r.status_simple COMMENT = 'Simplified reservation status',
  r.is_completed AS r.is_completed COMMENT = 'Whether the reservation was completed',
  r.is_canceled AS r.is_canceled COMMENT = 'Whether the reservation was canceled',
  r.is_no_show AS r.is_no_show COMMENT = 'Whether the reservation was a no-show',
  r.is_walk_in AS r.is_walk_in COMMENT = 'Whether the reservation was a walk-in',
  r.is_vip_reservation AS r.is_vip COMMENT = 'Whether the reservation was flagged as VIP',
  r.has_min_spend AS r.has_min_spend COMMENT = 'Whether the reservation had a minimum spend requirement',
  r.met_min_spend AS r.met_min_spend COMMENT = 'Whether the reservation met its minimum spend requirement',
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
  sa.seating_area_name AS sa.seating_area_name WITH SYNONYMS = ('dining area', 'section') COMMENT = 'Name of the seating area within the venue',
  sa.has_minimum_spend_policy AS sa.has_minimum_spend_policy COMMENT = 'Whether the seating area enforces a minimum spend policy',
  c.full_name AS c.full_name WITH SYNONYMS = ('guest name', 'client name') COMMENT = 'Full name of the guest',
  c.guest_segment AS c.guest_segment WITH SYNONYMS = ('customer tier', 'loyalty tier') COMMENT = 'Derived guest engagement tier (VIP, Repeat, One-Time, No Completed Visits)',
  c.is_vip_guest AS c.is_vip COMMENT = 'Whether the guest is marked as a VIP',
  bc.booked_by AS bc.booked_by COMMENT = 'Channel through which the reservation was created',
  bc.reservation_type AS bc.reservation_type COMMENT = 'RESERVATION vs WALK_IN classification',
  bc.channel_group AS bc.channel_group WITH SYNONYMS = ('booking channel') COMMENT = 'High-level channel grouping (Digital Self-Service, Direct Staff, Walk-In)',
  s.shift_category AS s.shift_category WITH SYNONYMS = ('meal period', 'service period') COMMENT = 'Standardized service period (BRUNCH, LUNCH, DINNER, LATE_NIGHT)',
  s.shift_display_name AS s.shift_display_name COMMENT = 'Display name of the service shift',
  t.tag_name AS t.tag_name WITH SYNONYMS = ('reservation tag') COMMENT = 'Natural tag label applied to a reservation',
  t.tag_category AS t.tag_category COMMENT = 'Analytical grouping for tags (Dietary, Occasion, Seating Preference, Guest Profile, Other)'
)

METRICS (
  r.total_reservations AS COUNT(r.reservation_key) WITH SYNONYMS = ('reservation count', 'bookings') COMMENT = 'Total number of reservations',
  r.completed_reservations AS COUNT_IF(r.is_completed) COMMENT = 'Number of completed reservations',
  r.canceled_reservations AS COUNT_IF(r.is_canceled) COMMENT = 'Number of canceled reservations',
  r.no_show_reservations AS COUNT_IF(r.is_no_show) COMMENT = 'Number of no-show reservations',
  r.total_covers AS SUM(r.party_size) WITH SYNONYMS = ('total guests', 'covers') COMMENT = 'Total number of guests across reservations',
  r.total_net_revenue AS SUM(r.total_net_payment) WITH SYNONYMS = ('net sales', 'net revenue') COMMENT = 'Total net payment revenue',
  r.total_gross_revenue AS SUM(r.total_payment) WITH SYNONYMS = ('gross sales', 'total revenue') COMMENT = 'Total gross payment revenue including tax and tip',
  r.total_tips AS SUM(r.total_tip) COMMENT = 'Total tip amount',
  r.avg_party_size AS AVG(r.party_size) COMMENT = 'Average party size per reservation',
  r.avg_rating AS AVG(r.rating) COMMENT = 'Average guest rating across rated reservations'
)

COMMENT = 'Reservation-level restaurant analytics semantic view covering bookings, guests, venues, seating areas, shifts, channels, payments, and tags.'

AI_VERIFIED_QUERIES (
  reservations_by_venue_and_month AS (
    QUESTION 'What are total reservations by venue and month?'
    ONBOARDING_QUESTION TRUE
    SQL 'SELECT v.venue_name, DATE_TRUNC(''month'', r.reservation_date) AS reservation_month, COUNT(r.reservation_key) AS total_reservations FROM r JOIN v ON r.venue_key = v.venue_key GROUP BY 1, 2 ORDER BY 2 DESC, 3 DESC'
  ),
  revenue_by_guest_segment AS (
    QUESTION 'What is total net revenue by guest segment?'
    ONBOARDING_QUESTION TRUE
    SQL 'SELECT c.guest_segment, SUM(r.total_net_payment) AS total_net_revenue FROM r JOIN c ON r.client_key = c.client_key GROUP BY 1 ORDER BY 2 DESC'
  )
)
