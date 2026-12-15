-- 05_rfm_segmentation.sql
-- RFM segmentation: group customers by Recency (how recently they bought),
-- Frequency (how often) and Monetary value (how much they spent).
-- Recency is measured from the day after the last delivered order in the data.
-- Because almost everyone buys once, Frequency is a yes/no (1 order vs 2+),
-- and Recency and Monetary are split into 5 equal groups with NTILE(5).

-- name: rfm_segments
WITH order_value AS (
    SELECT order_id, SUM(price + freight_value) AS value
    FROM order_items GROUP BY order_id
),
cust AS (
    SELECT c.customer_unique_id,
           MAX(o.order_purchase_timestamp) AS last_ts,
           COUNT(DISTINCT o.order_id)      AS frequency,
           SUM(v.value)                    AS monetary
    FROM orders o
    JOIN customers c   ON c.customer_id = o.customer_id
    JOIN order_value v ON v.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),
scored AS (
    SELECT *,
           julianday((SELECT MAX(order_purchase_timestamp) FROM orders
                      WHERE order_status = 'delivered')) + 1
             - julianday(last_ts)                         AS recency_days,
           NTILE(5) OVER (ORDER BY last_ts ASC)            AS r_score,  -- 5 = most recent
           NTILE(5) OVER (ORDER BY monetary ASC)           AS m_score   -- 5 = highest spend
    FROM cust
),
segmented AS (
    SELECT *,
           CASE
             WHEN frequency > 1 AND r_score >= 4                 THEN '1. Loyal and active'
             WHEN frequency > 1                                  THEN '2. Repeat, gone quiet'
             WHEN r_score >= 4 AND m_score >= 4                  THEN '3. New big spenders'
             WHEN r_score >= 4                                   THEN '4. New, lower spend'
             WHEN m_score >= 4                                   THEN '5. Lapsed big spenders'
             ELSE                                                     '6. Lapsed, lower spend'
           END AS segment
    FROM scored
)
SELECT segment,
       COUNT(*)                            AS customers,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_customers,
       ROUND(SUM(monetary), 0)              AS revenue_brl,
       ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 1) AS pct_revenue,
       ROUND(AVG(monetary), 2)              AS avg_spend_brl,
       ROUND(AVG(recency_days), 0)          AS avg_days_since_last_order
FROM segmented
GROUP BY segment
ORDER BY segment;
