-- Rows vs distinct (order_id, order_item_id) pairs: both should be 112,650
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT order_id, order_item_id) AS distinct_pairs
FROM stg_order_items;

# Creating a clean table
DROP TABLE IF EXISTS order_items;

CREATE TABLE order_items (
  order_id VARCHAR(50) NOT NULL,
  order_item_id INT NOT NULL,
  product_id VARCHAR(50) NOT NULL,
  seller_id VARCHAR(50) NOT NULL,
  shipping_limit_ts DATETIME,
  price DECIMAL(10,2) NOT NULL,
  freight_value DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (order_id, order_item_id),
  INDEX idx_product (product_id),
  INDEX idx_seller (seller_id)
);

# Inserting into table
INSERT INTO order_items
SELECT TRIM(order_id),
       CAST(order_item_id AS UNSIGNED),
       TRIM(product_id),
       TRIM(seller_id),
       STR_TO_DATE(NULLIF(shipping_limit_date, ''), '%Y-%m-%d %H:%i:%s'),
       CAST(price AS DECIMAL(10,2)),
       CAST(freight_value AS DECIMAL(10,2))
FROM stg_order_items;

SELECT COUNT(*) FROM order_items;                                  -- 112,650

select * from order_items;
