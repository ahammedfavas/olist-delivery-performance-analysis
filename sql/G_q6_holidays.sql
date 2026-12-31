---Are orders more likely to arrive late when a Brazilian public holiday falls inside the delivery window 
---(between purchase and the promised date)?
SELECT * FROM holidays;

SELECT holiday_in_window,
       COUNT(*) AS orders,
	   ROUND(100.0*COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS share_pct
FROM master
GROUP BY holiday_in_window;

-- Context: 43,430 of 99,441 orders (43.7%) have at least one public holiday between
-- purchase and the promised delivery date. Holidays are common because promised
-- windows are often 3–4 weeks long.

---are they more often late?
SELECT CASE WHEN holiday_in_window THEN 'holiday in window'
            WHEN NOT holiday_in_window THEN 'no holiday'
			END AS holiday_Window,
       COUNT(*) AS orders, 
       SUM(is_late::int) AS late_orders, 
       ROUND(100.0 * AVG(is_late::int), 1) AS late_pct
FROM master
WHERE is_late IS NOT NULL
GROUP BY holiday_in_window;

-- Q6 Finding: Orders with a public holiday between purchase and the promised date were late
-- at the same rate as orders without one (6.8% vs 6.8%; 41,969 vs 54,507 delivered orders).
-- Holidays in the delivery window show no clear link to late delivery, so they are unlikely
-- to explain the late spikes in Nov 2017 and Feb–Mar 2018 (see Q1).