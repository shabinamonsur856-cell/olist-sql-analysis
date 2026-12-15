-- 04_customer_retention.sql
-- Do customers come back? Uses customer_unique_id (the real person):
-- customer_id changes with every order, so counting it would hide repeat buyers.

-- name: repeat_purchase_rate
WITH customer_orders AS (
    SELECT c.customer_unique_id,
           COUNT(DISTINCT o.order_id) AS orders
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT COUNT(*)                                        AS customers,
       SUM(CASE WHEN orders > 1 THEN 1 ELSE 0 END)     AS repeat_customers,
       ROUND(100.0 * SUM(CASE WHEN orders > 1 THEN 1 ELSE 0 END) / COUNT(*), 2) AS repeat_rate_pct,
       MAX(orders)                                     AS most_orders_by_one_customer
FROM customer_orders;

-- name: revenue_by_customer_type
-- How much revenue comes from one-time vs repeat customers?
WITH order_value AS (
    SELECT order_id, SUM(price + freight_value) AS value
    FROM order_items GROUP BY order_id
),
cust AS (
    SELECT c.customer_unique_id,
           COUNT(DISTINCT o.order_id) AS orders,
           SUM(v.value)               AS revenue
    FROM orders o
    JOIN customers c   ON c.customer_id = o.customer_id
    JOIN order_value v ON v.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT CASE WHEN orders = 1 THEN 'one-time' ELSE 'repeat' END AS customer_type,
       COUNT(*)                     AS customers,
       ROUND(SUM(revenue), 0)        AS revenue_brl,
       ROUND(100.0 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 1) AS pct_of_revenue,
       ROUND(SUM(revenue) / COUNT(*), 2) AS revenue_per_customer_brl
FROM cust
GROUP BY customer_type;

-- name: days_to_second_order
-- For repeat customers: how long until they came back?
WITH ranked AS (
    SELECT c.customer_unique_id,
           o.order_purchase_timestamp AS ts,
           ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id
                              ORDER BY o.order_purchase_timestamp) AS n
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
),
gaps AS (
    SELECT julianday(b.ts) - julianday(a.ts) AS days
    FROM ranked a
    JOIN ranked b ON b.customer_unique_id = a.customer_unique_id AND a.n = 1 AND b.n = 2
)
SELECT CASE WHEN days < 1   THEN 'a same-day second order'
            WHEN days <= 30 THEN '1-30 days'
            WHEN days <= 90 THEN '31-90 days'
            WHEN days <= 180 THEN '91-180 days'
            ELSE 'over 180 days' END AS time_to_second_order,
       COUNT(*) AS customers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct
FROM gaps
GROUP BY time_to_second_order
ORDER BY MIN(days);

-- name: cohort_retention
-- Of customers whose FIRST order was in each quarter, what share ordered again
-- within 90 days and within 180 days? Cohorts stop at Q1 2018 so every customer
-- has had at least 180 days of possible follow-up before the data ends (Aug 2018).
WITH firsts AS (
    SELECT c.customer_unique_id,
           MIN(o.order_purchase_timestamp) AS first_ts
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),
next_order AS (
    SELECT f.customer_unique_id,
           f.first_ts,
           MIN(o.order_purchase_timestamp) AS second_ts
    FROM firsts f
    JOIN customers c ON c.customer_unique_id = f.customer_unique_id
    LEFT JOIN orders o ON o.customer_id = c.customer_id
                      AND o.order_status = 'delivered'
                      AND o.order_purchase_timestamp > f.first_ts
    GROUP BY f.customer_unique_id, f.first_ts
)
SELECT substr(first_ts, 1, 4) || '-Q' ||
       ((CAST(substr(first_ts, 6, 2) AS INTEGER) + 2) / 3) AS first_order_quarter,
       COUNT(*) AS new_customers,
       ROUND(100.0 * SUM(CASE WHEN julianday(second_ts) - julianday(first_ts) <= 90  THEN 1 ELSE 0 END) / COUNT(*), 2) AS returned_within_90d_pct,
       ROUND(100.0 * SUM(CASE WHEN julianday(second_ts) - julianday(first_ts) <= 180 THEN 1 ELSE 0 END) / COUNT(*), 2) AS returned_within_180d_pct
FROM next_order
WHERE first_ts >= '2017-01-01' AND first_ts < '2018-04-01'
GROUP BY first_order_quarter
ORDER BY first_order_quarter;
