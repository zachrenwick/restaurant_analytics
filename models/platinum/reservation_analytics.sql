{{ config(materialized='semantic_view') }}

TABLES (
  reservations AS {{ ref('fct_reservations') }}
    PRIMARY KEY (reservation_key)
    COMMENT = 'Core transactional fact table at 1 row per reservation',
  reservation_tags AS {{ ref('bridge_reservation_tags') }}
    PRIMARY KEY (reservation_tag_key)
    COMMENT = 'Many-to-many bridge connecting reservations to tags',
  dates AS {{ ref('dim_date') }}
    PRIMARY KEY (date_key)
    COMMENT = 'Calendar date dimension for scheduled reservation dates',
  venues AS {{ ref('dim_venue') }}
    PRIMARY KEY (venue_key)
    COMMENT = 'Conformed restaurant venue dimension',
  seating_areas AS {{ ref('dim_seating_area') }}
    PRIMARY KEY (seating_area_key)
    COMMENT = 'Conformed seating area dimension',
  clients AS {{ ref('dim_client') }}
    PRIMARY KEY (client_key)
    COMMENT = 'Conformed guest dimension with lifetime engagement attributes',
  booking_channels AS {{ ref('dim_booking_channel') }}
    PRIMARY KEY (booking_channel_key)
    COMMENT = 'Conformed booking channel and reservation type dimension',
  shifts AS {{ ref('dim_shift') }}
    PRIMARY KEY (shift_key)
    COMMENT = 'Conformed service shift dimension',
  tags AS {{ ref('dim_tag') }}
    PRIMARY KEY (tag_key)
    COMMENT = 'Conformed reservation tag dimension'
)

RELATIONSHIPS (
  reservations_to_dates AS reservations (date_key) REFERENCES dates,
  reservations_to_venues AS reservations (venue_key) REFERENCES venues,
  reservations_to_seating_areas AS reservations (seating_area_key) REFERENCES seating_areas,
  reservations_to_clients AS reservations (client_key) REFERENCES clients,
  reservations_to_booking_channels AS reservations (booking_channel_key) REFERENCES booking_channels,
  reservations_to_shifts AS reservations (shift_key) REFERENCES shifts,
  reservation_tags_to_reservations AS reservation_tags (reservation_key) REFERENCES reservations,
  reservation_tags_to_tags AS reservation_tags (tag_key) REFERENCES tags
)

FACTS (
  reservations.party_size AS reservations.party_size COMMENT = 'Number of guests (covers) on the reservation',
  reservations.total_net_payment AS reservations.total_net_payment COMMENT = 'Net payment amount excluding tax and tip',
  reservations.estimated_tax_amount AS reservations.estimated_tax_amount COMMENT = 'Estimated tax amount on the reservation',
  reservations.total_tip AS reservations.total_tip COMMENT = 'Tip amount paid on the reservation',
  reservations.total_payment AS reservations.total_payment COMMENT = 'Gross payment amount including tax and tip',
  reservations.tip_pct AS reservations.tip_pct COMMENT = 'Tip percentage relative to net payment',
  reservations.net_revenue_per_guest AS reservations.net_revenue_per_guest COMMENT = 'Net payment divided by party size',
  reservations.seating_wait_minutes AS reservations.seating_wait_minutes COMMENT = 'Minutes waited between scheduled arrival and seating',
  reservations.actual_duration_minutes AS reservations.actual_duration_minutes COMMENT = 'Actual dining duration in minutes',
  reservations.planned_duration_minutes AS reservations.planned_duration_minutes COMMENT = 'Planned dining duration in minutes',
  reservations.duration_variance_minutes AS reservations.duration_variance_minutes COMMENT = 'Difference between actual and planned duration in minutes',
  reservations.lead_time_hours AS reservations.lead_time_hours COMMENT = 'Hours between booking creation and scheduled arrival',
  reservations.rating AS reservations.rating COMMENT = 'Post-visit guest rating'
)

DIMENSIONS (
  reservations.reservation_id AS reservations.reservation_id COMMENT = 'Natural SevenRooms reservation identifier',
  reservations.reservation_date AS reservations.reservation_date WITH SYNONYMS = ('booking date', 'visit date') COMMENT = 'Scheduled reservation date',
  reservations.status AS reservations.status WITH SYNONYMS = ('reservation status') COMMENT = 'Detailed reservation lifecycle status (COMPLETE, BOOKED, SEATED, CANCELED, NO_SHOW)',
  reservations.status_simple AS reservations.status_simple COMMENT = 'Simplified reservation status',
  reservations.is_completed AS reservations.is_completed COMMENT = 'Whether the reservation was completed',
  reservations.is_canceled AS reservations.is_canceled COMMENT = 'Whether the reservation was canceled',
  reservations.is_no_show AS reservations.is_no_show COMMENT = 'Whether the reservation was a no-show',
  reservations.is_walk_in AS reservations.is_walk_in COMMENT = 'Whether the reservation was a walk-in',
  reservations.is_vip_reservation AS reservations.is_vip COMMENT = 'Whether the reservation was flagged as VIP',
  reservations.has_min_spend AS reservations.has_min_spend COMMENT = 'Whether the reservation had a minimum spend requirement',
  reservations.met_min_spend AS reservations.met_min_spend COMMENT = 'Whether the reservation met its minimum spend requirement',
  dates.date_day AS dates.date_day COMMENT = 'Calendar date',
  dates.day_name AS dates.day_name COMMENT = 'Day of week abbreviation',
  dates.month_num AS dates.month_num COMMENT = 'Calendar month number (1-12)',
  dates.month_name AS dates.month_name COMMENT = 'Calendar month abbreviation',
  dates.quarter_num AS dates.quarter_num COMMENT = 'Calendar quarter number (1-4)',
  dates.year_num AS dates.year_num COMMENT = 'Calendar year',
  dates.is_weekend AS dates.is_weekend COMMENT = 'Whether the date falls on a weekend',
  venues.venue_name AS venues.venue_name WITH SYNONYMS = ('restaurant', 'location') COMMENT = 'Full display name of the restaurant venue',
  venues.brand_name AS venues.brand_name COMMENT = 'Restaurant brand name',
  venues.location_name AS venues.location_name COMMENT = 'Neighborhood or location name of the venue',
  seating_areas.seating_area_name AS seating_areas.seating_area_name WITH SYNONYMS = ('dining area', 'section') COMMENT = 'Name of the seating area within the venue',
  seating_areas.has_minimum_spend_policy AS seating_areas.has_minimum_spend_policy COMMENT = 'Whether the seating area enforces a minimum spend policy',
  clients.full_name AS clients.full_name WITH SYNONYMS = ('guest name', 'client name') COMMENT = 'Full name of the guest',
  clients.guest_segment AS clients.guest_segment WITH SYNONYMS = ('customer tier', 'loyalty tier') COMMENT = 'Derived guest engagement tier (VIP, Repeat, One-Time, No Completed Visits)',
  clients.is_vip_guest AS clients.is_vip COMMENT = 'Whether the guest is marked as a VIP',
  booking_channels.booked_by AS booking_channels.booked_by COMMENT = 'Channel through which the reservation was created',
  booking_channels.reservation_type AS booking_channels.reservation_type COMMENT = 'RESERVATION vs WALK_IN classification',
  booking_channels.channel_group AS booking_channels.channel_group WITH SYNONYMS = ('booking channel') COMMENT = 'High-level channel grouping (Digital Self-Service, Direct Staff, Walk-In)',
  shifts.shift_category AS shifts.shift_category WITH SYNONYMS = ('meal period', 'service period') COMMENT = 'Standardized service period (BRUNCH, LUNCH, DINNER, LATE_NIGHT)',
  shifts.shift_display_name AS shifts.shift_display_name COMMENT = 'Display name of the service shift',
  tags.tag_name AS tags.tag_name WITH SYNONYMS = ('reservation tag') COMMENT = 'Natural tag label applied to a reservation',
  tags.tag_category AS tags.tag_category COMMENT = 'Analytical grouping for tags (Dietary, Occasion, Seating Preference, Guest Profile, Other)'
)

METRICS (
  reservations.total_reservations AS COUNT(reservations.reservation_key) WITH SYNONYMS = ('reservation count', 'bookings') COMMENT = 'Total number of reservations',
  reservations.completed_reservations AS COUNT_IF(reservations.is_completed) COMMENT = 'Number of completed reservations',
  reservations.canceled_reservations AS COUNT_IF(reservations.is_canceled) COMMENT = 'Number of canceled reservations',
  reservations.no_show_reservations AS COUNT_IF(reservations.is_no_show) COMMENT = 'Number of no-show reservations',
  reservations.total_covers AS SUM(reservations.party_size) WITH SYNONYMS = ('total guests', 'covers') COMMENT = 'Total number of guests across reservations',
  reservations.total_net_revenue AS SUM(reservations.total_net_payment) WITH SYNONYMS = ('net sales', 'net revenue') COMMENT = 'Total net payment revenue',
  reservations.total_gross_revenue AS SUM(reservations.total_payment) WITH SYNONYMS = ('gross sales', 'total revenue') COMMENT = 'Total gross payment revenue including tax and tip',
  reservations.total_tips AS SUM(reservations.total_tip) COMMENT = 'Total tip amount',
  reservations.avg_party_size AS AVG(reservations.party_size) COMMENT = 'Average party size per reservation',
  reservations.avg_rating AS AVG(reservations.rating) COMMENT = 'Average guest rating across rated reservations'
)

COMMENT = 'Reservation-level restaurant analytics semantic view covering bookings, guests, venues, seating areas, shifts, channels, payments, and tags.'

AI_VERIFIED_QUERIES (
  reservations_by_venue_and_month AS (
    QUESTION 'What are total reservations by venue and month?'
    ONBOARDING_QUESTION TRUE
    SQL 'SELECT venues.venue_name, DATE_TRUNC(''month'', reservations.reservation_date) AS reservation_month, COUNT(reservations.reservation_key) AS total_reservations FROM reservations JOIN venues ON reservations.venue_key = venues.venue_key GROUP BY 1, 2 ORDER BY 2 DESC, 3 DESC'
  ),
  revenue_by_guest_segment AS (
    QUESTION 'What is total net revenue by guest segment?'
    ONBOARDING_QUESTION TRUE
    SQL 'SELECT clients.guest_segment, SUM(reservations.total_net_payment) AS total_net_revenue FROM reservations JOIN clients ON reservations.client_key = clients.client_key GROUP BY 1 ORDER BY 2 DESC'
  )
)
