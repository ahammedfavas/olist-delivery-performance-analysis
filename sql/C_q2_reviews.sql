---Q2: Do late orders get worse reviews?
SELECT is_late,
       COUNT(*)   AS orders,
	   ROUND(AVG(review_score),2) AS avg_score,
	   ROUND(100.0*AVG(CASE \WHEN review_score <= 2 THEN 1
	         ELSE 0 END),2) AS low_review_pct
FROM master
WHERE is_late IS NOT NULL AND review_score IS NOT NULL
GROUP BY is_late;

-- Q2 Finding: Late orders average 2.27 stars vs 4.29 for on-time orders.
-- 62.4% of late orders get a 1–2 star review vs 9.3% of on-time (about 7x more likely).
-- Strong link between lateness and poor reviews; significance tested in Python.