# Data quality log

Profiling of 11 tables (Olist e-commerce + marketing funnel) in `python/01_etl_cleaning.ipynb`.
Each finding shows the evidence, the reason and the planned action for Stage 3 (Clean).

## Table sizes (starting counts)

| Table | Rows | Columns |
| --- | --- | --- |
| orders | 99,441 | 8 |
| items | 112,650 | 7 |
| payments | 103,886 | 5 |
| reviews | 99,224 | 7 |
| customers | 99,441 | 5 |
| sellers | 3,095 | 4 |
| products | 32,951 | 9 |
| geolocation | 1,000,163 | 5 |
| translations | 71 | 2 |
| leads | 8,000 | 4 |
| deals | 842 | 14 |

## Rule 1: Grain (what does one row represent?)

- `orders`: 1 row = 1 order (99,441 rows, 99,441 order_ids). Main table.
- sellers, products, translations, leads and deals are clean: 1 row per key.
- 5 tables have more rows than unique keys:

| Table | Rows | Unique key | Each row is | Why | Action |
| --- | --- | --- | --- | --- | --- |
| items | 112,650 | 98,666 order_id | one product in an order | Orders can contain several products | Group by order_id: count items, sum price and freight |
| payments | 103,886 | 99,440 order_id | one payment method | Orders can be paid with several methods | Group by order_id: sum payment value |
| customers | 99,441 | 96,096 customer_unique_id | one order's buyer record | Each order gets a new customer_id | Use customer_unique_id for repeat customers |
| reviews | 99,224 | 98,410 review_id | one review linked to one order | Some reviews cover several orders; some orders have 2 reviews | Keep 1 review per order (latest) |
| geolocation | 1,000,163 | 19,015 zip codes | one GPS point | A zip is an area with many points, plus exact duplicates | 1 location per zip (median lat/lng) |

**Why it matters:** joining without grouping first would duplicate orders and overcount revenue.

## Rule 2: Keys across tables (do the tables agree?)

- 3 links are complete: orders → customers, items → products, items → sellers.
- 7 links have gaps:

| Check | Missing | Why | Action |
| --- | --- | --- | --- |
| orders → items | 775 | Unavailable (603), canceled (164), in progress (8). None delivered | Out of scope, no action |
| orders → payments | 1 | 1 delivered order has no payment record | Keep for delivery analysis; payment value blank |
| orders → reviews | 768 | 646 delivered + 122 not delivered; no review left | Keep; exclude from review analysis (Q2) only; never fill with 0 |
| products → translations | 623 | 610 blank categories + 13 in 2 untranslated categories: portateis_cozinha_e_preparadores_de_alimentos (10), pc_gamer (3) | Fill blanks "unknown"; add 2 English names |
| customers → geolocation | 278 | Zip not in geolocation file (0.3%) | No lat/lng; maps only |
| sellers → geolocation | 7 | Zip not in geolocation file | No lat/lng; maps only |
| deals → sellers | 462 | Only 380 of 842 deals match; likely sellers with no sales in the orders period | Use 380 matched; report match rate |

**Why it matters:** missing matches would silently drop or blank rows. Use left joins from orders and check row counts after each join.

## Rules 3 to 7

To be completed.