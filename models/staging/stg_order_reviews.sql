with ranked as (
    select
        order_id,
        review_id,
        review_score::int                          as review_score,
        review_creation_date::timestamp            as review_created_at,
        review_answer_timestamp::timestamp         as review_answered_at,
        row_number() over (
            partition by order_id
            order by review_answer_timestamp::timestamp desc, review_id
        )                                          as review_rank
    from {{ source('raw', 'order_reviews') }}
)

select
    order_id,
    review_id,
    review_score,
    review_created_at,
    review_answered_at
from ranked
where review_rank = 1