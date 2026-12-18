-- INTERMEDIATE 2: meringkas pembayaran menjadi SATU baris per pesanan (99.440 pesanan punya pembayaran).
-- Satu pesanan bisa dibayar dengan beberapa cara (sampai 29 baris), jadi dijumlahkan dulu di sini.
-- main_payment_type = cara bayar dengan nilai terbesar (kalau sama besar, yang urutannya lebih awal).
with payments as (

    select * from {{ ref('stg_order_payments') }}

)

select
    order_id,
    count(*)                         as payment_count,
    sum(payment_value)               as payment_total,
    max(payment_installments)        as max_installments,
    (array_agg(payment_type order by payment_value desc, payment_sequential))[1] as main_payment_type
from payments
group by order_id
