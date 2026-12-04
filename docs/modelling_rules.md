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
