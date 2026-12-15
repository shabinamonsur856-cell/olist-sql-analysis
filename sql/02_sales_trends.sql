-- 02_sales_trends.sql
-- How did sales grow month by month?
-- Uses delivered orders only, Jan 2017 to Aug 2018 (the months with complete data;
-- 2016 and Sep-Oct 2018 have only a handful of orders).
-- Revenue = item price + freight, in Brazilian reais (BRL).

-- name: monthly_sales
WITH delivered AS (
    SELECT o.order_id,
           substr(o.order_purchase_timestamp, 1, 7) AS month
    FROM orders o
    WHERE o.order_status = 'delivered'
      AND o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp <  '2018-09-01'
),
order_value AS (
    SELECT order_id, SUM(price + freight_value) AS value
    FROM order_items
    GROUP BY order_id
),
monthly AS (
    SELECT d.month,
           COUNT(*)              AS orders,
           ROUND(SUM(v.value), 0) AS revenue_brl,
           ROUND(AVG(v.value), 2) AS avg_order_value_brl
    FROM delivered d
    JOIN order_value v USING (order_id)
    GROUP BY d.month
)
SELECT month,
       orders,
       revenue_brl,
       avg_order_value_brl,
       -- LAG looks at the previous month's row, so we can compute growth.
       ROUND(100.0 * (revenue_brl - LAG(revenue_brl) OVER (ORDER BY month))
             / LAG(revenue_brl) OVER (ORDER BY month), 1) AS revenue_growth_pct
FROM monthly
ORDER BY month;

-- name: year_on_year
-- Like-for-like comparison: Jan-Aug 2017 vs Jan-Aug 2018.
WITH order_value AS (
    SELECT order_id, SUM(price + freight_value) AS value
    FROM order_items
    GROUP BY order_id
)
SELECT substr(o.order_purchase_timestamp, 1, 4) AS year,
       COUNT(*)               AS orders,
       ROUND(SUM(v.value), 0)  AS revenue_brl,
       ROUND(AVG(v.value), 2)  AS avg_order_value_brl
FROM orders o
JOIN order_value v USING (order_id)
WHERE o.order_status = 'delivered'
  AND substr(o.order_purchase_timestamp, 6, 2) BETWEEN '01' AND '08'
  AND substr(o.order_purchase_timestamp, 1, 4) IN ('2017', '2018')
GROUP BY year
ORDER BY year;

-- name: sales_by_weekday
-- Which days do customers buy on? (0 = Sunday in SQLite's strftime('%w'))
SELECT CASE strftime('%w', order_purchase_timestamp)
         WHEN '0' THEN 'Sun' WHEN '1' THEN 'Mon' WHEN '2' THEN 'Tue'
         WHEN '3' THEN 'Wed' WHEN '4' THEN 'Thu' WHEN '5' THEN 'Fri'
         ELSE 'Sat' END AS weekday,
       COUNT(*) AS orders,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_orders
FROM orders
WHERE order_status = 'delivered'
GROUP BY strftime('%w', order_purchase_timestamp)
ORDER BY strftime('%w', order_purchase_timestamp);
