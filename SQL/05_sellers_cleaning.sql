select * from stg_sellers;

# Checking uniqueness of seller_id
select count(distinct seller_id),count(*) from stg_sellers; -- both cnt are equal

# Checking for blanks
select count(*) from stg_sellers
where seller_id='' or seller_zip_code_prefix='' or seller_city='' or seller_state=''; -- No blanks

# Checking for spaces
select count(*) from stg_sellers
where seller_id!=trim(seller_id) or seller_zip_code_prefix!=trim(seller_zip_code_prefix) or seller_city!=trim(seller_city) or seller_state!=trim(seller_state); -- No spaces

# Checking length of seller_zip_code_prefix
select length(seller_zip_code_prefix),count(seller_zip_code_prefix) from stg_sellers
group by length(seller_zip_code_prefix); -- all are 5 

# Checking length of seller_state
select length(seller_state),count(seller_state) from stg_sellers
group by length(seller_state); -- all are 2 

# Checking count of state
select count(distinct seller_state) from stg_sellers; -- 23

# Checking for spelling mistakes
SELECT s.seller_city, g.city AS geo_city, s.seller_state, COUNT(*) AS n
FROM stg_sellers s
JOIN geolocation_zip g ON g.zip_code_prefix = s.seller_zip_code_prefix
WHERE LOWER(s.seller_city) <> LOWER(g.city)
GROUP BY s.seller_city, g.city, s.seller_state
ORDER BY n DESC;

# Checking for orphans
select count(*) FROM stg_sellers s 
LEFT JOIN order_items o 
ON s.seller_id = o.seller_id WHERE o.seller_id IS NULL;   -- 0

# Checking whether there are orphan sellers
select count(*) from stg_sellers s
left join geolocation_zip g
on s.seller_zip_code_prefix=g.zip_code_prefix
where g.zip_code_prefix is null;  -- 7

# Fixing city typos
DROP TABLE IF EXISTS seller_city_fixes;

CREATE TABLE seller_city_fixes (
  old_city VARCHAR(100) PRIMARY KEY,
  new_city VARCHAR(100) NOT NULL
);

INSERT INTO seller_city_fixes VALUES
 ('sao pauo','sao paulo'), ('sao paluo','sao paulo'), ('sao paulop','sao paulo'),
 ('sbc','sao bernardo do campo'), ('sao bernardo do capo','sao bernardo do campo'),
 ('ao bernardo do campo','sao bernardo do campo'),
 ('sando andre','santo andre'), ('garulhos','guarulhos'), ('cascavael','cascavel'),
 ('floranopolis','florianopolis'), ('mogi das cruses','mogi das cruzes'),
 ('juzeiro do norte','juazeiro do norte'), ('paincandu','paicandu'),
 ('tabao da serra','taboao da serra'),
 ('robeirao preto','ribeirao preto'), ('riberao preto','ribeirao preto'),
 ('ribeirao pretp','ribeirao preto'), ('belo horizont','belo horizonte'),
 ('portoferreira','porto ferreira'), ('balenario camboriu','balneario camboriu'),
 ('scao jose do rio pardo','sao jose do rio pardo'),
 ('sao jose dos pinhas','sao jose dos pinhais'),
 ('sao jose do rio pret','sao jose do rio preto'), ('s jose do rio preto','sao jose do rio preto'),
 ('pirituba','sao paulo'), ('gama','brasilia');
 
 # Creating a new table
 DROP TABLE IF EXISTS sellers;
 
CREATE TABLE sellers (
  seller_id VARCHAR(50) PRIMARY KEY,
  seller_zip_code_prefix VARCHAR(5) NOT NULL,
  seller_city VARCHAR(100) NOT NULL,
  seller_state CHAR(2) NOT NULL,
  INDEX idx_zip (seller_zip_code_prefix),
  INDEX idx_state (seller_state)
);

INSERT INTO sellers
WITH s1 AS (   -- cut everything after '/', ',' or '\', lowercase, collapse spaces
  SELECT TRIM(seller_id) AS seller_id,
         TRIM(seller_zip_code_prefix) AS zip,
         TRIM(seller_state) AS st,
         REGEXP_REPLACE(
           TRIM(LOWER(SUBSTRING_INDEX(SUBSTRING_INDEX(SUBSTRING_INDEX(seller_city, '/', 1), ',', 1), '\\', 1))),
           ' +', ' ') AS city1
  FROM stg_sellers
),
s2 AS (        -- drop a trailing state code such as ' sp' or '-pr'
  SELECT seller_id, zip, st,
         TRIM(REGEXP_REPLACE(city1, CONCAT('[ -]+', LOWER(st), '$'), '')) AS city2
  FROM s1
)
SELECT s.seller_id, s.zip,
       CASE WHEN s.city2 IN ('sp','centro','parana','minas gerais','bahia','santa catarina','04482255')
                 OR s.city2 LIKE '%@%'
            THEN COALESCE(g.city, 'unknown')     -- not a city: use the prefix's city
            ELSE COALESCE(f.new_city, s.city2)
       END,
       s.st
FROM s2 s
LEFT JOIN geolocation_zip g ON g.zip_code_prefix = s.zip
LEFT JOIN seller_city_fixes f ON f.old_city = s.city2;

# Validate
SELECT COUNT(*) FROM sellers;                          -- 3,095
SELECT COUNT(*) FROM order_items i
LEFT JOIN sellers s ON s.seller_id = i.seller_id
WHERE s.seller_id IS NULL;                             -- 0
