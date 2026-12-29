---Q1: What % of orders are late, and how does it change by month?---
SELECT COUNT(*) as delivered_orders,
       SUM(is_late::int) AS late_orders,
	   ROUND(100.0* AVG(CAST(is_late as int)),1) AS late_pct
FROM master
WHERE is_late IS NOT NULL;
-- is_late::int and CAST(is_late AS int) do the same (PostgreSQL shortcut vs standard SQL)
-- Finding: 6.8% of delivered orders (6,535 of 96,476) arrived after the promised date.
SELECT purchase_month,
       COUNT(*) as delivered_orders,
       SUM(is_late::int) AS late_orders,
	   ROUND(100.0* AVG(CAST(is_late as int)),1) AS late_pct	   
FROM master
WHERE is_late IS NOT NULL AND in_full_months
GROUP BY purchase_month
ORDER BY purchase_month;
	
-- Finding: Late rate is usually 3–6%, but spikes in Nov 2017 (12.4%, when orders rose 63%)
-- and Feb–Mar 2018 (14.1% and 19.0%). Possible link to Black Friday / holidays is tested in Q6–Q7.
WITH monthly AS(
      SELECT purchase_month,
	         COUNT(*) delivered_orders,
	         SUM(is_late::int) AS late_orders,
			 ROUND(100.0* AVG(is_late::int),1) AS late_pct
	  FROM master
	  WHERE is_late IS NOT NULL AND in_full_months
      GROUP BY purchase_month
	  ORDER BY purchase_month
	  )
SELECT purchase_month,
       delivered_orders,
	   late_pct,
	   ROUND(100.0*(delivered_orders - LAG(delivered_orders) OVER(ORDER BY purchase_month))
	   / LAG(delivered_orders) OVER(ORDER BY purchase_month)) AS orders_change_pct
FROM monthly;
-- Q1 Finding: 6.8% of delivered orders (6,535 of 96,476) arrived late.
-- The monthly late rate is usually 3–6%, but spikes in Nov 2017 (12.4%, when orders rose 63%)
-- and Feb–Mar 2018 (14.1% and 19.0%). Possible links to Black Friday / holidays are tested in Q6–Q7.-- Q1 Finding: 6.8% of delivered orders (6,535 of 96,476) arrived late.
-- The monthly late rate is usually 3–6%, but spikes in Nov 2017 (12.4%, when orders rose 63%)
-- and Feb–Mar 2018 (14.1% and 19.0%). Possible links to Black Friday / holidays are tested in Q6–Q7.
