-- STAGING PENJUAL: satu baris = satu penjual (3.095).
with source as (

    select * from {{ source('olist', 'sellers') }}

),

renamed as (

    select
        seller_id,
        seller_zip_code_prefix           as zip_code_prefix,
        lower(trim(seller_city))         as city,
        upper(trim(seller_state))        as state
    from source

)

select * from renamed
