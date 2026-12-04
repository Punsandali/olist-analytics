-- One row per customer_id (one per order). customer_unique_id identifies the real person.
select
    customer_id,
    customer_unique_id,
    zip_code_prefix,
    city,
    state
from {{ ref('stg_customers') }}