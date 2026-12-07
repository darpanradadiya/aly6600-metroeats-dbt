-- Mart: order line fact. Grain: one row per order line as exported (5,011 rows).
-- order_id and order_line_nbr are degenerate dimensions.
-- Customer joins to the version valid on the order date (SCD Type 2 lookup).
-- commission_amount freezes today's rate onto each line, so later rate changes
-- do not rewrite past revenue (M1 Question 4).
with lines as (
    select * from {{ ref('int_order_lines') }}
)

select
    farm_fingerprint(concat(cast(l.order_id as string), '-',
                            cast(l.order_line_nbr as string))) as order_line_key,
    l.order_id,                                              -- DD
    l.order_line_nbr,                                        -- DD
    c.customer_key,
    r.restaurant_key,
    i.item_key,
    d.driver_key,
    cast(format_date('%Y%m%d', l.order_date) as int64)       as date_key,
    p.order_profile_key,
    l.order_datetime,
    l.quantity,
    l.unit_price,
    l.line_amount,
    l.discount_amount,
    l.net_line_amount,
    l.tip_allocated_amount,
    l.net_line_amount * r.commission_rate                    as commission_amount,
    1                                                        as line_count,
    l.is_quantity_outlier
from lines as l
inner join {{ ref('dim_customer') }} as c
    on  l.customer_id = c.customer_id
    and l.order_date between c.effective_date and c.expiration_date
inner join {{ ref('dim_restaurant') }} as r
    on l.restaurant_id = r.restaurant_id
inner join {{ ref('dim_item') }} as i
    on l.item_id = i.item_id
inner join {{ ref('dim_driver') }} as d
    on l.driver_id = d.driver_id
inner join {{ ref('dim_order_profile') }} as p
    on  l.payment_method = p.payment_method
    and l.order_status   = p.order_status
