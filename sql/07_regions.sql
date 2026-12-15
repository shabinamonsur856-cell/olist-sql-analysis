-- 07_regions.sql
-- Where are the customers, and where is delivery slowest?

-- name: state_performance
WITH order_value AS (
    SELECT order_id, SUM(price + freight_value) AS value, SUM(freight_value) AS freight
    FROM order_items GROUP BY order_id
),
base AS (
    SELECT c.customer_state AS state,
           o.order_id,
           v.value,
           v.freight,
           julianday(o.order_delivered_customer_date) - julianday(o.order_purchase_timestamp) AS delivery_days,
           CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date THEN 1 ELSE 0 END AS is_late
    FROM orders o
    JOIN customers c   ON c.customer_id = o.customer_id
    JOIN order_value v ON v.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
)
SELECT state,
       COUNT(*)                         AS orders,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_orders,
       ROUND(SUM(value), 0)              AS revenue_brl,
       ROUND(AVG(value), 2)              AS avg_order_value_brl,
       ROUND(100.0 * SUM(freight) / SUM(value), 1) AS freight_pct_of_order,
       ROUND(AVG(delivery_days), 1)      AS avg_delivery_days,
       ROUND(100.0 * AVG(is_late), 1)    AS pct_late
FROM base
GROUP BY state
ORDER BY orders DESC;
