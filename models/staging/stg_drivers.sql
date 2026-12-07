-- Staging: one row per driver. Casting and casing only.
with source as (
    select * from {{ source('metroeats_raw', 'drivers') }}
)

select
    driver_id,
    trim(driver_name)                                        as driver_name,
    initcap(trim(vehicle_type))                              as vehicle_type,
    initcap(trim(region))                                    as region,
    cast(hire_date as date)                                  as hire_date,
    initcap(trim(status))                                    as status
from source
