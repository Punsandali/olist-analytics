-- Review score by how early or late the delivery was, relative to the estimate.
-- Only delivered orders that have both a delivery date and a review.
select
        case
        when not is_late and days_vs_estimate <= -7 then '1. 7+ days early'
        when not is_late                            then '2. on time (up to 7 days early)'
        when days_vs_estimate <= 3                  then '3. late by up to 3 days'
        when days_vs_estimate <= 7                  then '4. late by 3-7 days'
        else                                             '5. late by over 7 days'
    end                                          as delivery_vs_estimate,
    count(*)                                     as orders,
    round(avg(review_score), 2)                  as avg_review_score,
    round(100.0 * avg((review_score <= 2)::int), 1) as pct_1_or_2_stars
from analytics_marts.fct_orders
where delivery_days is not null
  and review_score is not null
group by 1
order by 1;