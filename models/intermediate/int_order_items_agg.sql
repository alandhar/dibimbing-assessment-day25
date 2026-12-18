-- INTERMEDIATE 1: meringkas barang menjadi SATU baris per pesanan (98.666 pesanan punya barang).
-- Contoh: pesanan dengan 3 barang menjadi 1 baris berisi jumlah barang dan total harga.
-- Dibuat terpisah supaya fct_orders tidak menggabungkan tabel "banyak baris per pesanan" langsung,
-- karena itu menggandakan angka (join langsung ke pembayaran membuat total bayar naik 27%).
with items as (

    select * from {{ ref('stg_order_items') }}

)

select
    order_id,
    count(*)                         as item_count,
    count(distinct seller_id)        as seller_count,
    sum(price)                       as items_price,
    sum(freight_value)               as freight_total,
    sum(price + freight_value)       as items_total
from items
group by order_id
