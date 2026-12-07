-- Grain: one row per seller.
-- When an order has several sellers, that order's review and delivery result
-- count towards each of them.
with seller_orders as (
    select distinct seller_id, order_id
    from {{ ref('fct_order_items') }}
),

per_seller as (
    select
        so.seller_id,
        count(*)                                             as orders,
        count(*) filter (where o.delivery_days is not null)  as delivered_orders,
        round(avg(o.review_score), 2)                        as avg_review_score,
        round(100.0 * avg(o.is_late::int), 1)                as pct_late
    from seller_orders so
    join {{ ref('fct_orders') }} o on o.order_id = so.order_id
    group by 1
),

revenue as (
    select seller_id, round(sum(price), 2) as items_revenue
    from {{ ref('fct_order_items') }}
    group by 1
)

select
    d.seller_id,
    d.state,
    p.orders,
    p.delivered_orders,
    p.avg_review_score,
    p.pct_late,
    r.items_revenue,
    (p.delivered_orders >= 30)                               as has_min_orders
from {{ ref('dim_sellers') }} d
join per_seller p on p.seller_id = d.seller_id
join revenue r    on r.seller_id = d.seller_id