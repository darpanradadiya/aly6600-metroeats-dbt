-- Mart: date dimension. One row per day for every year that has orders.
with bounds as (
    select
        date_trunc(min(order_date), year)                    as first_day,
        last_day(max(order_date), year)                      as last_day
    from {{ ref('int_order_lines') }}
),

days as (
    select d
    from bounds, unnest(generate_date_array(first_day, last_day)) as d
)

select
    cast(format_date('%Y%m%d', d) as int64)                  as date_key,
    d                                                        as full_date,
    format_date('%A', d)                                     as day_name,
    extract(dayofweek from d) in (1, 7)                      as is_weekend,
    extract(day from d)                                      as day_of_month,
    extract(month from d)                                    as month_num,
    format_date('%B', d)                                     as month_name,
    extract(quarter from d)                                  as quarter,
    extract(year from d)                                     as year
from days
