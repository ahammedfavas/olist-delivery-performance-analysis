-- =====================================================
-- 01_build_views.sql
-- Builds the views used for Q1–Q7, with checks.
-- Run top to bottom (each view uses the ones above it).
-- =====================================================
-- =====================================================
-- 0. Grain check: rows vs unique orders per table
-- orders = 1 row per order; items, payments, reviews repeat
-- order_id -> summarise them before joining (avoid fan-out)
-- =====================================================
SELECT COUNT(*) AS total_rows,
COUNT(DISTINCT order_id) AS unique_orders FROM items;
SELECT COUNT(*) AS total_rows,
COUNT(DISTINCT order_id) AS unique_orders FROM orders;
SELECT COUNT(*) AS total_rows,
COUNT(DISTINCT order_id) AS unique_orders FROM payments;
SELECT COUNT(*) AS total_rows,
COUNT(DISTINCT order_id) AS unique_orders FROM reviews;
-- =====================================================
-- 1. order_items_summary (1 row per order)
-- items, price, freight and latest seller deadline per order
-- Check: rows = unique orders = 98,666
-- =====================================================
DROP VIEW IF EXISTS order_items_summary;
CREATE OR REPLACE VIEW order_items_summary AS
         SELECT order_id, SUM(price) AS total_price,
		 SUM(freight_value) AS total_freight,
		 COUNT(*) AS n_items,
		 MAX(shipping_limit_date) AS  shipping_limit_date
FROM items
GROUP BY order_id;
-- =====================================================
-- 2. order_reviews_latest (1 row per order)
-- keeps the latest review per order (ROW_NUMBER)
-- Check: rows = unique orders = 98,673 (551 older reviews dropped)
-- =====================================================
DROP VIEW IF EXISTS order_reviews_latest;
CREATE OR REPLACE VIEW order_reviews_latest AS 
WITH ranked AS(SELECT order_id, review_score, 
ROW_NUMBER() OVER(
PARTITION BY order_id ORDER BY review_creation_date DESC
) AS rn FROM reviews)
SELECT order_id, review_score FROM ranked
WHERE rn=1;
-- =====================================================
-- 3. master (1 row per order)
-- orders + customer state + item summary + latest review
-- + seller_late (handed to carrier after the deadline)
-- Checks: 99,441 rows; blanks: state 0, items 775, review 768
-- =====================================================
DROP VIEW IF EXISTS master;
CREATE OR REPLACE VIEW master AS SELECT o.*, c.customer_state, 
    s.n_items, s.total_price, s.total_freight,
    s.shipping_limit_date, r.review_score,
	o.order_delivered_carrier_date>s.shipping_limit_date AS seller_late
FROM orders o
LEFT JOIN customers c ON o.customer_id = c.customer_id
LEFT JOIN order_items_summary s 
ON o.order_id = s.order_id
LEFT JOIN order_reviews_latest r ON o.order_id = r.order_id ;
--- check
SELECT COUNT(*), COUNT(DISTINCT order_id) FROM master;
SELECT COUNT(*) - COUNT(customer_state) AS no_state,
       COUNT(*) - COUNT(total_price)    AS no_items,
	   COUNT(*) - COUNT(review_score) AS no_review
FROM master;

SELECT seller_late, COUNT(*)
FROM master
GROUP BY seller_late;
-- =====================================================
-- 4. order_items (1 row per item)
-- items + category (English) + seller state + order facts
-- Check: rows = 112,650 (same as items)
-- =====================================================
DROP VIEW IF EXISTS order_items;
CREATE OR REPLACE VIEW order_items AS
SELECT i.order_id, i.product_id,i.seller_id,i.price,
	   i.freight_value,i.freight_share,
	   t.product_category_name_english AS
	   category,
	   s.seller_state,
	   m.is_late,m.days_late, m.seller_late,
	   m.customer_state, m.in_full_months
FROM items i 
LEFT JOIN products p ON i.product_id = p.product_id
LEFT JOIN translations t ON p.product_category_name = t.product_category_name
LEFT JOIN sellers s ON i.seller_id = s.seller_id
LEFT JOIN master m ON i.order_id = m.order_id;
---check---
SELECT COUNT(*), COUNT(*) - COUNT(category) AS no_category FROM order_items;
--    holiday_in_window: a public holiday falls between purchase and promised date (Q6)
CREATE or REPLACE VIEW master AS
SELECT  o.*, c.customer_state, s.n_items, s.total_price, s.total_freight,
       s.shipping_limit_date, r.review_score,
       o.order_delivered_carrier_date > s.shipping_limit_date AS seller_late,
	   EXISTS(SELECT 1 FROM holidays h
	          WHERE h.date::date BETWEEN o.order_purchase_timestamp::date
			        AND o.order_estimated_delivery_date::date) AS holiday_in_window
FROM orders o
LEFT JOIN customers c ON o.customer_id = c.customer_id
LEFt JOIN order_items_summary s ON o.order_id = s.order_id
LEFT JOIN order_reviews_latest r ON o.order_id = r.order_id;

SELECT holiday_in_window, COUNT(*) FROM master GROUP BY holiday_in_window;