# Staging layer: how the raw data was loaded

The Olist CSV files are loaded into MySQL as staging tables (prefix `stg_`)
before any cleaning. The loading is done by `python/load_raw_data.py`, not by
a SQL script, so this note explains where the `stg_` tables come from.

## What the staging layer is

- A faithful, untouched copy of each CSV file.
- Every column is stored as text, and blank cells are empty strings (''), not NULL.
- No keys, no data types, no fixes.

The cleaning scripts read from the `stg_` tables and write the clean, typed,
keyed tables. Because staging is never modified, cleaning can be rerun from
scratch, and clean tables can be compared against the original data.

Manual corrections (for example, the two missing category translations) are made
in the clean layer, never in staging.

## How it was loaded

The MySQL Workbench import wizard dropped rows, and `LOAD DATA LOCAL INFILE`
was blocked by client and server restrictions, so the files are loaded with Python:

- Each CSV is read with pandas using `dtype=str` and `keep_default_na=False`,
  so pandas does not guess types or turn blanks into missing values.
- `DataFrame.to_sql` writes each file to a `stg_` table in chunks of 10,000 rows
  (`if_exists="replace"`, so the script can be rerun).
- The connection uses SQLAlchemy and PyMySQL with the `utf8mb4` character set,
  so Portuguese characters load correctly, and a dedicated MySQL user with
  privileges only on the project database.

Staging tables created: stg_orders, stg_customers, stg_order_items,
stg_order_payments, stg_order_reviews, stg_products, stg_sellers,
stg_geolocation and stg_category_translation.

## Verification

Row counts after loading matched the source files for the nine tables below.

| Table | Rows |
|---|---|
| stg_orders | 99,441 |
| stg_customers | 99,441 |
| stg_order_items | 112,650 |
| stg_order_payments | 103,886 |
| stg_order_reviews | 99,224 |
| stg_products | 32,951 |
| stg_sellers | 3,095 |
| stg_geolocation | 1,000,163 |
| stg_product_category_name_translation | 71 |
