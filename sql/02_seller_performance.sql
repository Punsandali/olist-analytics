-- Seller performance. Only sellers with at least 30 delivered orders, so that
-- tiny samples do not dominate the ranking.
-- Note: when an order has several sellers, the order's review and delivery
-- result count for each of them.
with seller_orders as (
    select distinct seller_id, order_id
    from analytics_marts.fct_order_items
),
per_seller as (
    select
        so.seller_id,
        count(*) filter (where o.delivery_days is not null)  as delivered_orders,
        round(avg(o.review_score), 2)                        as avg_review_score,
        round(100.0 * avg(o.is_late::int), 1)                as pct_late
    from seller_orders so
    join analytics_marts.fct_orders o on o.order_id = so.order_id
    group by 1
),
revenue as (
    select seller_id, round(sum(price), 2) as items_revenue
    from analytics_marts.fct_order_items
    group by 1
)
select
    s.seller_id,
    d.state,
    s.delivered_orders,
    s.avg_review_score,
    s.pct_late,
    r.items_revenue
from per_seller s
join revenue r         on r.seller_id = s.seller_id
join analytics_marts.dim_sellers d on d.seller_id = s.seller_id
where s.delivered_orders >= 30
order by s.avg_review_score asc
limit 15;