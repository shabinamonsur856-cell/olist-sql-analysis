-- 03_categories.sql
-- Which product categories drive revenue, and how concentrated is it?

-- name: category_revenue
WITH item_sales AS (
    SELECT COALESCE(t.product_category_name_english,
                    p.product_category_name, 'unknown') AS category,
           oi.order_id,
           oi.price
    FROM order_items oi
    JOIN orders o   ON o.order_id = oi.order_id
    LEFT JOIN products p ON p.product_id = oi.product_id
    LEFT JOIN category_translation t ON t.product_category_name = p.product_category_name
    WHERE o.order_status = 'delivered'
),
by_category AS (
    SELECT category,
           COUNT(DISTINCT order_id) AS orders,
           COUNT(*)                 AS items_sold,
           ROUND(SUM(price), 0)     AS revenue_brl,
           ROUND(AVG(price), 2)     AS avg_item_price_brl
    FROM item_sales
    GROUP BY category
)
SELECT RANK() OVER (ORDER BY revenue_brl DESC) AS rank,
       category,
       orders,
       items_sold,
       revenue_brl,
       avg_item_price_brl,
       ROUND(100.0 * revenue_brl / SUM(revenue_brl) OVER (), 2) AS pct_of_revenue,
       -- Running total of share: shows how few categories make most of the money.
       ROUND(100.0 * SUM(revenue_brl) OVER (ORDER BY revenue_brl DESC
                     ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
             / SUM(revenue_brl) OVER (), 1) AS cumulative_pct
FROM by_category
ORDER BY revenue_brl DESC;

-- name: category_concentration
-- How many categories make up 80% of item revenue?
WITH cat AS (
    SELECT COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category,
           SUM(oi.price) AS revenue
    FROM order_items oi
    JOIN orders o ON o.order_id = oi.order_id
    LEFT JOIN products p ON p.product_id = oi.product_id
    LEFT JOIN category_translation t ON t.product_category_name = p.product_category_name
    WHERE o.order_status = 'delivered'
    GROUP BY category
),
ranked AS (
    SELECT category,
           SUM(revenue) OVER (ORDER BY revenue DESC
                              ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
             / SUM(revenue) OVER () AS cum_share
    FROM cat
)
SELECT (SELECT COUNT(*) FROM cat) AS total_categories,
       (SELECT COUNT(*) FROM ranked WHERE cum_share < 0.8) + 1 AS categories_for_80pct_revenue;
