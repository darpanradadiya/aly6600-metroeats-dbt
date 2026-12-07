-- Intermediate: one row per customer version, from the SCD Type 2 snapshot.
-- Turns dbt's snapshot columns into business effective dates.
-- The first version starts at the earlier of signup_date and the first order,
-- because 122 of 200 customers ordered before their recorded signup_date.
with versions as (
    select * from {{ ref('snap_customers') }}
),

first_orders as (
    select customer_id, min(date(order_datetime)) as first_order_date
    from {{ ref('stg_orders') }}
    group by customer_id
),

numbered as (
    select
        v.*,
        f.first_order_date,
        row_number() over (
            partition by v.customer_id order by v.dbt_valid_from
        )                                                    as version_nbr
    from versions as v
    left join first_orders as f
        on v.customer_id = f.customer_id
)

select
    farm_fingerprint(dbt_scd_id)                             as customer_key,
    customer_id,
    first_name,
    last_name,
    concat(first_name, ' ', last_name)                       as full_name,
    email,
    phone,
    zip,
    city,
    state,
    loyalty_tier,
    signup_date,
    version_nbr,
    case
        when version_nbr = 1
            then least(signup_date, coalesce(first_order_date, signup_date))
        else date(dbt_valid_from)
    end                                                      as effective_date,
    coalesce(date_sub(date(dbt_valid_to), interval 1 day),
             date '9999-12-31')                              as expiration_date,
    dbt_valid_to is null                                     as is_current
from numbered
