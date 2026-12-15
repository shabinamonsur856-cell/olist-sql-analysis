"""Run every analysis query and save each result as a CSV in results/.

Usage (after load_data.py):
    python scripts/run_queries.py            # runs all sql/0*.sql files
    python scripts/run_queries.py 04         # runs only files starting with 04

Each query in a .sql file starts with a line like:  -- name: monthly_revenue
The result of that query is saved as results/monthly_revenue.csv and the first
rows are printed so you can read them straight away.
"""
import csv
import re
import sqlite3
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DB = ROOT / "olist.db"
SQL_DIR = ROOT / "sql"
OUT = ROOT / "results"


def split_queries(text):
    """Return (name, sql) pairs from a file using '-- name:' markers."""
    parts = re.split(r"^--\s*name:\s*(\S+)\s*$", text, flags=re.M)
    return [(parts[i], parts[i + 1].strip()) for i in range(1, len(parts), 2)]


def main():
    prefix = sys.argv[1] if len(sys.argv) > 1 else "0"
    OUT.mkdir(exist_ok=True)
    con = sqlite3.connect(DB)
    files = sorted(p for p in SQL_DIR.glob(f"{prefix}*.sql") if p.name != "00_schema.sql")
    for path in files:
        print(f"\n=== {path.name} ===")
        for name, query in split_queries(path.read_text()):
            cur = con.execute(query)
            cols = [d[0] for d in cur.description]
            rows = cur.fetchall()
            with open(OUT / f"{name}.csv", "w", newline="") as f:
                w = csv.writer(f)
                w.writerow(cols)
                w.writerows(rows)
            print(f"\n-- {name} ({len(rows)} rows)")
            print(" | ".join(cols))
            for r in rows[:8]:
                print(" | ".join("" if v is None else str(v) for v in r))
    con.close()


if __name__ == "__main__":
    main()
