-- STAGING BARANG PESANAN: satu baris = satu barang di dalam pesanan (112.650).
-- Satu pesanan bisa punya banyak baris, jadi JANGAN digabung langsung ke pesanan (lihat intermediate).
-- Harga dan ongkos kirim bertipe double di raw; diubah ke numeric supaya uang tidak berkoma aneh.
with source as (

    select * from {{ source('olist', 'order_items') }}

),

renamed as (

    select
        order_id,
        order_item_id,
        product_id,
        seller_id,
        shipping_limit_date              as shipping_limit_at,
        price::numeric(12, 2)            as price,
        freight_value::numeric(12, 2)    as freight_value
    from source

)

select * from renamed
