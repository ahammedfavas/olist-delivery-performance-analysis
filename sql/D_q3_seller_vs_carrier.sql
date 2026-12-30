---Are delays caused by sellers (late handover) or by carriers (slow transit)?
-- Q3a: Among late orders, how many had a late seller handover?
SELECT CASE WHEN seller_late THEN 'seller late'
            WHEN NOT seller_late THEN 'seller on time(carrier delay)'
			ELSE 'unknown' END AS delay_source,
			COUNT(*) AS late_orders,
	   ROUND(100.0* COUNT(*)/SUM(COUNT(*)) OVER(),1) AS share_pct
FROM master
WHERE is_late
GROUP BY seller_late;
-- Q3a Finding: 72.2% of late orders (4,720 of 6,535) had an on-time seller handover,
-- so the delay happened in delivery (carrier, or a promised date that was too tight).
-- 27.8% (1,814) started with a late seller handover.

--- Q3b: Late rate when the seller was late vs on time

SELECT seller_late,
       CASE WHEN seller_late THEN 'seller late'
       WHEN NOT seller_late THEN 'seller on time(carrier delay)'
	   ELSE 'unknown' END AS delay_source,
	   COUNT(*) AS orders,
       ROUND(100.0 * AVG(is_late::int),1) AS late_pct
FROM master
WHERE is_late IS NOT NULL AND seller_late IS NOT NULL
GROUP BY seller_late;
-- Q3 Finding: 72.2% of late orders had an on-time seller handover, so most delays happen
-- in delivery (carrier, or a promised date that was too tight). But a late seller handover
-- makes a late delivery about 4x more likely (20.8% vs 5.4%). 
SELECT is_late,
       ROUND(AVG(carrier_days)::numeric, 1) as avg_carrier_days
FROM master
WHERE seller_late = FALSE AND carrier_days IS NOT NULL
GROUP BY is_late;

-- Q3 Finding: 72.2% of late orders had an on-time seller handover, so most delays happen in delivery.
-- In those cases, late orders spent 31.1 days with the carrier vs 7.6 for on-time orders (about 4x),
-- pointing to slow carriers rather than tight promised dates.
-- A late seller handover also makes a late delivery about 4x more likely (20.8% vs 5.4%).


