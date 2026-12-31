---Is lateness higher for orders placed during the Black Friday week (24–30 Nov 2017), when order volume peaked?
SELECT CASE
           WHEN order_purchase_timestamp::date BETWEEN '2017-11-24' AND '2017-11-30' THEN '1 Black Friday week'
           WHEN order_purchase_timestamp::date BETWEEN '2017-11-01' AND '2017-11-23' THEN '2 Nov 2017 before BF'
           ELSE '3 All other orders'
       END AS period,
	   COUNT(*) AS orders, 
       SUM(is_late::int) AS late_orders, 
       ROUND(100.0 * AVG(is_late::int), 1) AS late_pct,
	   COUNT(DISTINCT order_purchase_timestamp::date)   AS days,
       ROUND(COUNT(*)::numeric / COUNT(DISTINCT order_purchase_timestamp::date), 0)
       AS orders_per_day
       
FROM master
WHERE is_late IS NOT NULL
GROUP BY period
ORDER BY period;

-- Q7 Finding: Orders placed in Black Friday week (24–30 Nov 2017) were late 17.6% of the time,
-- vs 8.0% earlier in November and 6.3% for all other orders. Black Friday week averaged
-- 479 orders/day vs 171 earlier in November and 153 on other days, pointing to the order surge
-- overloading sellers and carriers. Holidays showed no clear link (Q6).
-- Recommendation: add carrier capacity or extend promised dates for peak weeks.