# Olist Marketplace Analytics

A PostgreSQL + dbt analytics project on the Olist Brazilian e-commerce dataset. It loads 9 raw tables, models them into a tested star schema, and uses SQL to look at delivery performance, seller quality and customer behaviour.

![dbt tests on sample data](https://github.com/Punsandali/olist-analytics/actions/workflows/ci.yml/badge.svg)

**Author:** Punsandali Nimsara ([GitHub](https://github.com/Punsandali))

> **About the data.** Olist Brazilian E-Commerce Public Dataset, about 100,000 orders from 2016 to 2018, anonymised by the provider. License: CC BY-NC-SA 4.0. This is a non-commercial portfolio project. The raw files are not published in this repository. See [docs/dataset_attribution.txt](docs/dataset_attribution.txt).

## Business question

*Why are some customers unhappy, and which sellers are hurting ratings?*

## Stack

PostgreSQL 15 (Docker), Python 3.12, dbt Core 1.12 with dbt-postgres 1.11, SQL, GitHub Actions.

## Architecture

```
9 Olist CSV files
      |  src/load_raw.py  (row counts checked against each file)
      v
raw schema (all text, as received)
      |  dbt staging models (types, one review per order, English categories)
      v
analytics_staging  (7 views)
      |  dbt marts
      v
analytics_marts: dim_customers, dim_products, dim_sellers,
                 fct_order_items, fct_orders, customer_summary
      |
      v
SQL analysis (sql/)
```

## Data quality and modelling rules

Decisions came from profiling the raw data. Full list in [docs/modelling_rules.md](docs/modelling_rules.md).

- `order_id` is unique (99,441 orders, 2016-09-04 to 2018-10-17). 97% are `delivered` (96,478).
- `review_id` is **not** unique: it is reused across different orders, and 547 orders have 2 or 3 reviews. The model keeps one review per order (the most recent), because a direct join would duplicate orders and inflate revenue.
- 8 delivered orders have no delivery date. They are flagged, not dropped.
- 775 orders have no items (603 unavailable, 164 canceled, 8 other). They carry no revenue.
- 610 products have no category and are labelled `unknown`.
- Revenue is defined as items price plus freight. Payments differ from that on 304 of 98,666 orders with items (0.3%). The cause was not investigated, so `payment_total` is kept for reference only.

## Tests and reconciliation

- 40 dbt tests: unique and not-null keys, relationships between tables, accepted values. All passed on the real data (21 on staging models when first run).
- Reconciliation: order-items price totals **13,591,643.70** in raw, in `fct_orders` and in `fct_order_items`. Customer spend totals **15,419,773.75** in `customer_summary` and in `fct_orders` (delivered orders).
- **CI** runs `dbt build` on every push against a small synthetic dataset (60 orders) that reproduces the awkward cases above. It proves the code works on data of this shape. It does not re-test the real data: the results in this README come from the local run.

## Findings

**1. Late delivery goes with much lower reviews.**
Of 95,824 delivered orders with a review, 7,661 (8.0%) arrived after the estimated date.

| Delivery vs estimate | Orders | Avg review | % 1 or 2 stars |
|---|---|---|---|
| 7+ days early | 71,111 | 4.32 | 9.0 |
| On time (up to 7 days early) | 17,052 | 4.20 | 10.3 |
| Late by up to 3 days | 2,652 | 3.76 | 19.3 |
| Late by 3 to 7 days | 1,787 | 2.30 | 61.7 |
| Late by over 7 days | 3,222 | 1.73 | 78.4 |

Late orders average 2.57 stars against 4.29 for on-time orders. The drop is sharpest beyond 3 days late, and delivering early adds little. This is a correlation: late orders may differ in seller, product or region, and reviewers are not a random sample.

**2. Low-rated sellers are not only slow sellers.**
627 sellers with 30 or more delivered orders cover 83.1% of seller-order links. Among the 16 lowest-rated of them (2.33 to 3.34 stars, counting a tie at 3.34), five have late rates of 26% to 32%, but four are at 11% or below, so delivery does not explain them all.What does is not answerable from this data.

**3. Almost all customers buy once.**
Of 93,358 customers with delivered orders, 90,557 (97.0%) ordered once and 2,801 (3.0%) more than once. Because of this, segments use recency and spend, not frequency. The two higher-spend segments are about 47% of customers and 75% of spend. Repeat buyers spend about 308 each against about 165 on average.

## Limitations

- Review scores use the most recent review per order. 768 orders have no review.
- An order with several sellers counts towards each seller in the seller analysis.
- Recency is measured from the last purchase in the data, not from today.
- The sample used in CI is synthetic and tiny.
- Currency is not stated in my check of the dataset documentation, so amounts are shown as in the source.

## Run it yourself

1. Install Docker Desktop, Python 3.12 and Git.
2. Download the dataset from [Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) into `data/raw/`.
3. Copy `.env.example` to `.env` and set a password.
4. `docker compose up -d`
5. `py -3.12 -m venv .venv`, activate it, `pip install -r requirements.txt`
6. `python src/load_raw.py`
7. Load the variables (`. .\load_env.ps1` on Windows PowerShell), then `dbt build --profiles-dir .`

To run the same pipeline on synthetic data: `python src/make_sample_data.py data/sample`, then set `RAW_DIR=data/sample` before step 6.

## Attribution

Olist, *Brazilian E-Commerce Public Dataset by Olist*, Kaggle. License CC BY-NC-SA 4.0. This project is not endorsed by Olist.