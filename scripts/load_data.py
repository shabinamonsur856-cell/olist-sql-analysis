"""Load the nine Olist CSV files into a SQLite database (olist.db).

Usage (from the project folder):
    python scripts/load_data.py

Needs only Python 3 (no extra packages). Expects the CSV files in data/.
"""
import csv
import sqlite3
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"
DB = ROOT / "olist.db"

FILES = {
    "customers": "olist_customers_dataset.csv",
    "orders": "olist_orders_dataset.csv",
    "order_items": "olist_order_items_dataset.csv",
    "order_payments": "olist_order_payments_dataset.csv",
    "order_reviews": "olist_order_reviews_dataset.csv",
    "products": "olist_products_dataset.csv",
    "sellers": "olist_sellers_dataset.csv",
    "category_translation": "product_category_name_translation.csv",
}


def main():
    if DB.exists():
        DB.unlink()
    con = sqlite3.connect(DB)
    con.executescript((ROOT / "sql" / "00_schema.sql").read_text())

    for table, filename in FILES.items():
        path = DATA / filename
        with open(path, newline="", encoding="utf-8-sig") as f:
            reader = csv.reader(f)
            header = next(reader)
            # Empty strings in the CSV become NULL in the database.
            rows = [[None if v == "" else v for v in row] for row in reader]
        marks = ",".join("?" * len(header))
        con.executemany(
            f"INSERT INTO {table} ({','.join(header)}) VALUES ({marks})", rows
        )
        print(f"{table:22s} {len(rows):>8,} rows loaded")

    con.commit()
    con.close()
    print(f"\nDatabase written to {DB.name}")


if __name__ == "__main__":
    main()
