# Foreign key of orders table points to customers
ALTER TABLE orders
  ADD CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id) REFERENCES customers (customer_id);

# Foreign key of order_items table points to orders,products,sellers
ALTER TABLE order_items
  ADD CONSTRAINT fk_items_order   FOREIGN KEY (order_id)   REFERENCES orders (order_id),
  ADD CONSTRAINT fk_items_product FOREIGN KEY (product_id) REFERENCES products (product_id),
  ADD CONSTRAINT fk_items_seller  FOREIGN KEY (seller_id)  REFERENCES sellers (seller_id);

# Foreign key of order_payments table points to orders
ALTER TABLE order_payments
  ADD CONSTRAINT fk_payments_order FOREIGN KEY (order_id) REFERENCES orders (order_id);

# Foreign key of order_reviews table points to orders
ALTER TABLE order_reviews
  ADD CONSTRAINT fk_reviews_order FOREIGN KEY (order_id) REFERENCES orders (order_id);

# Foreign key of products table points to category_translation
ALTER TABLE products
  ADD CONSTRAINT fk_products_category FOREIGN KEY (product_category_name)
  REFERENCES category_translation (product_category_name);

# Validating data
SELECT 'orders', (SELECT COUNT(*) FROM orders), (SELECT COUNT(*) FROM stg_orders) UNION ALL
SELECT 'customers', (SELECT COUNT(*) FROM customers), (SELECT COUNT(*) FROM stg_customers) UNION ALL
SELECT 'order_items', (SELECT COUNT(*) FROM order_items), (SELECT COUNT(*) FROM stg_order_items) UNION ALL
SELECT 'order_payments', (SELECT COUNT(*) FROM order_payments), (SELECT COUNT(*) FROM stg_order_payments) UNION ALL
SELECT 'order_reviews', (SELECT COUNT(*) FROM order_reviews), (SELECT COUNT(*) FROM stg_order_reviews) UNION ALL
SELECT 'products', (SELECT COUNT(*) FROM products), (SELECT COUNT(*) FROM stg_products) UNION ALL
SELECT 'sellers', (SELECT COUNT(*) FROM sellers), (SELECT COUNT(*) FROM stg_sellers);

-- Item revenue: direct vs after joining to orders 
SELECT SUM(price) FROM order_items;
SELECT SUM(i.price) FROM order_items i JOIN orders o ON o.order_id = i.order_id;

-- Joining items and payments together inflates totals
SELECT SUM(i.price)
FROM order_items i JOIN order_payments p ON p.order_id = i.order_id;   -- larger than the first number
