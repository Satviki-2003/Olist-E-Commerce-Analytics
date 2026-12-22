drop table category_translation;

# Checking for unique values in product_category_name
SELECT product_category_name, COUNT(*)
FROM stg_category_translation
GROUP BY product_category_name HAVING COUNT(*) > 1;

# Checking for extra spaces
SELECT COUNT(*) FROM stg_category_translation
WHERE product_category_name != TRIM(product_category_name)
   OR product_category_name_english != TRIM(product_category_name_english);

# Checking for missing categories from stg_category_translation
SELECT DISTINCT p.product_category_name
FROM stg_products p
LEFT JOIN stg_category_translation t
  ON t.product_category_name = p.product_category_name
WHERE t.product_category_name IS NULL
  AND p.product_category_name <> '';
  
# Creating a new clean table
create table category_translation 
	(product_category_name varchar(100) primary key,
	product_category_name_english varchar(50) not null);

# Populating the new table
INSERT INTO category_translation
SELECT TRIM(product_category_name), TRIM(product_category_name_english)
FROM stg_category_translation;

# Adding the missing products manually
INSERT INTO category_translation VALUES
  ('pc_gamer', 'pc_gaming'),
  ('portateis_cozinha_e_preparadores_de_alimentos', 'kitchen_appliances_and_food_preparation_tools');
  
# Checking count of products
select count(*) from category_translation;

select * from category_translation;
