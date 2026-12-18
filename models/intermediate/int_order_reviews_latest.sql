-- INTERMEDIATE 3: SATU ulasan per pesanan (98.673 pesanan punya ulasan).
-- Di sumber ada 547 pesanan dengan lebih dari satu ulasan (paling banyak 3). Yang dipakai ulasan terbaru:
-- waktu dibuat terbaru, lalu waktu dijawab terbaru, lalu review_id (supaya hasilnya selalu sama).
with ranked as (

    select
        *,
        row_number() over (
            partition by order_id
            order by review_created_at desc, review_answered_at desc nulls last, review_id
        ) as rn
    from {{ ref('stg_order_reviews') }}

)

select
    order_id,
    review_id,
    review_score,
    review_created_at,
    review_answered_at,
    comment_message is not null      as has_comment_message
from ranked
where rn = 1
