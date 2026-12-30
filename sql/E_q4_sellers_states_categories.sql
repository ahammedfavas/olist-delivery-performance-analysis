---Which sellers, states and product categories cause the most delays?
---customer_state
SELECT customer_state,
       COUNT(*) AS orders,
	   SUM(is_late::int) AS late_orders,
	   ROUND(100.0*AVG(is_late::int),1) AS late_pct
FROM master
WHERE is_late IS NOT NULL
GROUP BY customer_state
HAVING COUNT(*)>=100
ORDER BY late_pct DESC;
-- Q4a Finding: Late rates are highest in North-East states (AL 21.4%, MA 17.4%, SE 15.2%)
-- and lowest in AM (2.8%), among 24 states with 100+ orders. By volume, SP (1,820) and
-- RJ (1,495) have the most late orders. RJ combines a high rate (12.1%) with high volume, so it is
-- the biggest improvement opportunity. SP's rate is below average (4.5%). Q3 showed most delays
-- happen after handover to the carrier, so the high North-East rates point to long-distance
-- delivery (hypothesis).
---category
SELECT category,
       COUNT(*) AS ord_items,
	   SUM(is_late::int) AS late_items,
	   ROUND(100.0*AVG(is_late::int),1) AS late_pct
FROM order_items  
WHERE is_late IS NOT NULL
GROUP BY category
HAVING COUNT(*)>=100;


WITH CAT AS 
      (SELECT category,
       COUNT(*) AS items,
	   SUM(is_late::int) AS late_items,
	   ROUND(100.0*AVG(is_late::int),1) AS late_pct
FROM order_items  
WHERE is_late IS NOT NULL
GROUP BY category
HAVING COUNT(*)>=100)

SELECT
       ROUND(AVG(late_pct), 1)    AS avg_late_pct,
       ROUND(STDDEV(late_pct), 1) AS sd_late_pct
FROM cat ;

SELECT items, late_pct
FROM cat WHERE late_pct BETWEEN 4.5 AND 7.9;
-- Q4b Finding: Category is a weak driver of lateness. Across 54 categories (100+ items each),
-- the average late rate is 6.2% (SD 1.7), and most fall between 4.5% and 7.9%.
-- Only audio (11.6%) and christmas_supplies (10.0%) are unusually high (above avg + 2 SD = 9.6%).
-- By volume, bed_bath_table (770), health_beauty (717) and furniture_decor (574) have the most
-- late items, mainly because they sell the most. Counts are per item, not per order

--sellers

SELECT LEFT(seller_id,8) AS sellers,
       COUNT(*) AS items,
	   SUM(is_late::int) AS late_items,
	   ROUND(100.0*AVG(is_late::int),1) AS late_pct,
	   ROUND(100.0*AVG(seller_late::int),1) AS seller_late_pct
FROM order_items
WHERE is_late IS NOT NULL
GROUP BY seller_id
HAVING COUNT(*)>=100
ORDER BY seller_late_pct DESC;
       
-- Q4c Finding: Among 236 sellers (100+ items each), the worst late rates are about 3x the average
-- (a49928bc 21.2%, 06a2c3af 19.4%). Both also hand over late often (55.8% and 31.6% of items vs
-- about 9% overall), pointing to seller-side problems. 06a2c3af has the most late items (78), so it
-- is the priority seller. A late handover does not always mean a late delivery: f4aba7.. hands
-- over late on 45.2% of items but only 6.1% arrive late.

-- Q4 Overall: Where the customer lives matters most. State late rates range from 2.8% to 21.4%,
-- with North-East states worst, while categories are similar (mostly 4.5–7.9%).
-- RJ is the biggest opportunity (high rate and high volume). A small group of sellers has
-- 3x the average late rate, and some of them also hand over late, so they need direct follow-up.





