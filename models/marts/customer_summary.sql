-- Grain: one row per real customer (customer_unique_id), delivered orders only.
-- Spend = items price + freight. Recency is measured from the last purchase date
-- in the data, not from today.
with delivered as (
    select
        c.customer_unique_id,
        o.order_id,
        o.purchased_at,
        o.purchase_date,
        o.items_price + o.freight_value   as order_value,
        o.review_score
    from {{ ref('fct_orders') }} o
    join {{ ref('dim_customers') }} c on c.customer_id = o.customer_id
    where o.order_status = 'delivered'
),

reference as (
    select max(purchase_date) as reference_date from delivered
),

per_customer as (
    select
        customer_unique_id,
        count(*)                          as orders,
        sum(order_value)                  as total_spend,
        min(purchased_at)                 as first_order_at,
        max(purchased_at)                 as last_order_at,
        max(purchase_date)                as last_order_date,
        round(avg(review_score), 2)       as avg_review_score
    from delivered
    group by 1
),

scored as (
    select
        p.*,
        r.reference_date - p.last_order_date                         as recency_days,
        ntile(4) over (order by r.reference_date - p.last_order_date desc) as recency_score,
        ntile(4) over (order by p.total_spend)                       as spend_score
    from per_customer p
    cross join reference r
)

select
    *,
    case
        when orders >= 2                          then 'repeat buyer'
        when recency_score >= 3 and spend_score >= 3 then 'recent, higher spend'
        when recency_score >= 3                   then 'recent, lower spend'
        when spend_score >= 3                     then 'lapsed, higher spend'
        else                                           'lapsed, lower spend'
    end                                          as segment
from scored