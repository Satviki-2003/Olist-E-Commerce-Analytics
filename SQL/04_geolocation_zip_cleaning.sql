DROP TABLE IF EXISTS geo_work;

# Creating a new table with an index
CREATE TABLE geo_work (
  zip VARCHAR(5) NOT NULL,
  lat DECIMAL(10,6) NOT NULL,
  lng DECIMAL(10,6) NOT NULL,
  city VARCHAR(100) NOT NULL,
  st CHAR(2) NOT NULL,
  INDEX idx_zip (zip)
);

# Inserting data into table in batches
INSERT INTO geo_work SELECT TRIM(geolocation_zip_code_prefix), CAST(geolocation_lat AS DECIMAL(10,6)),
  CAST(geolocation_lng AS DECIMAL(10,6)), TRIM(geolocation_city), TRIM(geolocation_state)
FROM stg_geolocation WHERE geolocation_zip_code_prefix < '20000';

INSERT INTO geo_work SELECT TRIM(geolocation_zip_code_prefix), CAST(geolocation_lat AS DECIMAL(10,6)),
  CAST(geolocation_lng AS DECIMAL(10,6)), TRIM(geolocation_city), TRIM(geolocation_state)
FROM stg_geolocation WHERE geolocation_zip_code_prefix >= '20000' and geolocation_zip_code_prefix <'40000';

INSERT INTO geo_work SELECT TRIM(geolocation_zip_code_prefix), CAST(geolocation_lat AS DECIMAL(10,6)),
  CAST(geolocation_lng AS DECIMAL(10,6)), TRIM(geolocation_city), TRIM(geolocation_state)
FROM stg_geolocation WHERE geolocation_zip_code_prefix >= '40000' and geolocation_zip_code_prefix <'60000';

INSERT INTO geo_work SELECT TRIM(geolocation_zip_code_prefix), CAST(geolocation_lat AS DECIMAL(10,6)),
  CAST(geolocation_lng AS DECIMAL(10,6)), TRIM(geolocation_city), TRIM(geolocation_state)
FROM stg_geolocation WHERE geolocation_zip_code_prefix >= '60000' and geolocation_zip_code_prefix <'80000';

INSERT INTO geo_work SELECT TRIM(geolocation_zip_code_prefix), CAST(geolocation_lat AS DECIMAL(10,6)),
  CAST(geolocation_lng AS DECIMAL(10,6)), TRIM(geolocation_city), TRIM(geolocation_state)
FROM stg_geolocation WHERE geolocation_zip_code_prefix >= '80000';

# Checking for locations outside brazil
SELECT COUNT(*) FROM geo_work
WHERE lat NOT BETWEEN -34 AND 6 OR lng NOT BETWEEN -74 AND -34; -- 42

# Checking whether the bad coordinates are used by a customer
SELECT DISTINCT b.zip,
       EXISTS (SELECT 1 FROM customers c WHERE c.customer_zip_code_prefix = b.zip) AS used_by_customers
FROM geo_work b
WHERE (b.lat NOT BETWEEN -34 AND 6 OR b.lng NOT BETWEEN -74 AND -34)
  AND NOT EXISTS (
        SELECT 1 FROM geo_work g
        WHERE g.zip = b.zip
          AND g.lat BETWEEN -34 AND 6 AND g.lng BETWEEN -74 AND -34); 

# Check for duplicates
SELECT SUM(copies - 1) AS dupes
FROM (SELECT COUNT(*) AS copies FROM geo_work
      WHERE zip < '20000'
      GROUP BY zip, lat, lng, city, st) t; -- 129644

SELECT SUM(copies - 1) AS dupes
FROM (SELECT COUNT(*) AS copies FROM geo_work
      WHERE zip >= '20000' AND zip < '40000'
      GROUP BY zip, lat, lng, city, st) t; -- 73756

SELECT SUM(copies - 1) AS dupes
FROM (SELECT COUNT(*) AS copies FROM geo_work
      WHERE zip >= '40000' AND zip < '60000'
      GROUP BY zip, lat, lng, city, st) t; -- 15631

SELECT SUM(copies - 1) AS dupes
FROM (SELECT COUNT(*) AS copies FROM geo_work
      WHERE zip >= '60000' AND zip < '80000'
      GROUP BY zip, lat, lng, city, st) t; -- 24328

SELECT SUM(copies - 1) AS dupes
FROM (SELECT COUNT(*) AS copies FROM geo_work
      WHERE zip >= '80000'
      GROUP BY zip, lat, lng, city, st) t; -- 36513

# Creating a table geo_clean to remove duplicates
DROP TABLE IF EXISTS geo_clean;

CREATE TABLE geo_clean (
  zip VARCHAR(5) NOT NULL,
  lat DECIMAL(10,6) NOT NULL,
  lng DECIMAL(10,6) NOT NULL,
  city VARCHAR(100) NOT NULL,
  st CHAR(2) NOT NULL,
  INDEX idx_zip (zip)
);

# Inserting values in table
INSERT INTO geo_clean
SELECT DISTINCT zip, lat, lng, city, st
FROM geo_work
WHERE zip < '20000';

INSERT INTO geo_clean
SELECT DISTINCT zip, lat, lng, city, st
FROM geo_work
WHERE zip >= '20000' and zip <'40000';

INSERT INTO geo_clean
SELECT DISTINCT zip, lat, lng, city, st
FROM geo_work
WHERE zip >= '40000' and zip <'60000';

INSERT INTO geo_clean
SELECT DISTINCT zip, lat, lng, city, st
FROM geo_work
WHERE zip >= '60000' and zip <'80000';

INSERT INTO geo_clean
SELECT DISTINCT zip, lat, lng, city, st
FROM geo_work
WHERE zip >= '80000';

SELECT COUNT(*) FROM geo_clean;   -- 720291

# Final Clean table (Drop bad coordinates & average latitudes and longitudes)
DROP TABLE IF EXISTS geolocation_zip;

CREATE TABLE geolocation_zip (
  zip_code_prefix VARCHAR(5) PRIMARY KEY,
  avg_lat DECIMAL(10,6) NOT NULL,
  avg_lng DECIMAL(10,6) NOT NULL,
  city VARCHAR(100) NOT NULL,
  state CHAR(2) NOT NULL,
  n_points INT NOT NULL
);

# Adding records
INSERT INTO geolocation_zip
WITH valid AS (
  SELECT * FROM geo_clean
  WHERE lat BETWEEN -34 AND 6 AND lng BETWEEN -74 AND -34
),
agg AS (
  SELECT zip, AVG(lat) AS avg_lat, AVG(lng) AS avg_lng, COUNT(*) AS n
  FROM valid GROUP BY zip
),
city_rank AS (
  SELECT zip, city, st,
         ROW_NUMBER() OVER (PARTITION BY zip ORDER BY COUNT(*) DESC, city) AS rn
  FROM valid GROUP BY zip, city, st
)
SELECT a.zip, a.avg_lat, a.avg_lng, c.city, c.st, a.n
FROM agg a JOIN city_rank c ON c.zip = a.zip AND c.rn = 1;

SELECT (SELECT COUNT(*) FROM geo_work) - (SELECT COUNT(*) FROM geo_clean) AS exact_duplicates_removed; -- 284588

# Dropping intermedaite tables
DROP TABLE IF EXISTS geo_work;
DROP TABLE IF EXISTS geo_clean;

