-- Mart: customer dimension, SCD Type 2 on loyalty_tier, city, state and zip.
-- One row per customer version. customer_key is the surrogate key.
select
    customer_key,
    customer_id,
    first_name,
    last_name,
    full_name,
    email,
    phone,
    zip,
    city,
    state,
    loyalty_tier,
    signup_date,
    effective_date,
    expiration_date,
    is_current
from {{ ref('int_customer_versions') }}
