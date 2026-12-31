---How much of revenue goes to shipping cost, and 
   --which product categories and states have the highest share?
select ROUND(SUM(freight_value)::numeric,0) AS total_freight,
       ROUND(SUM(price)::numeric,0) AS total_price,
	   ROUND((100.0*SUM(freight_value)/SUM(price))::numeric,1) AS freight_share_pct
FROM order_items;

--part b

select customer_state,
       COUNT(*) as items,
       ROUND(SUM(freight_value)::numeric,0) AS total_freight,
       ROUND(SUM(price)::numeric,0) AS total_price,
	   ROUND((100.0*SUM(freight_value)/SUM(price))::numeric,1) AS freight_share_pct,
       ROUND(100.0 * AVG(is_late::int), 1) AS late_item_pct
FROM order_items
GROUP BY customer_state
HAVING COUNT(*) >= 100
ORDER BY freight_share_pct DESC;

--part c
select category,
       COUNT(*) as items,
       ROUND(SUM(freight_value)::numeric,0) AS total_freight,
       ROUND(SUM(price)::numeric,0) AS total_price,
	   ROUND((100.0*SUM(freight_value)/SUM(price))::numeric,1) AS freight_share_pct,
       ROUND((SUM(price)/COUNT(*))::numeric, 0) AS avg_price
FROM order_items
GROUP BY category
HAVING COUNT(*) >= 100
ORDER BY freight_share_pct ASC;

 -- Q5 Finding: Freight adds 16.6% on top of product revenue (R$2.25M freight on R$13.59M).
-- By category, the share is highest for cheap items (christmas_supplies 36.7%, avg price R$58;
-- food_drink 29.7%; electronics 29.1%) and bulky items (furniture 25–26%), and lowest for
-- expensive items (computers 4.4%, avg R$1,098). Shipping cost does not rise with price, so cheap
-- items carry the highest share.
-- By state, far states pay the most (MA 26.3%, RO 24.7%, AM 24.5%). But RO and AM have some of
-- the lowest late rates (2.9%, 2.8%), so distance explains freight cost but not lateness on its
-- own; the North-East delay problem points to local delivery routes or carriers (hypothesis).  