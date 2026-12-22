# Checking for uniqueness of product_id
SELECT COUNT(*), COUNT(DISTINCT product_id) FROM stg_products;   -- both 32,951

# Checking for nulls
SELECT SUM(product_category_name = '')          AS no_category,
       SUM(product_name_lenght = '')            AS no_name_len,
       SUM(product_description_lenght = '')     AS no_desc_len,
       SUM(product_photos_qty = '')             AS no_photos,
       SUM(product_weight_g = '')               AS no_weight,
       SUM(product_length_cm = '')              AS no_length,
       SUM(product_height_cm = '')              AS no_height,
       SUM(product_width_cm = '')               AS no_width
FROM stg_products;
-- no category,no name length, no description length, no photos: 610
-- no dims: 2

# Checking reasons for no product_category_name : They have no category,no name length,no description length and no photos qty
select * from stg_products
where product_category_name = '';

# Cheking reasons for no dimensions
select * from stg_products
where product_weight_g = '';

# Checking for casting errors
SELECT COUNT(*) FROM stg_products
WHERE (product_photos_qty <> '' AND product_photos_qty NOT REGEXP '^[0-9]+$')
   OR (product_weight_g <> '' AND product_weight_g NOT REGEXP '^[0-9]+$')
   OR (product_length_cm <> '' AND product_length_cm NOT REGEXP '^[0-9]+$')
   OR (product_height_cm <> '' AND product_height_cm NOT REGEXP '^[0-9]+$')
   OR (product_width_cm <> '' AND product_width_cm NOT REGEXP '^[0-9]+$')
   OR (product_name_lenght <> '' AND product_name_lenght NOT REGEXP '^[0-9]+$')
   OR (product_description_lenght <> '' AND product_description_lenght NOT REGEXP '^[0-9]+$');   -- 0

# Checking for odd values
SELECT MIN(CAST(product_weight_g AS UNSIGNED)), MAX(CAST(product_weight_g AS UNSIGNED)) FROM stg_products WHERE product_weight_g <> ''; -- min:0 and max:40425

SELECT COUNT(*) FROM stg_products WHERE product_weight_g = '0'; -- 4

SELECT MIN(CAST(product_length_cm AS UNSIGNED)), MAX(CAST(product_length_cm AS UNSIGNED)),
       MIN(CAST(product_height_cm AS UNSIGNED)), MAX(CAST(product_height_cm AS UNSIGNED)),
       MIN(CAST(product_width_cm AS UNSIGNED)),  MAX(CAST(product_width_cm AS UNSIGNED)) FROM stg_products WHERE product_length_cm <> ''; -- nothing odd

SELECT COUNT(*)
FROM stg_products p
LEFT JOIN category_translation t ON t.product_category_name = p.product_category_name
WHERE p.product_category_name <> '' AND t.product_category_name IS NULL;   -- 0

# Creating clean table
DROP TABLE IF EXISTS products;

CREATE TABLE products (
  product_id VARCHAR(50) PRIMARY KEY,
  product_category_name VARCHAR(100) NULL,
  product_name_length INT NULL,
  product_description_length INT NULL,
  product_photos_qty INT NULL,
  product_weight_g INT NULL,
  product_length_cm INT NULL,
  product_height_cm INT NULL,
  product_width_cm INT NULL,
  INDEX idx_category (product_category_name)
);

INSERT INTO products
SELECT TRIM(product_id),
       NULLIF(TRIM(product_category_name), ''),
       CAST(NULLIF(TRIM(product_name_lenght), '') AS UNSIGNED),
       CAST(NULLIF(TRIM(product_description_lenght), '') AS UNSIGNED),
       CAST(NULLIF(TRIM(product_photos_qty), '') AS UNSIGNED),
       CAST(NULLIF(TRIM(product_weight_g), '') AS UNSIGNED),
       CAST(NULLIF(TRIM(product_length_cm), '') AS UNSIGNED),
       CAST(NULLIF(TRIM(product_height_cm), '') AS UNSIGNED),
       CAST(NULLIF(TRIM(product_width_cm), '') AS UNSIGNED)
FROM stg_products;

# Validate values
SELECT COUNT(*) FROM products;                                   -- 32,951
SELECT SUM(product_category_name IS NULL), SUM(product_weight_g IS NULL), SUM(product_photos_qty IS NULL) FROM products;
-- equal as blank counts from before
SELECT MIN(product_weight_g), MAX(product_weight_g) FROM products;

SELECT COUNT(*) FROM products WHERE product_weight_g = 0;   -- 4
