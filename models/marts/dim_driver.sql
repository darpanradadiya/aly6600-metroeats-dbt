-- Mart: driver dimension. One row per driver. Type 1 attributes.
select
    farm_fingerprint(cast(driver_id as string))              as driver_key,
    driver_id,
    driver_name,
    split(driver_name, ' ')[safe_offset(0)]                  as first_name,
    split(driver_name, ' ')[safe_offset(1)]                  as last_name,
    vehicle_type,
    region,
    hire_date,
    extract(year from hire_date)                             as hire_year,
    status
from {{ ref('stg_drivers') }}
