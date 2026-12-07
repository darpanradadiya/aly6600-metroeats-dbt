-- Staging: one row per restaurant. Name trimmed, cuisine casing fixed.
-- BBQ is kept in capitals; plain INITCAP would turn it into Bbq (M2 Evolution Note #1).
with source as (
    select * from {{ source('metroeats_raw', 'restaurants') }}
)

select
    restaurant_id,
    trim(restaurant_name)                                    as restaurant_name,
    case when upper(trim(cuisine)) = 'BBQ' then 'BBQ'
         else initcap(lower(trim(cuisine))) end              as cuisine,
    lpad(cast(zip as string), 5, '0')                        as zip,
    trim(city)                                               as city,
    upper(trim(state))                                       as state,
    cast(commission_rate as numeric)                         as commission_rate,
    lower(cast(is_active as string)) in ('1', 'true')        as is_active
from source
