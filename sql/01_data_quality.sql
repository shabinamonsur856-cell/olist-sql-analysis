-- 01_data_quality.sql
-- Before any analysis: can this data be trusted?
-- Checks row counts, missing values, duplicates, and whether order totals
-- reconcile between the items table and the payments table.

-- name: dq_row_counts
SELECT 'orders' AS table_name, COUNT(*) AS row_count FROM orders
UNION ALL SELECT 'order_items',    COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM order_payments
UNION ALL SELECT 'order_reviews',  COUNT(*) FROM order_reviews
UNION ALL SELECT 'customers',      COUNT(*) FROM customers
UNION ALL SELECT 'products',       COUNT(*) FROM products
UNION ALL SELECT 'sellers',        COUNT(*) FROM sellers;

-- name: dq_order_status
-- How many orders are in each status? Most analysis should use delivered orders only.
SELECT order_status,
       COUNT(*) AS orders,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_orders
FROM orders
GROUP BY order_status
ORDER BY orders DESC;

-- name: dq_missing_values
-- Missing values in the columns the analysis relies on.
SELECT 'delivered orders missing a delivery date' AS check_name,
       COUNT(*) AS problem_rows
FROM orders
WHERE order_status = 'delivered' AND order_delivered_customer_date IS NULL
UNION ALL
SELECT 'products missing a category',
       COUNT(*) FROM products WHERE product_category_name IS NULL
UNION ALL
SELECT 'categories with no English translation',
       COUNT(DISTINCT p.product_category_name)
FROM products p
LEFT JOIN category_translation t USING (product_category_name)
WHERE p.product_category_name IS NOT NULL AND t.product_category_name IS NULL
UNION ALL
SELECT 'orders with no payment record',
       COUNT(*) FROM orders o
WHERE NOT EXISTS (SELECT 1 FROM order_payments p WHERE p.order_id = o.order_id);

-- name: dq_duplicate_reviews
-- Some orders have more than one review, which would double-count them in averages.
SELECT COUNT(*) AS orders_with_multiple_reviews
FROM (SELECT order_id FROM order_reviews GROUP BY order_id HAVING COUNT(*) > 1);

-- name: dq_payment_reconciliation
-- Reconciliation: does what the customer paid match items + freight for each order?
-- A difference of 1 BRL or less is treated as rounding.
WITH item_totals AS (
    SELECT order_id, SUM(price + freight_value) AS items_total
    FROM order_items
    GROUP BY order_id
),
payment_totals AS (
    SELECT order_id, SUM(payment_value) AS paid_total
    FROM order_payments
    GROUP BY order_id
)
SELECT
    COUNT(*) AS orders_compared,
    SUM(CASE WHEN ABS(i.items_total - p.paid_total) <= 1 THEN 1 ELSE 0 END) AS orders_matching,
    ROUND(100.0 * SUM(CASE WHEN ABS(i.items_total - p.paid_total) <= 1 THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_matching,
    SUM(CASE WHEN p.paid_total - i.items_total > 1 THEN 1 ELSE 0 END) AS orders_paid_more,
    SUM(CASE WHEN i.items_total - p.paid_total > 1 THEN 1 ELSE 0 END) AS orders_paid_less
FROM item_totals i
JOIN payment_totals p USING (order_id);
