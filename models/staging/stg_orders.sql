-- STAGING PESANAN: merapikan tabel mentah orders. Satu baris = satu pesanan (99.441).
-- Di sini hanya merapikan (ganti nama, standarisasi teks), TIDAK menghitung atau menggabungkan.
-- Tanggal yang kosong (belum dikirim, dll.) dibiarkan NULL, tidak diisi tebakan.
with source as (

    select * from {{ source('olist', 'orders') }}

),

renamed as (

    select
        order_id,
        customer_id,
        lower(trim(order_status))        as order_status,
        order_purchase_timestamp         as purchased_at,
        order_approved_at                as approved_at,
        order_delivered_carrier_date     as delivered_to_carrier_at,
        order_delivered_customer_date    as delivered_to_customer_at,
        order_estimated_delivery_date    as estimated_delivery_at
    from source

)

select * from renamed
