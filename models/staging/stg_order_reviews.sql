-- STAGING ULASAN: satu baris = satu ulasan (99.224).
-- review_id dan order_id TIDAK unik di sumber (ada ulasan ganda per pesanan); dirapikan di intermediate.
-- Judul dan isi ulasan yang kosong atau hanya spasi dijadikan NULL.
with source as (

    select * from {{ source('olist', 'order_reviews') }}

),

renamed as (

    select
        review_id,
        order_id,
        review_score,
        nullif(trim(review_comment_title), '')      as comment_title,
        nullif(trim(review_comment_message), '')    as comment_message,
        review_creation_date                        as review_created_at,
        review_answer_timestamp                     as review_answered_at
    from source

)

select * from renamed
