-- DIMENSI PRODUK: satu baris = satu produk (32.951).
-- Nama kategori Inggris diambil dari tabel terjemahan. Dibiarkan kosong untuk 610 produk tanpa kategori
-- dan 13 produk yang kategorinya tidak ada terjemahannya; query yang mengelompokkan memakai coalesce.
select
    p.product_id,
    p.category_name,
    t.category_name_english,
    p.name_length,
    p.description_length,
    p.photos_qty,
    p.weight_g,
    p.length_cm,
    p.height_cm,
    p.width_cm
from {{ ref('stg_products') }} as p
left join {{ ref('stg_product_category_translation') }} as t
    on p.category_name = t.category_name
