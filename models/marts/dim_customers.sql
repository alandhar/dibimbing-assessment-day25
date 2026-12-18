-- DIMENSI PELANGGAN: satu baris = satu customer_id (99.441).
-- customer_id berganti tiap pesanan; customer_unique_id adalah orang yang sama (96.096 orang).
-- Koordinat diambil dari rata-rata per kode pos (int_geolocation_zip, satu baris per kode pos, jadi
-- tidak menggandakan baris). 279 pelanggan tidak mendapat koordinat dan dibiarkan kosong.
select
    c.customer_id,
    c.customer_unique_id,
    c.zip_code_prefix,
    c.city,
    c.state,
    g.latitude,
    g.longitude
from {{ ref('stg_customers') }} as c
left join {{ ref('int_geolocation_zip') }} as g
    on c.zip_code_prefix = g.zip_code_prefix
