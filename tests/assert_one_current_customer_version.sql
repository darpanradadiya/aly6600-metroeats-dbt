-- Business rule (SCD Type 2): each customer has exactly one current version,
-- and no two versions of the same customer overlap in time.
-- Why it matters: an overlap would match one order line to two versions, so
-- the fact row count test would also fail and revenue by tier would double.
with current_count as (
    select customer_id, countif(is_current) as current_versions
    from {{ ref('dim_customer') }}
    group by customer_id
    having countif(is_current) <> 1
),

overlaps as (
    select a.customer_id
    from {{ ref('dim_customer') }} as a
    inner join {{ ref('dim_customer') }} as b
        on  a.customer_id = b.customer_id
        and a.customer_key <> b.customer_key
        and a.effective_date <= b.expiration_date
        and b.effective_date <= a.expiration_date
)

select customer_id from current_count
union all
select customer_id from overlaps
