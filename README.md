# MetroEats Analytics Pipeline (ALY6600 Final Project)

Darpan Radadiya, ALY6600 Data Warehousing and Querying, Northeastern University, Fall 2026.

This project turns the raw MetroEats food-delivery export into a tested star schema in Google BigQuery.
It is built with dbt Core and shown in a Tableau dashboard.

**Live dashboard:** [MetroEats Revenue Health Dashboard on Tableau Public](https://public.tableau.com/app/profile/darpan.radadiya/viz/MetroEatsRevenueHealthDashboard/MetroEatsDashboard)

---

## Contents

1. [Project overview](#1-project-overview)
2. [Data sources](#2-data-sources)
3. [Dimensional model](#3-dimensional-model)
4. [SCD decisions](#4-scd-decisions)
5. [dbt pipeline and DAG](#5-dbt-pipeline-and-dag)
6. [Testing strategy](#6-testing-strategy)
7. [Dashboard](#7-dashboard)
8. [Assumptions and limitations](#8-assumptions-and-limitations)
9. [Setup instructions](#9-setup-instructions)
10. [Repository structure](#10-repository-structure)

---

## 1. Project overview

MetroEats is a food-delivery platform. It earns a commission on every order a restaurant fills.
The business wants clear answers to three questions:

1. Is revenue growing month to month?
2. Which cuisines earn MetroEats the most commission?
3. Do loyalty members spend more per order?

The raw data could not answer these safely. It was one wide export with repeated values, mixed casing and a few bad rows.
This project fixes that in four milestones:

| Milestone | What was built |
|---|---|
| M1 | Profiled the raw export and normalized it to 3NF |
| M2 | Wrote analytical SQL and found the data traps (Evolution Notes) |
| M3 | Built the star schema with dbt, an SCD Type 2 customer snapshot and 38 tests |
| M4 | Built the Tableau dashboard and this README |

The pipeline runs on BigQuery project `aly6600-lab-1`.

---

## 2. Data sources

The source is the course-provided MetroEats export, loaded into BigQuery in Milestone 1.
It lives in dataset `aly6600_fp` and is read only through dbt `source()` calls.

| Table | Grain | Size |
|---|---|---|
| `orders` | One row per order line (denormalized) | 5,011 lines, 2,600 orders |
| `customers` | One row per customer | 200 |
| `restaurants` | One row per restaurant | 42 |
| `menu_items` | One row per menu item | 150 |
| `drivers` | One row per driver | Lookup table |

Orders run from January 1, 2024 to February 4, 2025.

**Data issues found in profiling, and how the pipeline handles them**

| Issue | Size | Handling |
|---|---|---|
| Quantity of 99 on some lines | 62 lines | Kept and flagged as `is_quantity_outlier` |
| Mixed casing in status, payment and category | 15 category spellings for 5 values | Cleaned in staging |
| Tip repeated on every line of an order | All 2,600 orders | Split evenly across the order's lines |
| No line ID in the export | 23 repeated order + item pairs | `order_line_nbr` created with `row_number()` |
| Restaurants 41 and 42 re-entered with new casing | 2 rows, 0 orders | Flagged as `is_suspected_duplicate` |
| Orders placed before the customer's signup date | 122 of 200 customers | First customer version starts at the earlier date |
| Orders placed before the driver's hire date | 1,396 lines | `hire_date` not used for tenure analysis |
| Item listed under a different restaurant than the order | 4,883 of 5,011 lines | `dim_item` has no restaurant column |
| Missing discount or tip | 782 lines, 460 orders | Treated as 0 |

---

## 3. Dimensional model

**Grain of the fact table:** one row per order line, as exported.
Grain is order line, not order, because discounts vary by line inside the same order.

```mermaid
erDiagram
    fct_order_line }o--|| dim_customer : customer_key
    fct_order_line }o--|| dim_restaurant : restaurant_key
    fct_order_line }o--|| dim_item : item_key
    fct_order_line }o--|| dim_driver : driver_key
    fct_order_line }o--|| dim_date : date_key
    fct_order_line }o--|| dim_order_profile : order_profile_key
```

**Fact table: `fct_order_line` (5,011 rows)**

| Column | Type of column | Meaning |
|---|---|---|
| `order_id`, `order_line_nbr` | Degenerate dimensions | Identify the order and the line |
| `quantity`, `unit_price`, `line_amount` | Measures | What was ordered and charged |
| `discount_amount`, `net_line_amount` | Measures | Revenue after discount |
| `tip_allocated_amount` | Measure | Order tip split across its lines |
| `commission_amount` | Measure | `net_line_amount` x restaurant commission rate |
| `line_count` | Measure | Always 1, for counting lines |
| `is_quantity_outlier` | Flag | True when quantity is 99 |

**Dimensions**

| Dimension | Grain | Rows | Notes |
|---|---|---|---|
| `dim_customer` | One row per customer version | 200 | SCD Type 2 on loyalty tier and address |
| `dim_restaurant` | One row per restaurant | 42 | Brand and location number split from the name |
| `dim_item` | One row per menu item | 150 | Adds a price band |
| `dim_driver` | One row per driver | One per driver | Vehicle type and region |
| `dim_date` | One row per day | 731 | Full years 2024 and 2025 |
| `dim_order_profile` | One row per payment and status pair | 6 | Junk dimension for two low-cardinality flags |

Surrogate keys are built with `farm_fingerprint()`.
They are stable across runs because they hash the natural key.

---

## 4. SCD decisions

| Dimension | Type | Why |
|---|---|---|
| `dim_customer` | **Type 2** | Loyalty tier drives the Q3 analysis. Revenue must stay with the tier the customer had when they ordered. |
| `dim_restaurant` | Type 1 | Names and cuisines rarely change, and history was not needed for these questions. |
| `dim_item` | Type 1 | Item attributes are descriptive only. |
| `dim_driver` | Type 1 | Driver data is not used in the dashboard. |

**How Type 2 works here**

* `snap_customers` is a dbt snapshot with the **check** strategy.
  The customers table has no `updated_at` column, so the timestamp strategy was not possible.
* Tracked columns: `loyalty_tier`, `city`, `state` and `zip`.
  A move also opens a new version, so regional reports stay correct.
* The snapshot reads `stg_customers`, not the raw table.
  This stops casing noise from creating fake versions.
* `int_customer_versions` turns snapshot columns into business dates.
  `effective_date`, `expiration_date` (9999-12-31 for the current row) and `is_current`.
* The first version starts at the earlier of `signup_date` and the first order date.
  Without this, 122 customers' early orders would find no matching version.
* The fact joins to the version that was valid on the order date:
  `order_date between effective_date and expiration_date`.

The snapshot holds one version per customer today, because the source has been loaded once.
The next snapshot run after any tier or address change adds a new version.
The Milestone 3 report walks through this on customer 12.

---

## 5. dbt pipeline and DAG

**Layers**

| Layer | Folder | Materialized | BigQuery dataset |
|---|---|---|---|
| Raw (Milestone 1 load) | n/a | table | `aly6600_fp` |
| Staging | `models/staging` | view | `aly6600_fp3_staging` |
| Intermediate | `models/intermediate` | view | `aly6600_fp3_intermediate` |
| Marts | `models/marts` | table | `aly6600_fp3_marts` |
| Snapshot | `snapshots` | table | `aly6600_fp3_snapshots` |

The custom `generate_schema_name` macro gives each layer its own clearly named dataset.

**Models (15 models plus 1 snapshot)**

| Layer | Models | Job |
|---|---|---|
| Staging | `stg_orders`, `stg_customers`, `stg_restaurants`, `stg_menu_items`, `stg_drivers` | One per source. Fix casing, cast types, pad ZIP codes. No rows removed. |
| Snapshot | `snap_customers` | Keeps customer history (Type 2) |
| Intermediate | `int_order_lines` | Numbers lines, splits tips, nets discounts, flags quantity 99 |
| | `int_customer_versions` | Turns the snapshot into effective and expiration dates |
| | `int_restaurant_profile` | Splits brand and location, flags duplicates |
| Marts | `fct_order_line` and 6 dimensions | The star schema |

**DAG**

```mermaid
flowchart LR
    subgraph raw[aly6600_fp]
        o[orders]
        c[customers]
        r[restaurants]
        m[menu_items]
        d[drivers]
    end
    o --> stg_orders
    c --> stg_customers
    r --> stg_restaurants
    m --> stg_menu_items
    d --> stg_drivers
    stg_customers --> snap_customers
    snap_customers --> int_customer_versions
    stg_orders --> int_customer_versions
    stg_orders --> int_order_lines
    stg_restaurants --> int_restaurant_profile
    int_customer_versions --> dim_customer
    int_restaurant_profile --> dim_restaurant
    stg_menu_items --> dim_item
    stg_drivers --> dim_driver
    int_order_lines --> dim_date
    int_order_lines --> dim_order_profile
    int_order_lines --> fct_order_line
    dim_customer --> fct_order_line
    dim_restaurant --> fct_order_line
    dim_item --> fct_order_line
    dim_driver --> fct_order_line
    dim_order_profile --> fct_order_line
```

Run `dbt docs generate` and `dbt docs serve` to see the same graph in the browser.

**Run order**

The snapshot reads `stg_customers`, and `dim_customer` reads the snapshot.
So staging runs first, then the snapshot, then everything else.

```bash
dbt run --select staging
dbt snapshot
dbt run
dbt test
```

---

## 6. Testing strategy

The project has **38 tests**, and all 38 pass.
Generic tests guard structure. Singular tests guard business rules that would break revenue silently.

**Generic tests (34)**

| Test | Count | What it protects |
|---|---|---|
| `unique` | 9 | Every surrogate key and `customer_id` in staging |
| `not_null` | 14 | Keys and the allocated tip |
| `relationships` | 6 | Every fact foreign key finds its dimension row |
| `accepted_values` | 5 | Order status, payment method, item category, loyalty tier (staging and mart) |

**Singular business-rule tests (4)**

| Test | Rule | Why it matters |
|---|---|---|
| `assert_fact_row_count_matches_source` | The fact keeps every exported line, no more, no fewer | The Type 2 date join could drop or duplicate lines with no error |
| `assert_one_current_customer_version` | Each customer has exactly one current version and no overlaps | An overlap would double revenue by tier |
| `assert_tip_allocation_reconciles` | Allocated tips add back to each order's tip | If the raw repeated tip leaked, tips would be about 1.9 times too high |
| `assert_line_amount_equals_price_times_quantity` | `line_amount` = `unit_price` x `quantity` | Revenue and commission are both built on `line_amount` |

Every singular test returns the rows that break its rule. Zero rows means pass.

---

## 7. Dashboard

**Link:** [MetroEats Revenue Health Dashboard](https://public.tableau.com/app/profile/darpan.radadiya/viz/MetroEatsRevenueHealthDashboard/MetroEatsDashboard)

**Tool:** Tableau Public (free edition of Tableau).

**How it connects to the star schema**

Tableau Public cannot connect to BigQuery directly.
So the fact table and five dimensions were exported from `aly6600_fp3_marts` as CSV files.
The queries are in [`dashboard/export_star_schema.sql`](dashboard/export_star_schema.sql).
In Tableau, the six files are related on their surrogate keys, rebuilding the same star.
`dim_driver` is left out because no view uses it.

Every view reads the marts. No view reads the raw tables.

**Views**

| View | Business question | Built from | What it shows |
|---|---|---|---|
| KPI strip | How big is the business? | `fct_order_line` | Net revenue $81,223, 2,275 orders, average order $35.70, commission $12,534 |
| Q1 line chart | Is revenue growing month to month? | fact + `dim_date` | Revenue is flat at about $5,500 to $7,200 a month |
| Q2 bar chart | Which cuisines earn MetroEats the most commission? | fact + `dim_restaurant` | Thai, Ramen and Sushi lead. Bar shade shows net revenue. |
| Q3 bar chart | Do loyalty members spend more per order? | fact + `dim_customer` | Bronze $34.29, Silver $36.81, Gold $35.88 |

**Filters**

| Filter | Built on | Default |
|---|---|---|
| Restaurant city | `dim_restaurant.city` | All cities |
| Order status | `dim_order_profile.order_status` | Delivered only |
| Quantity-99 lines | `fct_order_line.is_quantity_outlier` | Excluded (False) |
| Month | `dim_date.full_date` | January 2024 to January 2025 |

All filters apply to every view. KPI figures above use the defaults.

**Key insights**

1. **62 order lines with quantity 99 make up 48% of raw revenue** ($85,465 of $177,635).
   They create fake monthly spikes. Without them, revenue is flat.
   Switch the quantity filter to "True" or "All" to see the spikes come back.
2. **Salads earns the most revenue ($9,484) but ranks 6th in commission.**
   Its restaurants pay lower commission rates. The revenue leader is not the profit leader.
3. **Gold members do not spend more per order than Silver.**
   The spread across all three tiers is only about $2.50.
   Loyalty perks are not growing basket size.

**Average order value** is a calculated field: `SUM([Net Line Amount]) / COUNTD([Order Id])`.
It divides by distinct orders, not lines, because one order has several lines.

---

## 8. Assumptions and limitations

| Limitation | Consequence |
|---|---|
| Tableau Public uses CSV extracts, not a live BigQuery connection | The dashboard does not update on its own. After `dbt run`, the six CSV files must be exported again and the workbook republished. |
| Surrogate keys get a letter prefix in the export (for example `C` for customer) | Without it, Tableau reads 19-digit keys as decimals, rounds them and breaks the joins. The prefix exists only in the dashboard files. |
| The cause of the quantity-99 lines is unknown | They look like entry errors, but the business has not confirmed this. They are flagged, not deleted, so the decision can be reversed. |
| Commission uses today's restaurant rate | `dim_restaurant` is Type 1, so a past rate change would not show in history. Rate history is not in the source. |
| The customer snapshot holds one version per customer so far | Q3 uses the tier at order time, but no tier changes exist in this load yet. |
| The tip is split evenly across an order's lines | Line-level tip is an estimate. Order-level tip totals are exact. |
| February 2025 is a partial month (data ends February 4) | It is left out of the trend so it does not look like a drop. |
| Cancelled orders are excluded by default | They are 11.4% of orders. Use the order status filter to include them. |
| Driver `hire_date` is not trustworthy | 1,396 lines were delivered before the driver's hire date, so tenure is not analyzed. |
| Tableau Public dashboards are public | The exports leave out customer names, emails and phone numbers. |

---

## 9. Setup instructions

These steps rebuild the project from a fresh clone.

**Prerequisites**

* Python 3.10 or newer
* A Google Cloud project with BigQuery enabled
* The Google Cloud CLI (`gcloud`)
* Tableau Public (free), only for the dashboard

**1. Clone the repository**

```bash
git clone https://github.com/darpanradadiya/aly6600-metroeats-dbt.git
cd aly6600-metroeats-dbt
```

**2. Install dbt**

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install dbt-bigquery
```

The project uses dbt Core 1.10 or newer (`data_tests` with `arguments`).

**3. Sign in to Google Cloud**

```bash
gcloud auth application-default login
```

`profiles.yml` uses OAuth, so no key file or password is stored in the repository.

**4. Point the project at your BigQuery project**

If you are not using `aly6600-lab-1`, change the project name in two places:

* `profiles.yml`: the `project` line
* `models/staging/_sources.yml`: the `database` line

**5. Load the raw data**

The raw MetroEats CSV files come from the ALY6600 course and are not stored here.
Load them into a dataset called `aly6600_fp`, one table per file:

```bash
bq mk --dataset aly6600_fp
bq load --autodetect --source_format=CSV aly6600_fp.orders      orders.csv
bq load --autodetect --source_format=CSV aly6600_fp.customers   customers.csv
bq load --autodetect --source_format=CSV aly6600_fp.restaurants restaurants.csv
bq load --autodetect --source_format=CSV aly6600_fp.menu_items  menu_items.csv
bq load --autodetect --source_format=CSV aly6600_fp.drivers     drivers.csv
```

**6. Build and test**

Run these from the repository folder:

```bash
dbt debug
dbt run --select staging
dbt snapshot
dbt run
dbt test
```

Expected result: 15 models built and 38 tests passing.
If dbt cannot find the profile, add `--profiles-dir .` to each command.

**7. Rebuild the dashboard (optional)**

1. Run the six queries in `dashboard/export_star_schema.sql` in the BigQuery console.
2. Save each result as CSV with the file name shown in the query comment.
3. In Tableau Public, connect to `fct_order_line.csv` first.
4. Drag the five dimension files next to it. Tableau relates them on the matching key names.
5. Open the published workbook from the link above as a layout guide.

---

## 10. Repository structure

```
aly6600-metroeats-dbt/
├── dbt_project.yml          Project config and layer materializations
├── profiles.yml             BigQuery connection (OAuth, no secrets)
├── macros/
│   └── generate_schema_name.sql
├── models/
│   ├── staging/             5 staging views and the source definitions
│   ├── intermediate/        3 intermediate views
│   └── marts/               Fact table, 6 dimensions and their tests
├── snapshots/
│   └── snap_customers.yml   SCD Type 2 snapshot (check strategy)
├── tests/                   4 singular business-rule tests
└── dashboard/
    └── export_star_schema.sql   Queries that export the star for Tableau
```
