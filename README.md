# MetroEats dbt Project (ALY6600 Final Project, Milestone 3)

Darpan Radadiya, ALY6600 Data Warehousing and Querying, Northeastern University.

Transforms the raw MetroEats food-delivery export into a star schema in Google BigQuery.

## Star schema

- **Fact:** `fct_order_line`. Grain: one row per order line as exported (5,011 rows).
  Degenerate dimensions: `order_id`, `order_line_nbr`.
- **Dimensions:** `dim_customer` (SCD Type 2), `dim_restaurant`, `dim_item`,
  `dim_driver`, `dim_date`, `dim_order_profile` (junk dimension).
- **Snapshot:** `snap_customers`, check strategy on loyalty_tier, city, state, zip.

## Layers

| Layer | Folder | Materialized | BigQuery dataset |
|---|---|---|---|
| Raw (Milestone 1 load) | n/a | table | `aly6600_fp` |
| Staging | `models/staging` | view | `aly6600_fp3_staging` |
| Intermediate | `models/intermediate` | view | `aly6600_fp3_intermediate` |
| Marts | `models/marts` | table | `aly6600_fp3_marts` |
| Snapshot | `snapshots` | table | `aly6600_fp3_snapshots` |

## Run order

The snapshot reads `stg_customers`, and `dim_customer` reads the snapshot.

```bash
dbt run --select staging
dbt snapshot
dbt run
dbt test
dbt docs generate && dbt docs serve
```
