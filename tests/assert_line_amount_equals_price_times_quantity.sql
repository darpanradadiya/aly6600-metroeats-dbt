-- Business rule: line_amount = unit_price x quantity, to the cent.
-- Returns every line that breaks it.
-- Why it matters: net_line_amount and commission_amount are both built on
-- line_amount. A mismatch would mean revenue no longer matches what the menu
-- price says was charged.
select order_id, order_line_nbr, unit_price, quantity, line_amount
from {{ ref('fct_order_line') }}
where abs(line_amount - unit_price * quantity) > 0.01
