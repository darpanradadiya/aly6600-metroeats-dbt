-- Intermediate: one row per order line, with the derived columns the fact needs.
-- 1. order_line_nbr numbers the lines inside each order. The export has no line ID,
--    and 23 order + item pairs repeat, so the item alone cannot identify a line.
--    Repeated pairs stay as separate lines. Summing them turned 99 + 1 into 100 in M2.
-- 2. Tip is recorded once per order but repeated on every line (same value on all
--    2,600 orders). It is split evenly across the lines so a SUM gives the real tip.
with lines as (
    select * from {{ ref('stg_orders') }}
)

select
    order_id,
    row_number() over (
        partition by order_id
        order by item_id, quantity, unit_price
    )                                                        as order_line_nbr,
    count(*) over (partition by order_id)                    as lines_in_order,
    order_datetime,
    date(order_datetime)                                     as order_date,
    customer_id,
    restaurant_id,
    driver_id,
    item_id,
    payment_method,
    order_status,
    quantity,
    unit_price,
    line_total                                               as line_amount,
    coalesce(discount, 0)                                    as discount_amount,
    line_total - coalesce(discount, 0)                       as net_line_amount,
    coalesce(tip, 0)
        / count(*) over (partition by order_id)              as tip_allocated_amount,
    quantity = 99                                            as is_quantity_outlier   -- M1 Observation 1
from lines
