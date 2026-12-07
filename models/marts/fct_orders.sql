-- Grain: one row per order. Items and payments are summarised first so that
-- joining them cannot multiply order rows.
with items as (
    select
        order_id,
        count(*)                      as item_count,
        sum(price)                    as items_price,
        sum(freight_value)            as freight_value,
        count(distinct seller_id)     as seller_count
    from {{ ref('stg_order_items') }}
    group by 1
),

payments as (
    select
        order_id,
        sum(payment_value)            as payment_total
    from {{ ref('stg_order_payments') }}
    group by 1
),

base as (
    select
        o.order_id,
        o.customer_id,
        o.order_status,
        o.purchased_at,
        date(o.purchased_at)              as purchase_date,
        o.delivered_at,
        o.estimated_delivery_at,
        coalesce(i.item_count, 0)         as item_count,
        coalesce(i.items_price, 0)        as items_price,
        coalesce(i.freight_value, 0)      as freight_value,
        coalesce(i.seller_count, 0)       as seller_count,
        coalesce(p.payment_total, 0)      as payment_total,
        r.review_score,
        -- delivery metrics only for delivered orders that have a delivery date
        case when o.order_status = 'delivered' and o.delivered_at is not null
             then round((extract(epoch from (o.delivered_at - o.purchased_at)) / 86400)::numeric, 1)
        end                               as delivery_days,
        case when o.order_status = 'delivered' and o.delivered_at is not null
             then o.delivered_at > o.estimated_delivery_at
        end                               as is_late,
        case when o.order_status = 'delivered' and o.delivered_at is not null
             then round((extract(epoch from (o.delivered_at - o.estimated_delivery_at)) / 86400)::numeric, 1)
        end                               as days_vs_estimate
    from {{ ref('stg_orders') }} o
    left join items i    on o.order_id = i.order_id
    left join payments p on o.order_id = p.order_id
    left join {{ ref('stg_order_reviews') }} r on o.order_id = r.order_id
)

select
    *,
    case
        when is_late is null                        then null
        when not is_late and days_vs_estimate <= -7 then '1. 7+ days early'
        when not is_late                            then '2. on time (up to 7 days early)'
        when days_vs_estimate <= 3                  then '3. late by up to 3 days'
        when days_vs_estimate <= 7                  then '4. late by 3-7 days'
        else                                             '5. late by over 7 days'
    end                                   as delivery_bucket
from base