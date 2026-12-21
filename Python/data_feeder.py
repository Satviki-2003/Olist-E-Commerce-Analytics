import pandas as pd
from sqlalchemy import create_engine
from sqlalchemy.engine import URL

DB_USER = "olist_user"
DB_PASS = "ChooseAPassword123"
DB_HOST = "127.0.0.1"
DB_PORT = 3303
DB_NAME = "olist_da"        

url = URL.create("mysql+pymysql", username=DB_USER, password=DB_PASS,
                 host=DB_HOST, port=DB_PORT, database=DB_NAME,
                 query={"charset": "utf8mb4"})
engine = create_engine(url)

with engine.connect() as conn:
    print("connected")

folder = r"C:\Users\satvi\Downloads\olist_dataset"
files = {
    "stg_orders": "olist_orders_dataset.csv",
    "stg_customers": "olist_customers_dataset.csv",
    "stg_order_items": "olist_order_items_dataset.csv",
    "stg_order_payments": "olist_order_payments_dataset.csv",
    "stg_order_reviews": "olist_order_reviews_dataset.csv",
    "stg_products": "olist_products_dataset.csv",
    "stg_sellers": "olist_sellers_dataset.csv",
    "stg_geolocation": "olist_geolocation_dataset.csv",
    "stg_category_translation": "product_category_name_translation.csv",
}

for table, file in files.items():
    df = pd.read_csv(f"{folder}\\{file}", dtype=str, keep_default_na=False)
    df.to_sql(table, engine, if_exists="replace", index=False, chunksize=10000)
    print(table, len(df))