# Modelling rules (from profiling the raw data)

## Orders
- `order_id` is unique in `orders` (99,441 rows), so it is the primary key.
- Period covered: 2016-09-04 to 2018-10-17.
- 97% of orders are `delivered` (96,478). Revenue and delivery analyses use delivered orders only.
  Other statuses (shipped, canceled, unavailable, invoiced, processing, created, approved) are kept
  in the model with their status, but excluded from delivery-time and review analysis.

## Dates
- 8 delivered orders have no delivery date. 6 cancelled orders do have one.
- Delivery time is calculated only for delivered orders with a delivery date; the 8 are flagged, not dropped.
- No order was delivered before it was purchased (checked: 0 rows).

## Reviews
- `review_id` is NOT unique: it is reused across different orders.
- 543 orders have 2 reviews and 4 orders have 3. About 768 orders have no review.
- Rule: one review per order. Keep the most recent by `review_answer_timestamp`
  (ties broken by `review_id`). Orders without a review keep a null score.
- Joining raw reviews directly to orders would duplicate order rows and inflate revenue.
## Products
- 610 products have no category in the source. They are kept and labelled 'unknown' in the marts.
- Category names are translated to English where a translation exists, else the Portuguese name is kept.

## Order items and revenue
- 775 orders have no items (603 unavailable, 164 canceled, 5 created, 2 invoiced, 1 shipped). They carry no revenue. The 2 invoiced and 1 shipped orders without items are unexplained anomalies.
- Payments differ from items price plus freight on 304 of 98,666 orders with items (0.3 percent). Cause not investigated.
- Revenue is defined as items price plus freight value. payment_total is kept for reference only.

## Customers
- customer_id is new for every order. The real person is customer_unique_id.
- Of 93,358 customers with delivered orders, 90,557 (97.0 percent) ordered once and 2,801 (3.0 percent) ordered more than once.
- Frequency is therefore not used for segmentation. Segments use recency and spend, with repeat buyers as their own group.
- Recency is measured against the last delivered purchase date in the data, not today's date.
