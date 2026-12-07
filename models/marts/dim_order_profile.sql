-- Mart: junk dimension for the two low-cardinality order flags.
-- One row per payment method and order status combination (3 x 2 = 6 rows).
-- Keeps text flags off the fact table.
with combos as (
    select distinct payment_method, order_status
    from {{ ref('int_order_lines') }}
)

select
    farm_fingerprint(concat(payment_method, '|', order_status)) as order_profile_key,
    payment_method,
    case payment_method
        when 'card'      then 'Card'
        when 'paypal'    then 'PayPal'
        when 'apple_pay' then 'Apple Pay'
    end                                                      as payment_method_label,
    case when payment_method = 'card' then 'Card'
         else 'Digital wallet' end                           as payment_channel,
    order_status,
    order_status = 'delivered'                               as is_delivered,
    order_status = 'cancelled'                               as is_cancelled
from combos
