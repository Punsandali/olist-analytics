select
    order_id,
    customer_id,
    order_status,
    nullif(order_purchase_timestamp, '')::timestamp          as purchased_at,
    nullif(order_approved_at, '')::timestamp                 as approved_at,
    nullif(order_delivered_carrier_date, '')::timestamp      as shipped_at,
    nullif(order_delivered_customer_date, '')::timestamp     as delivered_at,
    nullif(order_estimated_delivery_date, '')::timestamp     as estimated_delivery_at,
    (
        order_status = 'delivered'
        and nullif(order_delivered_customer_date, '') is null
    )                                                        as is_delivered_missing_date
from {{ source('raw', 'orders') }}