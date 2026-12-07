-- Staging: one row per menu item. Casting only; menu categories are already clean.
with source as (
    select * from {{ source('metroeats_raw', 'menu_items') }}
)

select
    item_id,
    restaurant_id                                            as menu_restaurant_id,
    trim(item_name)                                          as item_name,
    initcap(lower(trim(item_category)))                      as item_category,
    cast(base_price as numeric)                              as base_price
from source
