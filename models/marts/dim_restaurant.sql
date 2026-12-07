-- Mart: restaurant dimension. One row per restaurant. Type 1 attributes.
select
    farm_fingerprint(cast(restaurant_id as string))          as restaurant_key,
    restaurant_id,
    restaurant_name,
    brand_name,
    location_nbr,
    cuisine,
    zip,
    city,
    state,
    commission_rate,
    is_active,
    is_suspected_duplicate
from {{ ref('int_restaurant_profile') }}
