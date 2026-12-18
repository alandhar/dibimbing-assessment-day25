-- FAKTA BARANG PESANAN: satu baris = satu barang di dalam pesanan (112.650).
-- Dipakai untuk pertanyaan per produk dan per kategori, karena kategori menempel pada barang, bukan pesanan.
-- Tanggal dan status pesanan dibawa dari stg_orders (satu baris per pesanan, jadi tidak menggandakan).
-- seller_id dibiarkan sebagai kunci tanpa tabel dimensi penjual (di luar cakupan tugas).
select
    i.order_id,
    i.order_item_id,
    i.product_id,
    i.seller_id,
    o.customer_id,
    o.order_status,
    o.purchased_at,
    date_trunc('month', o.purchased_at)::date          as purchase_month,
    i.shipping_limit_at,
    i.price,
    i.freight_value,
    i.price + i.freight_value                          as item_total
from {{ ref('stg_order_items') }} as i
left join {{ ref('stg_orders') }} as o
    on i.order_id = o.order_id
