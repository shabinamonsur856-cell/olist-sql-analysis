-- 06_delivery_and_reviews.sql
-- Does late delivery hurt customer satisfaction? Uses delivered orders with a
-- delivery date. Where an order has several reviews, their scores are averaged
-- first so the order is counted once.

-- name: late_vs_on_time
WITH order_review AS (
    SELECT order_id, AVG(review_score) AS score
    FROM order_reviews GROUP BY order_id
),
deliveries AS (
    SELECT o.order_id,
           julianday(o.order_delivered_customer_date)
             - julianday(o.order_estimated_delivery_date) AS days_vs_estimate,
           r.score
    FROM orders o
    JOIN order_review r ON r.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
)
SELECT CASE WHEN days_vs_estimate > 0 THEN 'late' ELSE 'on time or early' END AS delivery,
       COUNT(*)                     AS orders,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_orders,
       ROUND(AVG(score), 2)          AS avg_review_score,
       ROUND(100.0 * SUM(CASE WHEN score <= 2 THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_1_or_2_star
FROM deliveries
GROUP BY delivery
ORDER BY delivery;

-- name: review_by_days_late
-- The later the order, the worse the review?
WITH order_review AS (
    SELECT order_id, AVG(review_score) AS score
    FROM order_reviews GROUP BY order_id
),
deliveries AS (
    SELECT julianday(o.order_delivered_customer_date)
             - julianday(o.order_estimated_delivery_date) AS d,
           r.score
    FROM orders o
    JOIN order_review r ON r.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
)
SELECT CASE WHEN d <= -7 THEN '1. 7+ days early'
            WHEN d <= 0  THEN '2. 0-7 days early'
            WHEN d <= 3  THEN '3. 1-3 days late'
            WHEN d <= 7  THEN '4. 4-7 days late'
            WHEN d <= 14 THEN '5. 8-14 days late'
            ELSE              '6. over 14 days late' END AS delivery_band,
       COUNT(*)              AS orders,
       ROUND(AVG(score), 2)  AS avg_review_score,
       ROUND(100.0 * SUM(CASE WHEN score <= 2 THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_1_or_2_star
FROM deliveries
GROUP BY delivery_band
ORDER BY delivery_band;

-- name: late_delivery_trend
-- Share of orders delivered late, by month of purchase.
SELECT substr(order_purchase_timestamp, 1, 7) AS month,
       COUNT(*) AS delivered_orders,
       ROUND(100.0 * SUM(CASE WHEN order_delivered_customer_date > order_estimated_delivery_date
                              THEN 1 ELSE 0 END) / COUNT(*), 1) AS pct_late
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
  AND order_purchase_timestamp >= '2017-01-01'
  AND order_purchase_timestamp <  '2018-09-01'
GROUP BY month
ORDER BY month;
