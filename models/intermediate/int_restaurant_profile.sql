-- Intermediate: one row per restaurant, with the brand split out of the name
-- and the two re-entered duplicates flagged.
-- "nonna's kitchen" (41) and "SAKURA HOUSE" (42) repeat restaurants 1 and 2
-- with different casing. They have no orders, so they are flagged, not deleted.
with restaurants as (
    select
        *,
        trim(regexp_replace(restaurant_name, r'\s*#\d+$', ''))         as brand_name,
        coalesce(cast(regexp_extract(restaurant_name, r'#(\d+)$') as int64), 1)
                                                                       as location_nbr
    from {{ ref('stg_restaurants') }}
)

select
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
    row_number() over (
        partition by lower(brand_name), location_nbr
        order by restaurant_id
    ) > 1                                                              as is_suspected_duplicate
from restaurants
