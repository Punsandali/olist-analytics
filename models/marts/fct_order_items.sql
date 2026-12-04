-- Grain: one row per order item
select
    i.order_item_key,
    i.order_id,
    i.order_item_number,
    i.product_id,
    i.seller_id,
    o.customer_id,
    o.order_status,
    o.purchased_at,
    date(o.purchased_at)           as purchase_date,
    i.price,
    i.freight_value,
    i.price + i.freight_value      as item_total
from {{ ref('stg_order_items') }} i
join {{ ref('stg_orders') }} o
    on i.order_id = o.order_id