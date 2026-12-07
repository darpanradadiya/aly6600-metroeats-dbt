-- Business rule: the allocated tip of an order's lines adds back to the order tip.
-- Returns every order where they differ by more than one cent.
-- Why it matters: the raw tip repeats on every line. If the allocation broke and
-- the raw value leaked through, total tips would be inflated by about 1.9 times,
-- the average number of lines per order (M1 Prediction).
with order_tips as (
    select order_id, max(coalesce(tip, 0)) as order_tip
    from {{ ref('stg_orders') }}
    group by order_id
),

allocated as (
    select order_id, sum(tip_allocated_amount) as allocated_tip
    from {{ ref('fct_order_line') }}
    group by order_id
)

select o.order_id, o.order_tip, a.allocated_tip
from order_tips as o
left join allocated as a
    on o.order_id = a.order_id
where a.allocated_tip is null
   or abs(o.order_tip - a.allocated_tip) > 0.01
