-- Business rule: the fact keeps every exported order line, no more and no fewer.
-- Returns a row only if the counts differ.
-- Why it matters: the fact uses INNER JOINs, including the Type 2 date-range join
-- to dim_customer. A gap in a customer's versions would silently drop lines;
-- an overlap would duplicate them. Both change total revenue with no error.
select
    (select count(*) from {{ ref('stg_orders') }})      as source_lines,
    (select count(*) from {{ ref('fct_order_line') }})  as fact_lines
from (select 1)
where (select count(*) from {{ ref('stg_orders') }})
   <> (select count(*) from {{ ref('fct_order_line') }})
