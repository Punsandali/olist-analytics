import csv
import os
from pathlib import Path

import psycopg
from dotenv import load_dotenv

load_dotenv()

RAW_DIR = Path(os.environ.get("RAW_DIR", "data/raw"))

CONN = dict(
    host=os.environ.get("POSTGRES_HOST", "localhost"),
    port=int(os.environ.get("POSTGRES_PORT", "5435")),
    dbname=os.environ["POSTGRES_DB"],
    user=os.environ["POSTGRES_USER"],
    password=os.environ["POSTGRES_PASSWORD"],
)


def table_name(path: Path) -> str:
    name = path.stem
    if name.startswith("olist_"):
        name = name[len("olist_"):]
    if name.endswith("_dataset"):
        name = name[: -len("_dataset")]
    return name


def csv_row_count(path: Path) -> int:
    # csv.reader handles quoted fields that contain line breaks
    with open(path, newline="", encoding="utf-8") as f:
        return sum(1 for _ in csv.reader(f)) - 1  # minus header


def load_file(cur, path: Path):
    table = table_name(path)
    with open(path, newline="", encoding="utf-8") as f:
        header = next(csv.reader(f))
    cols = [h.strip().lstrip("\ufeff") for h in header]

    col_defs = ", ".join(f'"{c}" text' for c in cols)
    col_list = ", ".join(f'"{c}"' for c in cols)

    cur.execute(f'DROP TABLE IF EXISTS raw."{table}"')
    cur.execute(f'CREATE TABLE raw."{table}" ({col_defs})')

    copy_sql = f'COPY raw."{table}" ({col_list}) FROM STDIN WITH (FORMAT csv, HEADER true)'
    with open(path, "rb") as f, cur.copy(copy_sql) as copy:
        while chunk := f.read(1024 * 1024):
            copy.write(chunk)

    cur.execute(f'SELECT count(*) FROM raw."{table}"')
    loaded = cur.fetchone()[0]
    expected = csv_row_count(path)
    status = "OK" if loaded == expected else "MISMATCH"
    print(f"{table:35s} csv rows={expected:>9,}  loaded={loaded:>9,}  {status}")
    return loaded == expected


def main():
    files = sorted(RAW_DIR.glob("*.csv"))
    if not files:
        raise SystemExit(f"No CSV files found in {RAW_DIR}")

    all_ok = True
    with psycopg.connect(**CONN) as conn:
        with conn.cursor() as cur:
            cur.execute("CREATE SCHEMA IF NOT EXISTS raw")
            for path in files:
                all_ok &= load_file(cur, path)
        conn.commit()

    print()
    print("All tables reconcile with their CSV files." if all_ok else "Some tables do not match. Do not continue.")


if __name__ == "__main__":
    main()