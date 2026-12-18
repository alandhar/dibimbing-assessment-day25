-- STAGING PELANGGAN: satu baris = satu customer_id (99.441).
-- customer_id berganti tiap pesanan; customer_unique_id adalah orang yang sama (96.096 orang).
-- Kota dan negara bagian diseragamkan: kota huruf kecil, negara bagian huruf besar, spasi pinggir dibuang.
with source as (

    select * from {{ source('olist', 'customers') }}

),

renamed as (

    select
        customer_id,
        customer_unique_id,
        customer_zip_code_prefix         as zip_code_prefix,
        lower(trim(customer_city))       as city,
        upper(trim(customer_state))      as state
    from source

)

select * from renamed
