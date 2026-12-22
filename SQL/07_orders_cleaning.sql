# Checking uniqueness of order_id
SELECT COUNT(*), COUNT(DISTINCT order_id) FROM stg_orders;   -- both 99,441

# Checking for nulls
SELECT SUM(order_id = ''), SUM(customer_id = ''), SUM(order_status = ''),
       SUM(order_purchase_timestamp = ''),
       SUM(order_approved_at = ''),
       SUM(order_delivered_carrier_date = ''),
       SUM(order_delivered_customer_date = ''),
       SUM(order_estimated_delivery_date = '')
FROM stg_orders;

# Why dates are missing?
SELECT order_status,
       COUNT(*) AS n,
       SUM(order_approved_at = '') AS no_approved,
       SUM(order_delivered_carrier_date = '') AS no_carrier,
       SUM(order_delivered_customer_date = '') AS no_delivered
FROM stg_orders
GROUP BY order_status
ORDER BY n DESC;

# Checking for casting failures
SELECT COUNT(*) FROM stg_orders
WHERE order_purchase_timestamp != ''
  AND STR_TO_DATE(order_purchase_timestamp, '%Y-%m-%d %H:%i:%s') IS NULL;
  
# Checking the order of dates
SELECT
  SUM(STR_TO_DATE(order_approved_at,'%Y-%m-%d %H:%i:%s') < STR_TO_DATE(order_purchase_timestamp,'%Y-%m-%d %H:%i:%s')) AS approved_before_purchase,
  SUM(STR_TO_DATE(order_delivered_carrier_date,'%Y-%m-%d %H:%i:%s') < STR_TO_DATE(order_purchase_timestamp,'%Y-%m-%d %H:%i:%s')) AS carrier_before_purchase,
  SUM(STR_TO_DATE(order_delivered_customer_date,'%Y-%m-%d %H:%i:%s') < STR_TO_DATE(order_purchase_timestamp,'%Y-%m-%d %H:%i:%s')) AS delivered_before_purchase,
  SUM(STR_TO_DATE(order_delivered_customer_date,'%Y-%m-%d %H:%i:%s') < STR_TO_DATE(order_delivered_carrier_date,'%Y-%m-%d %H:%i:%s')) AS delivered_before_carrier
FROM stg_orders;

# Checking for orphans
SELECT COUNT(*)
FROM stg_orders o
LEFT JOIN customers c ON c.customer_id = o.customer_id
WHERE c.customer_id IS NULL;   -- expect 0

# Orders without items
SELECT o.order_status, COUNT(*)
FROM stg_orders o
LEFT JOIN order_items i ON i.order_id = o.order_id
WHERE i.order_id IS NULL
GROUP BY o.order_status;

# Creating a clean table
DROP TABLE IF EXISTS orders;

CREATE TABLE orders (
  order_id VARCHAR(50) PRIMARY KEY,
  customer_id VARCHAR(50) NOT NULL,
  order_status VARCHAR(20) NOT NULL,
  order_purchase_ts DATETIME NOT NULL,
  order_approved_ts DATETIME NULL,
  order_delivered_carrier_ts DATETIME NULL,
  order_delivered_customer_ts DATETIME NULL,
  order_estimated_delivery_ts DATETIME NULL,
  INDEX idx_customer (customer_id),
  INDEX idx_status (order_status),
  INDEX idx_purchase (order_purchase_ts)
);

# Insert values
INSERT INTO orders
SELECT TRIM(order_id), TRIM(customer_id), TRIM(order_status),
       STR_TO_DATE(NULLIF(TRIM(order_purchase_timestamp), ''), '%Y-%m-%d %H:%i:%s'),
       STR_TO_DATE(NULLIF(TRIM(order_approved_at), ''), '%Y-%m-%d %H:%i:%s'),
       STR_TO_DATE(NULLIF(TRIM(order_delivered_carrier_date), ''), '%Y-%m-%d %H:%i:%s'),
       STR_TO_DATE(NULLIF(TRIM(order_delivered_customer_date), ''), '%Y-%m-%d %H:%i:%s'),
       STR_TO_DATE(NULLIF(TRIM(order_estimated_delivery_date), ''), '%Y-%m-%d %H:%i:%s')
FROM stg_orders;

SELECT COUNT(*) FROM orders;                                      -- 99,441
SELECT order_status, COUNT(*) FROM orders GROUP BY order_status;  -- same counts as above
SELECT COUNT(*) FROM orders WHERE order_delivered_customer_ts IS NULL;   -- 1107+625-6+609+314+301+5+2+8 = sum of the blanks above
