-- STAGING LOKASI: satu baris = satu titik koordinat (1.000.163), untuk 19.015 kode pos.
-- Satu kode pos punya banyak titik; belum dirata-ratakan di sini (itu pekerjaan intermediate).
-- 42 titik berada di luar Brasil; dibiarkan, hanya dicatat di dokumentasi.
with source as (

    select * from {{ source('olist', 'geolocation') }}

),

renamed as (

    select
        geolocation_zip_code_prefix      as zip_code_prefix,
        geolocation_lat                  as latitude,
        geolocation_lng                  as longitude,
        lower(trim(geolocation_city))    as city,
        upper(trim(geolocation_state))   as state
    from source

)

select * from renamed
