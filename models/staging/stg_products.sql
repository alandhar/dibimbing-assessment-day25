-- STAGING PRODUK: satu baris = satu produk (32.951).
-- Ejaan "lenght" dari sumber diperbaiki jadi "length". 610 produk tidak punya kategori; dibiarkan NULL.
with source as (

    select * from {{ source('olist', 'products') }}

),

renamed as (

    select
        product_id,
        lower(trim(product_category_name))   as category_name,
        product_name_lenght                  as name_length,
        product_description_lenght           as description_length,
        product_photos_qty                   as photos_qty,
        product_weight_g                     as weight_g,
        product_length_cm                    as length_cm,
        product_height_cm                    as height_cm,
        product_width_cm                     as width_cm
    from source

)

select * from renamed
