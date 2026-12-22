-- 20_analysis_queries.sql
-- Olist e-commerce analysis (MySQL 8)
--
-- Rules used in every query:
--   Sales: all orders except canceled and unavailable
--   Delivery metrics: delivered orders with a delivery date; dates compared at day level
--   Reviews: one per order (the latest)
--   Customers: counted by customer_unique_id, not customer_id
--   Customer spend (customer queries only): price + freight_value;
--     the other queries use item price only


-- ============================================================
-- 1. Monthly revenue trend (export: monthly_revenue.csv)
-- Period: Jan 2017 to Aug 2018 only (the months before and after are too thin or partial)
-- Result: 20 months; revenue about 120K (Jan 2017) to about 1.0M (Nov 2017)
-- ============================================================
WITH sales_items AS (
    SELECT i.order_id,
           i.price,
           i.freight_value,
           DATE_FORMAT(o.order_purchase_ts, '%Y-%m-01') AS month_start
    FROM order_items i
    JOIN orders o ON o.order_id = i.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
      AND o.order_purchase_ts >= '2017-01-01'
      AND o.order_purchase_ts <  '2018-09-01'
),
monthly AS (
    SELECT month_start,
           COUNT(DISTINCT order_id)    AS orders,
           SUM(price)                  AS item_revenue,
           SUM(price + freight_value)  AS revenue_with_freight
    FROM sales_items
    GROUP BY month_start
),
growth AS (
    SELECT *,
           LAG(item_revenue) OVER (ORDER BY month_start) AS prev_revenue
    FROM monthly
)
SELECT month_start,
       orders,
       ROUND(item_revenue, 2)                   AS item_revenue,
       ROUND(revenue_with_freight, 2)           AS revenue_with_freight,
       ROUND(item_revenue / orders, 2)          AS avg_order_value,
       ROUND((item_revenue - prev_revenue) / NULLIF(prev_revenue, 0) * 100, 2) AS mom_growth_pct
FROM growth
ORDER BY month_start;


-- ============================================================
-- 2. Category performance (export: category_performance.csv)
-- Products with no category are shown as 'unknown'
-- Result: top 5 categories = 39.8% of revenue; 'unknown' = 1.32%
-- ============================================================
WITH category_items AS (
    SELECT i.order_id,
           COALESCE(ct.product_category_name_english, 'unknown') AS category,
           i.price,
           i.price + i.freight_value AS revenue_with_freight
    FROM order_items i
    JOIN orders o                     ON o.order_id = i.order_id
    JOIN products p                   ON p.product_id = i.product_id
    LEFT JOIN category_translation ct ON ct.product_category_name = p.product_category_name
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
),
by_category AS (
    SELECT category,
           COUNT(DISTINCT order_id)    AS orders,
           SUM(price)                  AS item_revenue,
           SUM(revenue_with_freight)   AS revenue_with_freight
    FROM category_items
    GROUP BY category
)
SELECT RANK() OVER (ORDER BY item_revenue DESC)                  AS revenue_rank,
       category,
       orders,
       ROUND(item_revenue, 2)                                    AS item_revenue,
       ROUND(item_revenue / orders, 2)                           AS avg_revenue_per_order,
       ROUND(100 * item_revenue / SUM(item_revenue) OVER (), 2)  AS pct_of_total_revenue
FROM by_category
ORDER BY item_revenue DESC;


-- ============================================================
-- 3. Delivery performance by customer state
-- Rules: delivered orders with a delivery date only. Dates compared at day level,
-- because the estimate is stored as a date.
-- States with 500 or fewer delivered orders are excluded (their late rates are unstable):
-- AL, SE, PI, RR, TO, RN, AC, AP, RO, AM. Result: 17 states.
-- ============================================================
WITH delivered AS (
    SELECT c.customer_state,
           DATEDIFF(o.order_delivered_customer_ts, o.order_purchase_ts)           AS delivery_days,
           DATEDIFF(o.order_estimated_delivery_ts, o.order_purchase_ts)           AS estimated_days,
           DATEDIFF(o.order_delivered_customer_ts, o.order_estimated_delivery_ts) AS days_vs_estimate
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_ts IS NOT NULL
)
SELECT customer_state,
       COUNT(*)                                  AS total_orders,
       ROUND(AVG(delivery_days), 1)              AS avg_delivery_days,
       ROUND(AVG(estimated_days), 1)             AS avg_estimated_days,
       ROUND(AVG(days_vs_estimate), 1)           AS avg_days_vs_estimate,
       ROUND(100 * AVG(days_vs_estimate > 0), 2) AS late_delivery_rate_pct
FROM delivered
GROUP BY customer_state
HAVING COUNT(*) > 500
ORDER BY late_delivery_rate_pct DESC;


-- ------------------------------------------------------------
-- 3b. Overall delivery figures (all delivered orders)
-- Result: 96,470 orders, 12.5 days average, 24.4 days estimated, 6.77% late
-- ------------------------------------------------------------
SELECT COUNT(*)                                                                      AS orders,
       ROUND(AVG(DATEDIFF(order_delivered_customer_ts, order_purchase_ts)), 1)       AS avg_delivery_days,
       ROUND(AVG(DATEDIFF(order_estimated_delivery_ts, order_purchase_ts)), 1)       AS avg_estimated_days,
       ROUND(100 * AVG(DATE(order_delivered_customer_ts) > DATE(order_estimated_delivery_ts)), 2) AS late_rate_pct
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_ts IS NOT NULL;


-- ============================================================
-- 4. Do late deliveries hurt reviews? (export: reviews_vs_delivery.csv)
-- Rules: delivered orders with a delivery date; late = delivered after the estimated date
-- (day level); one review per order (the latest).
-- Result: on time 89,443 orders, avg 4.29; late 6,381 orders, avg 2.27
-- ============================================================
WITH delivered AS (
    SELECT o.order_id,
           CASE WHEN DATE(o.order_delivered_customer_ts) > DATE(o.order_estimated_delivery_ts)
                THEN 1 ELSE 0 END AS late_flag
    FROM orders o
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_ts IS NOT NULL
),
latest_review AS (
    SELECT order_id,
           review_score,
           ROW_NUMBER() OVER (PARTITION BY order_id
                              ORDER BY review_answer_ts DESC, review_id) AS rn
    FROM order_reviews
)
SELECT CASE WHEN d.late_flag = 1 THEN 'late' ELSE 'on_time' END AS delivery,
       COUNT(*)                                         AS orders,
       ROUND(AVG(r.review_score), 2)                    AS avg_review_score,
       ROUND(100 * AVG(r.review_score = 1), 2)          AS pct_1_star,
       ROUND(100 * AVG(r.review_score = 5), 2)          AS pct_5_star
FROM delivered d
JOIN latest_review r ON r.order_id = d.order_id AND r.rn = 1
GROUP BY d.late_flag
ORDER BY d.late_flag;


-- ------------------------------------------------------------
-- 4b. Coverage check: delivered orders with no review
-- Result: 646 (0.7%); the analysis above covers 95,824 of 96,470 delivered orders
-- ------------------------------------------------------------
SELECT COUNT(*) AS delivered_orders_without_review
FROM orders o
LEFT JOIN order_reviews r ON r.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_ts IS NOT NULL
  AND r.order_id IS NULL;


-- ============================================================
-- 5. Customers: repeat rate and spend
-- Customers are real people (customer_unique_id). order_revenue has one row per order,
-- so items are never counted as orders.
-- ============================================================

-- ------------------------------------------------------------
-- 5a. Repeat rate (2 or more orders)
-- Result: 94,983 customers, 2,887 with 2+ orders (3.04%)
-- ------------------------------------------------------------
WITH order_revenue AS (
    SELECT c.customer_unique_id,
           o.order_id,
           DATE(o.order_purchase_ts)    AS purchase_date,
           SUM(i.price + i.freight_value) AS revenue
    FROM customers c
    JOIN orders o      ON o.customer_id = c.customer_id
    JOIN order_items i ON i.order_id = o.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY c.customer_unique_id, o.order_id, DATE(o.order_purchase_ts)
),
customer_totals AS (
    SELECT customer_unique_id,
           COUNT(*)      AS orders,
           SUM(revenue)  AS total_spend
    FROM order_revenue
    GROUP BY customer_unique_id
)
SELECT COUNT(*)                         AS customers,
       SUM(orders >= 2)                 AS repeat_customers,
       ROUND(100 * AVG(orders >= 2), 2) AS repeat_rate_pct
FROM customer_totals;


-- ------------------------------------------------------------
-- 5b. Distribution of customers by number of orders (export: repeat_distribution.csv)
-- Result: 1 = 92,096; 2 = 2,651; 3 = 188; 4+ = 48
-- ------------------------------------------------------------
WITH order_revenue AS (
    SELECT c.customer_unique_id,
           o.order_id,
           DATE(o.order_purchase_ts)    AS purchase_date,
           SUM(i.price + i.freight_value) AS revenue
    FROM customers c
    JOIN orders o      ON o.customer_id = c.customer_id
    JOIN order_items i ON i.order_id = o.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY c.customer_unique_id, o.order_id, DATE(o.order_purchase_ts)
),
customer_totals AS (
    SELECT customer_unique_id,
           COUNT(*)      AS orders,
           SUM(revenue)  AS total_spend
    FROM order_revenue
    GROUP BY customer_unique_id
)
SELECT CASE WHEN orders >= 4 THEN '4+' ELSE CAST(orders AS CHAR) END AS orders_placed,
       COUNT(*)                                                      AS customers,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)              AS pct_of_customers
FROM customer_totals
GROUP BY orders_placed
ORDER BY orders_placed;


-- ------------------------------------------------------------
-- 5c. Customers who ordered again on a later date
-- Result: 2,064 (2.17%); the other 823 of the 2,887 placed all their orders on one day
-- ------------------------------------------------------------
WITH order_revenue AS (
    SELECT c.customer_unique_id,
           o.order_id,
           DATE(o.order_purchase_ts)    AS purchase_date,
           SUM(i.price + i.freight_value) AS revenue
    FROM customers c
    JOIN orders o      ON o.customer_id = c.customer_id
    JOIN order_items i ON i.order_id = o.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY c.customer_unique_id, o.order_id, DATE(o.order_purchase_ts)
)
SELECT COUNT(*) AS customers_with_orders_on_2_or_more_dates
FROM (
    SELECT customer_unique_id
    FROM order_revenue
    GROUP BY customer_unique_id
    HAVING COUNT(DISTINCT purchase_date) >= 2
) t;


-- ------------------------------------------------------------
-- 5d. Customer spend deciles (export: customer_deciles.csv)
-- Spend includes freight. Decile 1 = top 10% of customers by spend.
-- Result: top 10% = 38.3% of revenue, top 20% = 53.6%
-- ------------------------------------------------------------
WITH order_revenue AS (
    SELECT c.customer_unique_id,
           o.order_id,
           DATE(o.order_purchase_ts)    AS purchase_date,
           SUM(i.price + i.freight_value) AS revenue
    FROM customers c
    JOIN orders o      ON o.customer_id = c.customer_id
    JOIN order_items i ON i.order_id = o.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY c.customer_unique_id, o.order_id, DATE(o.order_purchase_ts)
),
customer_totals AS (
    SELECT customer_unique_id,
           COUNT(*)      AS orders,
           SUM(revenue)  AS total_spend
    FROM order_revenue
    GROUP BY customer_unique_id
),
customer_deciles AS (
    SELECT customer_unique_id,
           total_spend,
           NTILE(10) OVER (ORDER BY total_spend DESC) AS decile
    FROM customer_totals
)
SELECT decile,
       COUNT(*)                                                        AS customers,
       ROUND(SUM(total_spend), 2)                                      AS decile_spend,
       ROUND(AVG(total_spend), 2)                                      AS avg_spend,
       ROUND(100 * SUM(total_spend) / SUM(SUM(total_spend)) OVER (), 2) AS pct_of_revenue
FROM customer_deciles
GROUP BY decile
ORDER BY decile;


-- ============================================================
-- 6. State summary for the Tableau map (export: state_summary.csv)
-- All states, no order cutoff (filter by delivered_orders in Tableau).
-- Rules: delivered orders with a delivery date; one review per order (the latest).
-- ============================================================
WITH delivered AS (
    SELECT o.order_id,
           c.customer_state,
           DATEDIFF(o.order_delivered_customer_ts, o.order_purchase_ts) AS delivery_days,
           DATE(o.order_delivered_customer_ts) > DATE(o.order_estimated_delivery_ts) AS late_flag
    FROM orders o
    JOIN customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_ts IS NOT NULL
),
latest_review AS (
    SELECT order_id,
           review_score,
           ROW_NUMBER() OVER (PARTITION BY order_id
                              ORDER BY review_answer_ts DESC, review_id) AS rn
    FROM order_reviews
)
SELECT d.customer_state,
       'Brazil'                            AS country,
       COUNT(*)                            AS delivered_orders,
       ROUND(AVG(d.delivery_days), 1)      AS avg_delivery_days,
       ROUND(100 * AVG(d.late_flag), 2)    AS late_rate_pct,
       ROUND(AVG(r.review_score), 2)       AS avg_review_score
FROM delivered d
LEFT JOIN latest_review r ON r.order_id = d.order_id AND r.rn = 1
GROUP BY d.customer_state
ORDER BY delivered_orders DESC;
