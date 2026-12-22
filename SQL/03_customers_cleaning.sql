DROP TABLE IF EXISTS customers;

# Create clean table
create table customers(
	customer_id varchar(50) primary key,
    customer_unique_id varchar(50) not null,
    customer_zip_code_prefix varchar(5) not null,
    customer_city varchar(100) not null,
    customer_state varchar(2) not null
);

# Insert values
insert into customers 
SELECT TRIM(customer_id), TRIM(customer_unique_id), TRIM(customer_zip_code_prefix),
       TRIM(customer_city), TRIM(customer_state)
from stg_customers;

# Adding index
ALTER TABLE customers ADD INDEX idx_unique_id (customer_unique_id);

-- Validation
SELECT COUNT(*) FROM customers;                              -- expect 99,441

SELECT COUNT(DISTINCT customer_unique_id) FROM customers;    -- ~96,096 (repeat customers exist)

SELECT customer_state, COUNT(*) FROM customers GROUP BY customer_state;

SELECT COUNT(*) FROM stg_orders o
LEFT JOIN customers c ON c.customer_id = o.customer_id
WHERE c.customer_id IS NULL;                                 -- expect 0 orphans
