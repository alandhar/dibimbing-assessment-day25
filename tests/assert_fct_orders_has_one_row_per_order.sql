-- Tes singular: fct_orders harus punya jumlah baris yang SAMA dengan stg_orders (satu baris per pesanan).
-- Kalau satu join menggandakan baris, jumlahnya bertambah dan tes ini gagal.
-- Tes lulus kalau query ini tidak mengembalikan baris.
with staging as (
    select count(*) as n from {{ ref('stg_orders') }}
),

fact as (
    select count(*) as n from {{ ref('fct_orders') }}
)

select
    staging.n as staging_rows,
    fact.n    as fact_rows
from staging
cross join fact
where staging.n <> fact.n
