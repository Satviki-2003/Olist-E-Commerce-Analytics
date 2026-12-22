# Checking for uniqueness
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT order_id, payment_sequential) AS distinct_pairs
FROM stg_order_payments;   -- both should be 103,886

# Creating clean table
DROP TABLE IF EXISTS order_payments;

CREATE TABLE order_payments (
  order_id VARCHAR(50) NOT NULL,
  payment_sequential INT NOT NULL,
  payment_type VARCHAR(20) NOT NULL,
  payment_installments INT NOT NULL,
  payment_value DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (order_id, payment_sequential),
  INDEX idx_payment_type (payment_type)
);

INSERT INTO order_payments
SELECT TRIM(order_id),
       CAST(payment_sequential AS UNSIGNED),
       TRIM(payment_type),
       CAST(payment_installments AS UNSIGNED),
       CAST(payment_value AS DECIMAL(10,2))
FROM stg_order_payments;

# Sanity Checks
SELECT COUNT(*) FROM order_payments;                       -- 103,886

SELECT SUM(payment_value) FROM order_payments;
SELECT SUM(CAST(payment_value AS DECIMAL(14,2))) FROM stg_order_payments;   -- should match

SELECT payment_type, COUNT(*), SUM(payment_value) FROM order_payments GROUP BY payment_type;

SELECT MIN(payment_value), MAX(payment_value), MAX(payment_installments) FROM order_payments;
