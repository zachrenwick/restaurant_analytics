with counts as (
    select
        (select count(*) from {{ ref('sevenrooms_reservations') }}) as seed_cnt,
        (select count(*) from {{ ref('brz_sevenrooms__reservations') }}) as bronze_cnt,
        (select count(*) from {{ ref('slv_sevenrooms__reservations') }}) as silver_cnt,
        (select count(*) from {{ ref('fct_reservations') }}) as gold_cnt
)

select *
from counts
where
    seed_cnt != bronze_cnt
    or bronze_cnt != silver_cnt
    or silver_cnt != gold_cnt
