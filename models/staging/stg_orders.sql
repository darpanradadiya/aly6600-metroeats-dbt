-- Staging: one row per order line, exactly as exported. Cleaning and casting only.
-- Casing fixed on order_status, payment_method and item_category (M1 Observation 3).
-- quantity = 99 rows are kept here. They are flagged later, not deleted.
with source as (
    select * from {{ source('metroeats_raw', 'orders') }}
)

select
    order_id,
    cast(order_datetime as datetime)                         as order_datetime,
    customer_id,
    restaurant_id,
    driver_id,
    item_id,
    initcap(lower(trim(item_category)))                      as item_category, -- 15 values -> 5
    cast(unit_price as numeric)                              as unit_price,
    quantity,
    cast(line_total as numeric)                              as line_total,
    cast(discount as numeric)                                as discount,      -- NULL on 782 lines
    cast(tip as numeric)                                     as tip,           -- order level, NULL on 460 orders
    lower(trim(payment_method))                              as payment_method,
    lower(trim(order_status))                                as order_status
from source
