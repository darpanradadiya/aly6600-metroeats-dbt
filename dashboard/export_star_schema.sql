-- MetroEats dashboard export (ALY6600 Final Project, Milestone 4)
--
-- Tableau Public cannot connect to BigQuery directly.
-- These six queries export the star schema from aly6600_fp3_marts as CSV files.
-- In Tableau, the files are related on their surrogate keys, rebuilding the star.
--
-- How to use:
--   1. Run one query at a time in the BigQuery console.
--   2. Click Save results, then CSV (local file).
--   3. Rename the file to the name in the query comment.
--
-- Why the letter prefix on keys:
--   Keys are 19-digit farm_fingerprint() integers.
--   Tableau reads them from CSV as decimals and rounds them, which breaks the joins.
--   A letter prefix (C, R, I, P) makes Tableau keep them as exact text.
--   The same prefix is used on both sides of every join, so matches stay exact.
--
-- Privacy: Tableau Public is public, so customer names, emails and phones are left out.
-- dim_driver is not exported because no dashboard view uses it.


-- 1. fct_order_line.csv (5,011 rows)
SELECT
  order_id,
  order_line_nbr,
  CONCAT('C', CAST(customer_key AS STRING))      AS customer_key,
  CONCAT('R', CAST(restaurant_key AS STRING))    AS restaurant_key,
  CONCAT('I', CAST(item_key AS STRING))          AS item_key,
  date_key,
  CONCAT('P', CAST(order_profile_key AS STRING)) AS order_profile_key,
  quantity, unit_price, line_amount, discount_amount, net_line_amount,
  tip_allocated_amount, commission_amount, line_count, is_quantity_outlier
FROM `aly6600-lab-1.aly6600_fp3_marts.fct_order_line`;


-- 2. dim_customer.csv (200 rows)
SELECT
  CONCAT('C', CAST(customer_key AS STRING)) AS customer_key,
  customer_id, city, state, loyalty_tier,
  effective_date, expiration_date, is_current
FROM `aly6600-lab-1.aly6600_fp3_marts.dim_customer`;


-- 3. dim_restaurant.csv (42 rows)
SELECT
  CONCAT('R', CAST(restaurant_key AS STRING)) AS restaurant_key,
  restaurant_id, restaurant_name, brand_name, cuisine,
  city, state, commission_rate, is_active
FROM `aly6600-lab-1.aly6600_fp3_marts.dim_restaurant`;


-- 4. dim_item.csv (150 rows)
SELECT
  CONCAT('I', CAST(item_key AS STRING)) AS item_key,
  item_id, item_name, item_category, price_band
FROM `aly6600-lab-1.aly6600_fp3_marts.dim_item`;


-- 5. dim_date.csv (731 rows)
SELECT date_key, full_date, year, quarter, month_num, month_name, day_name, is_weekend
FROM `aly6600-lab-1.aly6600_fp3_marts.dim_date`;


-- 6. dim_order_profile.csv (6 rows)
SELECT
  CONCAT('P', CAST(order_profile_key AS STRING)) AS order_profile_key,
  payment_method_label, payment_channel, order_status, is_delivered, is_cancelled
FROM `aly6600-lab-1.aly6600_fp3_marts.dim_order_profile`;
