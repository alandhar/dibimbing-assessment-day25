-- STAGING PEMBAYARAN: satu baris = satu pembayaran (103.886).
-- Satu pesanan bisa dibayar dengan beberapa cara, jadi banyak baris per pesanan (lihat intermediate).
-- payment_value bertipe double di raw; diubah ke numeric.
with source as (

    select * from {{ source('olist', 'order_payments') }}

),

renamed as (

    select
        order_id,
        payment_sequential,
        lower(trim(payment_type))        as payment_type,
        payment_installments,
        payment_value::numeric(12, 2)    as payment_value
    from source

)

select * from renamed
