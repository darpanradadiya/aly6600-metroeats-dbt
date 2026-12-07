-- Mart: menu item dimension. One row per item.
-- No restaurant column on purpose: 4,883 of 5,011 lines sell an item listed under
-- a different restaurant (M2 Evolution Note #1). The restaurant comes from the order.
select
    farm_fingerprint(cast(item_id as string))                as item_key,
    item_id,
    item_name,
    item_category,
    base_price,
    case
        when base_price < 8  then 'Low (under $8)'
        when base_price < 15 then 'Mid ($8 to $15)'
        else 'High ($15 and over)'
    end                                                      as price_band
from {{ ref('stg_menu_items') }}
