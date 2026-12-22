select * from stg_order_reviews;

# Checking uniqueness of review_id+order_id
select count(*)  from stg_order_reviews; -- 99224
with unique_count as(
	select count(*) as cnt from stg_order_reviews group by review_id,order_id
)
select count(cnt) from unique_count;    -- 99224

# Checking for blanks
SELECT COUNT(*) FROM stg_order_reviews
WHERE review_id = '' OR order_id = '' OR review_score = ''
   OR review_creation_date = '' OR review_answer_timestamp = '';
-- expect 0 (comment title and message are allowed to be blank)

# Checking casting errors
SELECT COUNT(*) FROM stg_order_reviews
WHERE STR_TO_DATE(review_creation_date, '%Y-%m-%d %H:%i:%s') IS NULL
   OR STR_TO_DATE(review_answer_timestamp, '%Y-%m-%d %H:%i:%s') IS NULL;   -- 0

SELECT review_score, COUNT(*) FROM stg_order_reviews GROUP BY review_score;   -- only 1 to 5

# Checking for orphans : No orphans
SELECT COUNT(*)
FROM stg_order_reviews r
LEFT JOIN stg_orders o ON o.order_id = r.order_id
WHERE o.order_id IS NULL;   --  0

# Orders with multiple reviews
SELECT COUNT(*) AS orders_with_multiple_reviews
FROM (SELECT order_id FROM stg_order_reviews GROUP BY order_id HAVING COUNT(*) > 1) t;

SELECT COUNT(*) - COUNT(DISTINCT review_id) AS repeated_review_ids FROM stg_order_reviews;

# review_creation_date should always be less than review_answer_timestamp
SELECT COUNT(*) FROM stg_order_reviews
WHERE STR_TO_DATE(review_answer_timestamp, '%Y-%m-%d %H:%i:%s') < STR_TO_DATE(review_creation_date, '%Y-%m-%d %H:%i:%s');

# Creating a clean table
DROP TABLE IF EXISTS order_reviews;

CREATE TABLE order_reviews (
  review_id VARCHAR(50) NOT NULL,
  order_id VARCHAR(50) NOT NULL,
  review_score TINYINT NOT NULL,
  review_comment_title VARCHAR(255) NULL,
  review_comment_message TEXT NULL,
  review_creation_ts DATETIME NOT NULL,
  review_answer_ts DATETIME NOT NULL,
  PRIMARY KEY (review_id, order_id),
  INDEX idx_order (order_id)
);

INSERT INTO order_reviews
SELECT TRIM(review_id), TRIM(order_id), CAST(review_score AS UNSIGNED),
       NULLIF(TRIM(review_comment_title), ''),
       NULLIF(TRIM(review_comment_message), ''),
       STR_TO_DATE(review_creation_date, '%Y-%m-%d %H:%i:%s'),
       STR_TO_DATE(review_answer_timestamp, '%Y-%m-%d %H:%i:%s')
FROM stg_order_reviews;

-- Row count 
SELECT COUNT(*) FROM order_reviews;  -- 99224

-- Score distribution
SELECT review_score, COUNT(*) FROM order_reviews GROUP BY review_score ORDER BY 1;
-- 1	11424
-- 2	3151
-- 3	8179
-- 4	19142
-- 5	57328

-- Comments: total, with title, with message
SELECT COUNT(*) AS total,
       COUNT(review_comment_title) AS with_title,
       COUNT(review_comment_message) AS with_message
FROM order_reviews;
-- 99224	11566	40968

-- blanks left as empty strings instead of NULL
SELECT COUNT(*) FROM order_reviews
WHERE review_comment_title = '' OR review_comment_message = '';
-- 0

-- Orders with more than one review
SELECT COUNT(*) AS orders_with_multiple_reviews
FROM (SELECT order_id FROM order_reviews GROUP BY order_id HAVING COUNT(*) > 1) t; -- 547

-- Review IDs that appear more than once (extra rows beyond the first)
SELECT COUNT(*) - COUNT(DISTINCT review_id) AS repeated_review_ids FROM order_reviews; -- 814

-- Answer date earlier than creation date (the date logic check)
SELECT COUNT(*) FROM order_reviews WHERE review_answer_ts < review_creation_ts; -- 0

select * from order_reviews;
