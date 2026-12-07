-- Staging: one row per customer. The customers table is the source of truth for
-- customer attributes, not the copies repeated on order lines (M1 Observation 2).
with source as (
    select * from {{ source('metroeats_raw', 'customers') }}
)

select
    customer_id,
    trim(first_name)                                         as first_name,
    trim(last_name)                                          as last_name,
    coalesce(lower(trim(email)), 'unknown')                  as email,         -- 20 NULLs
    coalesce(trim(phone), 'unknown')                         as phone,         -- 41 NULLs
    lpad(cast(zip as string), 5, '0')                        as zip,           -- keep leading zeros
    trim(city)                                               as city,
    upper(trim(state))                                       as state,
    initcap(trim(loyalty_tier))                              as loyalty_tier,
    cast(signup_date as date)                                as signup_date
from source
