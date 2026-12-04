"""Write a small synthetic dataset with the same tables and columns as the
Olist files. Used for automated tests only. Contains no real data."""
import csv
import random
import sys
from datetime import datetime, timedelta
from pathlib import Path

out = Path(sys.argv[1] if len(sys.argv) > 1 else "data/sample")
out.mkdir(parents=True, exist_ok=True)
rng = random.Random(42)


def hid():
    return "%032x" % rng.getrandbits(128)


def ts(d):
    return d.strftime("%Y-%m-%d %H:%M:%S")


def write(name, header, rows):
    with open(out / name, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(header)
        w.writerows(rows)


states = ["SP", "RJ", "MG", "PR", "SC"]

# sellers
sellers = [(hid(), str(1000 + i * 111), f"city{i}", states[i % 5]) for i in range(6)]
write("olist_sellers_dataset.csv",
      ["seller_id", "seller_zip_code_prefix", "seller_city", "seller_state"], sellers)

# products (two without a category, one category without a translation)
cats = ["brinquedos", "beleza_saude", "esporte_lazer", "sem_traducao"]
products = []
for i in range(12):
    pid = hid()
    if i in (3, 8):
        products.append((pid, "", "", "", "", "", "", "", ""))
    else:
        products.append((pid, cats[i % 4], rng.randint(20, 60), rng.randint(100, 900),
                         rng.randint(1, 5), rng.randint(100, 3000), 20, 10, 15))
write("olist_products_dataset.csv",
      ["product_id", "product_category_name", "product_name_lenght",
       "product_description_lenght", "product_photos_qty", "product_weight_g",
       "product_length_cm", "product_height_cm", "product_width_cm"], products)
write("product_category_name_translation.csv",
      ["product_category_name", "product_category_name_english"],
      [("brinquedos", "toys"), ("beleza_saude", "health_beauty"),
       ("esporte_lazer", "sports_leisure")])

# customers: 45 people, 60 orders (15 orders come from returning people)
persons = [hid() for _ in range(45)]
customers, orders, items, payments, reviews = [], [], [], [], []
first_review = {}
base = datetime(2017, 1, 1, 10, 0, 0)

for k in range(60):
    person = persons[k] if k < 45 else persons[rng.randrange(10)]
    cid, oid = hid(), hid()
    customers.append((cid, person, str(2000 + k), f"town{k % 7}", states[k % 5]))

    status = "delivered"
    if k in (3, 23, 43):
        status = "canceled"
    elif k in (7, 32, 57):
        status = "unavailable"
    elif k == 11:
        status = "shipped"
    elif k == 13:
        status = "invoiced"

    purchase = base + timedelta(days=k * 4 + rng.randint(0, 3), minutes=rng.randint(0, 600))
    estimated = purchase + timedelta(days=rng.randint(12, 20))
    delivered = ""
    carrier = ""
    if status == "delivered":
        carrier = ts(purchase + timedelta(days=2))
        if k != 5:  # k == 5: delivered but no delivery date (real-data quirk)
            delivered = ts(purchase + timedelta(days=rng.randint(5, 25)))
    orders.append((oid, cid, status, ts(purchase), ts(purchase + timedelta(hours=1)),
                   carrier, delivered, ts(estimated)))

    if status not in ("canceled", "unavailable"):
        total = 0.0
        for n in range(1, rng.randint(1, 3) + 1):
            price = round(rng.uniform(10, 200), 2)
            freight = round(rng.uniform(5, 30), 2)
            total += price + freight
            items.append((oid, n, rng.choice(products)[0], rng.choice(sellers)[0],
                          ts(purchase + timedelta(days=3)), f"{price:.2f}", f"{freight:.2f}"))
        payments.append((oid, 1, "credit_card", rng.randint(1, 6), f"{total:.2f}"))

    if k % 10 != 9:  # every tenth order has no review
        created = (purchase + timedelta(days=10))
        row = [hid(), oid, rng.choice([5, 5, 5, 4, 4, 3, 2, 1]), "", "",
               ts(created), ts(created + timedelta(days=1))]
        first_review[oid] = len(reviews)
        reviews.append(row)
        if k in (2, 17, 31):  # a second, later review on the same order
            reviews.append([hid(), oid, rng.choice([1, 2, 3, 4, 5]), "", "",
                            ts(created + timedelta(days=5)), ts(created + timedelta(days=6))])

# one review_id reused on two different orders (real-data quirk)
reviews[first_review[orders[41][0]]][0] = reviews[first_review[orders[40][0]]][0]

write("olist_customers_dataset.csv",
      ["customer_id", "customer_unique_id", "customer_zip_code_prefix",
       "customer_city", "customer_state"], customers)
write("olist_orders_dataset.csv",
      ["order_id", "customer_id", "order_status", "order_purchase_timestamp",
       "order_approved_at", "order_delivered_carrier_date",
       "order_delivered_customer_date", "order_estimated_delivery_date"], orders)
write("olist_order_items_dataset.csv",
      ["order_id", "order_item_id", "product_id", "seller_id",
       "shipping_limit_date", "price", "freight_value"], items)
write("olist_order_payments_dataset.csv",
      ["order_id", "payment_sequential", "payment_type",
       "payment_installments", "payment_value"], payments)
write("olist_order_reviews_dataset.csv",
      ["review_id", "order_id", "review_score", "review_comment_title",
       "review_comment_message", "review_creation_date",
       "review_answer_timestamp"], reviews)
write("olist_geolocation_dataset.csv",
      ["geolocation_zip_code_prefix", "geolocation_lat", "geolocation_lng",
       "geolocation_city", "geolocation_state"],
      [(str(1000 + i), -23.5 + i / 10, -46.6 + i / 10, f"city{i}", states[i % 5])
       for i in range(5)])

print(f"Wrote sample data to {out}: {len(orders)} orders, {len(items)} items, "
      f"{len(reviews)} reviews, {len(customers)} customers")