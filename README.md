# Olist E-Commerce Analytics (MySQL + Tableau)

End-to-end analysis of a Brazilian online marketplace: raw CSVs to a cleaned relational model in MySQL, business analysis in SQL, and two Tableau Public dashboards.

**[View the live dashboard](https://public.tableau.com/app/profile/satviki.chaudhari/viz/OlistDashboard_17978450654670/Salesoverview)**

![Sales overview](Dashboard/Sales_overview.png)
![Delivery and customer experience](Dashboard/Delivery_customer_experience.png)

## Key findings

| # | Finding | Evidence | Recommendation |
|---|---|---|---|
| 1 | Revenue grew about 8x in 2017, then plateaued | Monthly item revenue went from about R$120K (Jan 2017) to R$1.0M (Nov 2017), then stayed around R$840K–990K in 2018 | Focus on acquisition and retention, and investigate the mid-2018 slowdown |
| 2 | Revenue is spread across many categories | Top 5 make up 39.8%; none exceeds 9.3% | Grow order count in volume categories; protect order value in premium ones |
| 3 | Late delivery is concentrated outside the south-east | MA 17.4% late vs PR 4.0% and SP 4.5%; RJ is also high (12.1%) | Prioritise RJ and the north-east; review delivery estimates |
| 4 | Late orders get much lower reviews | 2.27 vs 4.29 average stars; 54% vs 6.6% one-star | Reduce late deliveries, starting with high-late-rate states |
| 5 | Very few customers return | Only 2.2% ordered again on a later day | Test post-purchase follow-ups and service recovery |
| 6 | Spending is concentrated | Top 10% of customers bring 38.3% of revenue (including freight) | Target customers similar to the top decile |

Finding 4 shows an association, not proof that lateness causes low scores.

**Rules used:** revenue excludes canceled and unavailable orders. Delivery metrics use delivered orders with a delivery date. Review analysis uses the latest review per order.

## Dataset

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle): 9 related CSV files covering about 99K orders.

## Tools

MySQL, Python (pandas, SQLAlchemy) for loading, Tableau Public, Git/GitHub.

## Data model

`CSV files → staging tables (all text) → clean tables (typed, keyed) → analysis queries → Tableau`

![Schema diagram](Dashboard/schema_diagram.png)

## Data cleaning highlights

- **Geolocation:** reduced 1,000,163 raw rows to one row per zip prefix to prevent join fan-out. Removed 284,588 exact duplicates and 42 points outside Brazil.
- **Missing locations:** 279 customers (0.28%) have no prefix in the source geolocation file. They are kept using `LEFT JOIN`, with no invented coordinates.
- **Reviews:** `review_id` repeats, so the primary key is `(review_id, order_id)`.
- **Customers:** repeat analysis uses `customer_unique_id`, because `customer_id` is unique per order.
- **Seller cities:** standardised free text and recorded typo fixes in `seller_city_fixes`.
- **Categories and products:** added two missing translations, fixed misspelled column names, and stored blanks as `NULL`.
- **Validation:** row counts, key uniqueness, orphan checks, date logic and safe type conversion.

## Repository structure

```
├── README.md
├── python/          # load_raw_data.py
├── sql/             # staging notes, cleaning scripts, foreign keys, analysis queries
├── data/exports/    # CSVs used by Tableau
└── dashboard/       # dashboard and schema images
```

## How to reproduce

1. Download the dataset from Kaggle into a local folder.
2. Create a MySQL database and a user with privileges on it.
3. Run `python/load_raw_data.py` with your own connection settings and file path.
4. Run the cleaning scripts in `sql/` in numbered order, then the foreign key script.
5. Run `sql/12_analysis_queries.sql` and export the results for Tableau.

## Limitations

- Zip prefix coordinates are averages, so maps are approximate.
- Data at both ends of the period is thin and excluded from the revenue trend.
- Cohort retention and payment behaviour analysis were not done.
