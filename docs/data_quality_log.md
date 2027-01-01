# Data quality log

Profiling of 11 tables (Olist e-commerce + marketing funnel) in `python/01_extract_profile.ipynb`; cleaning, features, validation and save in `python/02_transform.ipynb`.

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

## Rule 3: Data types

- 10 date columns across 5 tables are stored as text and must be converted.
- Prices, zip codes and IDs are already the right type.

| Table | Column(s) | Current type | Should be | Action |
| --- | --- | --- | --- | --- |
| orders | order_purchase_timestamp, order_approved_at, order_delivered_carrier_date, order_delivered_customer_date, order_estimated_delivery_date | str | datetime64 | Convert with `pd.to_datetime` |
| items | shipping_limit_date | str | datetime64 | Convert with `pd.to_datetime` |
| reviews | review_creation_date, review_answer_timestamp | str | datetime64 | Convert with `pd.to_datetime` |
| leads | first_contact_date | str | datetime64 | Convert with `pd.to_datetime` |
| deals | won_date | str | datetime64 | Convert with `pd.to_datetime` |
| items, payments, deals | price, freight_value, payment_value, declared_monthly_revenue | float64 | float64 | Correct (money has decimals) |
| customers, sellers, geolocation | zip_code_prefix | str | str | Correct (keeps leading zeros) |
| products | photos_qty, name/description length, weight, size | float64 | float64 | Correct (float because of blanks) |
| deals | has_company, has_gtin | object | bool | No action: columns will be dropped |

**Why it matters:** delivery time and lateness need date maths, which only works on datetime columns.

## Rule 4: Blanks and why

- sellers, customers, items, payments, geolocation and translations have no blanks.
- Orders date blanks were checked against order_status: only a few affect delivered orders (our scope).

| Table | Column | Blanks | % | Why | Decision |
| --- | --- | --- | --- | --- | --- |
| orders | order_approved_at | 160 | 0.2% | Canceled 141, created 5, delivered 14 | Keep blank; approval time not used |
| orders | order_delivered_carrier_date | 1,783 | 1.8% | Mostly not delivered; 2 delivered | Keep blank; 2 delivered excluded from seller vs carrier split (Q3) |
| orders | order_delivered_customer_date | 2,965 | 3.0% | Mostly not delivered; 8 delivered | Keep blank; 8 delivered excluded from lateness (Q1, Q2) |
| reviews | review_comment_title | 87,656 | 88.3% | Title is optional | Keep blank (valid answer) |
| reviews | review_comment_message | 58,247 | 58.7% | Comment is optional | Keep blank; add `has_comment` flag |
| products | category, name length, description length, photos | 610 | 1.9% | Product info not filled in | Category: fill "unknown"; others keep blank |
| products | weight, length, height, width | 2 | 0.01% | Dimensions not recorded | Keep blank |
| leads | origin | 60 | 0.8% | Lead source not recorded | Fill "unknown" |
| deals | has_company, has_gtin, average_stock, declared_product_catalog_size | 773–779 | ~92% | Optional form fields, mostly skipped | Drop columns |
| deals | lead_behaviour_profile | 177 | 21.0% | Not assessed for some leads | Fill "unknown" |
| deals | business_type, lead_type, business_segment | 10 / 6 / 1 | ≤1.2% | Not recorded | Fill "unknown" |

**Rules used:** never fill dates or numbers with 0 (blank = unknown; pandas skips NaN in calculations). Keep rows and exclude them only from the calculations that need the missing value.

## Rule 5: Ranges and outliers

**Check:** Are number values possible, and are there extreme values?
**Result:** Most values are valid. High outliers are real (expensive products, big orders), so they are kept and the median is used instead of the mean. Only impossible values are fixed.

| Table | What we found | Action |
|---|---|---|
| items | Price is strongly right-skewed (median 75, mean 121). 383 items (0.3%) have freight 0, likely seller free shipping, mostly from 4 sellers. | Keep; use median |
| products | 4 products weigh 0 g (impossible). | Set to blank in Stage 3 |
| payments | 2 payments have 0 instalments (impossible). 9 payments of 0 are mostly vouchers. | Set the 2 to blank; keep the rest |
| reviews | All scores are 1 to 5. Most are 5 (median 5, mean 4.1). | Keep; compare median and % of 1–2 stars |
| deals | Seller revenue is self-declared and mostly 0. | Not used in Q1–Q5 |
| geolocation | 42 of 1,000,163 rows (0.004%) are outside Brazil. | Remove in Stage 3 |

## Rule 6: Categories

**Check:** Are the category columns used in Q1–Q5 clean (no odd values, spelling or case differences)?
**Result:** All clean. No fixes needed except the 2 untranslated categories.

| Column | What we found | Action |
|---|---|---|
| order_status | 8 valid values; 96,478 delivered (97%) | Keep; analyse delivered only |
| customer_state | 27 valid codes (26 states + DF) | No action |
| seller_state | 23 valid codes (sellers are not in every state) | No action |
| product_category_name | 73 categories; 2 have no English translation | Fill translation in Stage 3 |

## Rule 7: Column names

**Check:** Are column names clear, consistent and spelled correctly?
**Result:** All 11 tables use snake_case names (lowercase with underscores, no spaces), the common standard in Python and SQL. 2 typos in products: product_name_lenght and product_description_lenght. **Action:** rename to "...length" in Stage 3.


## Stage 3: Cleaning applied

| # | Table | Fix | Result |
|---|---|---|---|
| 1 | orders | 5 date columns → datetime | Blanks unchanged (160 / 1,783 / 2,965) |
| 2 | items | shipping_limit_date → datetime | Done |
| 3 | reviews | 2 date columns → datetime | Done |
| 4 | products | Renamed 2 "lenght" columns → "length" | Done |
| 5 | products | Weight 0 g → blank | 4 products; 6 blanks in total |
| 6 | products | Blank category → "unknown" | 610 products |
| 7 | translations | Added pc_gamer, portateis_cozinha_e_preparadores_de_alimentos, unknown | 71 → 74 rows |
| 8 | products | Join English category names | Done in the Combine step |
| 9 | payments | Instalments 0 → blank | 2 rows |
| 10 | geolocation | Removed rows outside Brazil | 42 rows |
| 11 | geolocation | Removed exact duplicate rows (lookup table, no information lost) | 261,822 rows; 738,299 left |

All other used tables: 0 exact duplicates.

## Stage 3: Date checks

**Time coverage:** Orders run from 4 Sep 2016 to 17 Oct 2018. Sep–Dec 2016 and Sep–Oct 2018 are incomplete (very few orders; Nov 2016 has none).
**Decision:** The Q1 monthly trend uses only the 20 full months, Jan 2017 – Aug 2018 (filtered, not deleted). All orders stay for Q2–Q5.

**Date order** (purchase → approved → carrier → delivered):

| Check | Orders | Decision |
|---|---|---|
| Approved before purchase | 0 | No action |
| Carrier date before approval | 1,359 (~1.4%) | Kept: no analysis uses approval → carrier time |
| Delivered before carrier date | 23 | Rows kept for Q1–Q2; carrier_days set to blank (NaN) in Features so Q3 is not distorted |

## Stage 3: Features created

| Column | Table | How | For |
|---|---|---|---|
| is_late | orders | delivery day > estimated date (dates only, time removed); blank if not delivered | Q1, Q2, Q4 |
| delivery_days | orders | delivered − purchase, in days | Q1 |
| days_late | orders | delivery day − estimated date, in days (negative = early) | Q1, Q2 |
| purchase_month | orders | first day of the purchase month | Q1 |
| in_full_months | orders | True for Jan 2017 – Aug 2018 (349 orders False) | Q1 |
| carrier_days | orders | delivered − carrier pickup, in days; 23 negative values set to blank | Q3 |
| freight_share | items | freight_value ÷ price | Q5 |
| seller_late | built in SQL (needs items + orders) | carrier pickup > shipping limit date | Q3 |

**Note:** order_estimated_delivery_date has no time (all 00:00), so is_late and days_late compare calendar dates only.

## Stage 3: Validate

| Check | Result |
|---|---|
| Unique keys in lookup tables (orders, customers, products, sellers, translations) | 0 duplicates in all 5: safe to join in SQL |
| Fact tables (items, payments, reviews) | order_id repeats by design. Reviews: 551 extra rows from orders with 2+ reviews; only the latest review per order is kept in SQL |
| Row counts after cleaning | Unchanged for all tables (translations: 3 rows added on purpose, 71 → 74) |


## Change log
| Date | Change | Reason |
|---|---|---|
| 26 Dec 2026 | Added Q6–Q7 and Brazilian holiday data | Date checks showed a strong order peak in Nov 2017 (Black Friday), so peak periods and holidays may affect lateness |


## Stage 3: Enrich (holidays, added for Q6–Q7)

| Check | Result |
|---|---|
| Source | Python `holidays` library: 27 national public holidays 2016–2018 (9 per year) |
| Carnival | Not in the default list ("optional" holiday); 6 Carnival days (Mon–Tue) added as Brazil's biggest break |
| Final table | 33 dates, 2016-01-01 to 2018-12-25; 0 blanks, 0 duplicate dates (safe to join) |
| Cleaning | None needed |

## Stage 3: Save

9 tables saved to data/processed/: orders, items, payments, reviews, products, translations, customers, sellers, holidays.
Not saved (not used in Q1–Q7): geolocation, marketing funnel (leads, deals).
Joins (master and order_items views) are done in SQL.

## Stage 4: Load (python/03_load.ipynb)

| Check | Result |
|---|---|
| Target | PostgreSQL 18.6, database olist_db; connection details read from .env (not in GitHub) |
| Method | pandas `to_sql` with `if_exists="replace"` (safe to re-run); dates re-parsed on read, is_late as boolean |
| Row counts (Python vs PostgreSQL) | All 9 match: orders 99,441 · items 112,650 · payments 103,886 · reviews 99,224 · products 32,951 · translations 74 · customers 99,441 · sellers 3,095 · holidays 33 |

# Stage 5: SQL views and validation (sql/01_build_views.sql)

| View | Grain | Check | Result |
|---|---|---|---|
| order_items_summary | 1 row per order (from items) | rows = unique orders | 98,666 = 98,666 |
| order_reviews_latest | 1 row per order (latest review, ROW_NUMBER) | rows = unique orders | 98,673 = 98,673 (551 older reviews dropped) |
| master | 1 row per order (orders + customers + both summaries, LEFT JOIN on orders) | rows = unique orders = orders table | 99,441 = 99,441 |
| master: expected gaps | | blanks after LEFT JOIN | no state 0 · no items 775 · no review 768 |
| master: seller_late | carrier handover after shipping_limit_date | TRUE / FALSE / blank | 8,849 / 88,808 / 1,784 (blank = no carrier date or no items) |
| order_items | 1 row per item (items + products + translations + sellers + master, LEFT JOIN on items) | rows = items table; blank categories | 112,650 = 112,650; 0 blank categories (filled during Python cleaning) |

Payments not used: no question (Q1–Q7) needs it.

## Stage 6: Analysis checks (sql/)

| Question | Filters / definition | Sense check | Result |
|---|---|---|---|
| Q1 late rate & monthly trend | Delivered orders only (is_late not blank); late = delivered on a later calendar day than promised; monthly trend uses full months only (Jan 2017 – Aug 2018) | delivered orders = 99,441 − 2,965 blanks; 20 months; all late % between 0 and 100 | 96,476 delivered, 6,535 late (6.8%); monthly 1.2%–19.0% |
| Q2 reviews: late vs on-time | Delivered orders with a review (is_late and review_score not blank); latest review per order; low review = 1–2 stars | 89,448 + 6,382 = 95,830 = 96,476 delivered − 646 without a review; scores between 1 and 5 | On-time: avg 4.29, 9.3% low · Late: avg 2.27, 62.4% low |
| Q3 seller vs carrier delay | Seller late = handed to carrier after shipping_limit_date; (a) late orders split by seller_late; (b) delivered orders with known seller_late | (a) 1 + 4,720 + 1,814 = 6,535 late orders (matches Q1); (b) 87,762 + 8,713 = 96,475 = 96,476 − 1 unknown | (a) 72.2% of late orders had an on-time seller, 27.8% a late seller · (b) late rate 5.4% when seller on time vs 20.8% when seller late |
| Q3c carrier check (slow carrier vs tight promise) | Orders with on-time seller handover and known carrier_days; average carrier_days, late vs on-time; ROUND needs AVG(...)::numeric because carrier_days is double precision | carrier_days confirmed as double precision; averages are positive day counts | On-time 7.6 days vs late 31.1 days in delivery (about 4x), pointing to slow carriers rather than tight promised dates |
| Q4 sellers, states, categories | Delivered only; states from master (≥100 orders); categories and sellers from order_items (≥100 items, counted per item); seller_late_pct = % of items handed over late | 24 states, 54 categories, 236 sellers kept; category avg 6.2%, SD 1.7; late_pct and seller_late_pct differ | States vary most (2.8%–21.4%, North-East worst: AL 21.4%); RJ is high rate (12.1%) and high volume (1,495 late) · categories similar (mostly 4.5–7.9%; audio 11.6% highest) · worst seller a49928bc 21.2% late with 55.8% late handover |
| Q5 freight share | order_items, all items (freight charged at purchase, no is_late filter); freight share = SUM(freight) ÷ SUM(price), not AVG of item shares; groups with ≥100 items | 2,251,910 ÷ 13,591,644 = 16.6%; 54 categories, 24 states kept; avg_price = SUM(price) ÷ items | Overall 16.6% · categories: christmas_supplies 36.7% (avg R$58) highest, computers 4.4% (avg R$1,098) lowest; cheap or bulky items pay the highest share · states: MA 26.3%, RO 24.7%, AM 24.5% highest; RO and AM pay high freight but have low late rates (2.9%, 2.8%) |
| Q6 holidays in delivery window | holiday_in_window added to master with EXISTS: a public holiday falls between purchase date and promised date (both ends included); delivered orders only | flag covers all 99,441 orders (43,430 TRUE / 56,011 FALSE, no blanks); 54,507 + 41,969 = 96,476 delivered; 3,682 + 2,853 = 6,535 late (matches Q1) | Late rate 6.8% with a holiday vs 6.8% without: no clear link between holidays in the window and lateness |
| Q7 Black Friday week | Delivered orders by purchase date: Black Friday week (24–30 Nov 2017), Nov 2017 before BF (1–23 Nov), all other orders; labelled with CASE in the query (no view change); orders_per_day = orders ÷ COUNT(DISTINCT purchase date) | 3,356 + 3,932 + 89,188 = 96,476 delivered; 589 + 315 + 5,631 = 6,535 late (matches Q1); Nov 2017 = 7,288 orders, 904 late = 12.4% (matches Q1 monthly); days 7 / 23 / 582 | Late rate 17.6% in BF week vs 8.0% earlier in Nov and 6.3% for all other orders; BF week 479 orders/day vs 171 earlier in Nov and 153 on other days, pointing to the order surge overloading delivery |

## Stage 7: Hypothesis test (python/04_analysis.ipynb)

| Question | Data / method | Sense check | Result |
|---|---|---|---|
| Q2 significance: late vs on-time reviews | master read with pd.read_sql (delivered orders with a review); H0 = same review scores, H1 = late orders lower (one-sided); Mann–Whitney U chosen because review scores are skewed 1–5 ratings (profiling used the median); alpha 0.05 | 89,448 on-time + 6,382 late = 95,830, matches Q2 SQL | Median review 1 (late) vs 5 (on-time); mean 2.27 vs 4.29; p < 0.001, so H0 rejected: late orders get significantly lower reviews, pointing to late delivery as a likely key driver of customer dissatisfaction |

## Stage 8: Power BI (powerbi/olist_delivery_dashboard.pbix)

### Data model

| Step | Decision | Check |
|---|---|---|
| Connect | Import master and order_items views from PostgreSQL | master 99,441 rows · order_items 112,650 rows (both match SQL) |
| Date column | purchase_date (date only) created from order_purchase_timestamp, to link to the calendar | Delivered orders by month add up to 96,476 |
| Calendar | Dynamic calendar built in Power Query from the first and last purchase dates, covering full years 2016–2018 | Months sort in date order using Month Year Sort |
| Relationships | Calendar → master → order_items, one-to-many, single direction | Each month shows its own order count |

### DAX measures checked against SQL

| Measure | Definition | Result |
|---|---|---|
| Delivered Orders | Orders where is_late is not blank | 96,476 (matches Q1) |
| Late Orders / Late % | is_late = TRUE ÷ Delivered Orders | 6,535 / 6.8% (matches Q1) |
| Avg Review | Delivered orders only; 4.09 if undelivered orders are included | 4.16 (consistent with Q2) |
| Seller Late Share | Late orders with a late seller handover ÷ Late Orders | 27.8% (matches Q3) |
| Freight % | SUM(freight) ÷ SUM(price), all items | 16.6% (matches Q5) |
| Item Late % | Late items ÷ delivered items; categories with ≥100 delivered items | audio 11.6% highest (matches Q4) |
| Category Freight % | Freight % for categories with ≥100 items | christmas_supplies 36.7% highest (matches Q5) |

### Report pages

| Page | Filters | Check |
|---|---|---|
| Overview | Monthly trend uses full months only (Jan 2017 – Aug 2018); Sep 2016 had 1 delivered order, which showed a misleading 100% | Nov 2017 = 12.4% (matches Q1) |
| Drivers | States with ≥100 delivered orders; top 5 categories | 24 states, AL 21.4% highest (matches Q4) |

Note: category is in order_items and cannot filter master (single direction), so category charts use item-level measures, not Late %.