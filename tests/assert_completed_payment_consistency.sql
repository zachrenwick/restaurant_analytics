select
    reservation_id,
    total_net_payment,
    total_tip,
    total_payment,
    estimated_tax_amount
from {{ ref('fct_reservations') }}
where
    is_completed
    and (
        total_payment is null
        or total_net_payment is null
        or total_tip is null
        or total_payment < total_net_payment + total_tip
        or estimated_tax_amount < 0
    )
