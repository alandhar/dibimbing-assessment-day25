-- FAKTA PESANAN: satu baris = satu pesanan (99.441). Grain ini dijaga oleh tes: jumlah barisnya harus
-- sama dengan stg_orders.
-- Dimulai dari pesanan lalu left join ke tiga ringkasan (barang, pembayaran, ulasan), yang masing-masing
-- sudah satu baris per pesanan, jadi angka tidak menggandakan. Left join supaya pesanan tanpa barang (775),
-- tanpa pembayaran (1), atau tanpa ulasan (768) tidak hilang.
-- Jumlah barang dan uang yang kosong dijadikan 0 agar penjumlahan aman; review_score dibiarkan NULL.
-- Semua status ikut (termasuk canceled): menyaring "hanya delivered" adalah urusan query analisis.
select
    o.order_id,
    o.customer_id,
    o.order_status,
    o.purchased_at,
    date_trunc('month', o.purchased_at)::date          as purchase_month,
    o.approved_at,
    o.delivered_to_carrier_at,
    o.delivered_to_customer_at,
    o.estimated_delivery_at,

    -- lama kirim dalam hari; kosong kalau belum sampai
    (o.delivered_to_customer_at::date - o.purchased_at::date)   as delivery_days,
    -- True kalau sampai SESUDAH hari perkiraan; kosong kalau belum sampai. Dibandingkan per tanggal, karena
    -- perkiraan tersimpan jam 00:00: tanpa ini, yang sampai tepat di hari perkiraan ikut dihitung telat.
    (o.delivered_to_customer_at::date > o.estimated_delivery_at::date)   as is_delivered_late,

    coalesce(i.item_count, 0)                          as item_count,
    coalesce(i.seller_count, 0)                        as seller_count,
    coalesce(i.items_price, 0)                         as items_price,
    coalesce(i.freight_total, 0)                       as freight_total,
    coalesce(i.items_total, 0)                         as items_total,

    coalesce(p.payment_total, 0)                       as payment_total,
    p.main_payment_type,
    p.max_installments,

    r.review_score
from {{ ref('stg_orders') }} as o
left join {{ ref('int_order_items_agg') }} as i
    on o.order_id = i.order_id
left join {{ ref('int_order_payments_agg') }} as p
    on o.order_id = p.order_id
left join {{ ref('int_order_reviews_latest') }} as r
    on o.order_id = r.order_id
