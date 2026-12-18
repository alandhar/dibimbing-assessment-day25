-- INTERMEDIATE 4: SATU baris per kode pos (19.015 kode pos) dari 1 juta titik koordinat.
-- Koordinat dirata-ratakan, tapi hanya titik yang berada di dalam Brasil (42 titik di luar diabaikan;
-- 5 kode pos yang semua titiknya di luar Brasil mendapat koordinat kosong, barisnya tetap ada).
-- Kota dan negara bagian diambil yang paling sering muncul, karena satu kode pos bisa tertulis dengan
-- beberapa ejaan kota (8.555 kode pos) dan 8 kode pos punya lebih dari satu negara bagian.
with points as (

    select
        *,
        latitude between -34 and 6 and longitude between -74 and -34 as in_brazil
    from {{ ref('stg_geolocation') }}

)

select
    zip_code_prefix,
    count(*)                                        as point_count,
    avg(latitude)  filter (where in_brazil)         as latitude,
    avg(longitude) filter (where in_brazil)         as longitude,
    mode() within group (order by city)             as city,
    mode() within group (order by state)            as state
from points
group by zip_code_prefix
