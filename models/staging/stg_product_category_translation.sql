-- STAGING TERJEMAHAN KATEGORI: satu baris = satu kategori (71).
-- 13 kategori produk tidak ada di tabel ini.
with source as (

    select * from {{ source('olist', 'category_translation') }}

),

renamed as (

    select
        lower(trim(product_category_name))           as category_name,
        lower(trim(product_category_name_english))   as category_name_english
    from source

)

select * from renamed
