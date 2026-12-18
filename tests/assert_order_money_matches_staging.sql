-- Tes singular: jumlah harga, ongkir, dan banyaknya barang harus sama persis antara staging
-- (sumber) dan kedua tabel fakta. Selisih berarti ada baris yang hilang atau terhitung dobel.
-- Tes lulus kalau query ini tidak mengembalikan baris.
with staging as (
    select count(*) as items, sum(price) as price, sum(freight_value) as freight
    from {{ ref('stg_order_items') }}
),

items_fact as (
    select count(*) as items, sum(price) as price, sum(freight_value) as freight
    from {{ ref('fct_order_items') }}
),

orders_fact as (
    select sum(item_count) as items, sum(items_price) as price, sum(freight_total) as freight
    from {{ ref('fct_orders') }}
)

select
    staging.items as staging_items,
    items_fact.items as fct_order_items_items,
    orders_fact.items as fct_orders_items
from staging
cross join items_fact
cross join orders_fact
where staging.items <> items_fact.items
   or staging.price <> items_fact.price
   or staging.freight <> items_fact.freight
   or staging.items <> orders_fact.items
   or staging.price <> orders_fact.price
   or staging.freight <> orders_fact.freight
