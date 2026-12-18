# Day 25 - Data Build Tool (dbt)

Assignment Dibimbing Batch 16 (Data Engineering) oleh Muhamad Alan Dharma.

Pipeline data memakai dbt dan PostgreSQL untuk mengubah data mentah toko online Brasil ([Olist, 2016–2018](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)) menjadi tabel yang rapi dan siap dianalisis, misalnya untuk melihat penjualan per bulan atau produk yang paling laku.

## Struktur Folder

```
.
├── seeds/                  data mentah (file CSV)
├── models/
│   ├── staging/            merapikan data
│   ├── intermediate/       meringkas data
│   └── marts/              tabel akhir siap analisis
├── tests/                  pemeriksaan kualitas data
├── macros/                 potongan SQL yang dipakai ulang
├── docker/dbt/Dockerfile   resep memasang dbt
├── docker-compose.yml      daftar program: dbt, DbGate, dbt-docs
├── profiles.yml            cara dbt masuk ke database
├── dbt_project.yml         pengaturan proyek
├── .env.example            contoh isi file .env (alamat dan password database)
└── README.md
```

## Lingkungan

| Bagian | Yang dipakai |
|--------|--------------|
| Database | PostgreSQL di [Neon](https://neon.tech), database `olist` |
| Schema | `raw`, `staging`, `intermediate`, `marts` |
| dbt | dbt Core 1.11 dengan adapter PostgreSQL, dijalankan di Docker |
| Melihat isi data | DbGate di http://localhost:25424 |
| Dokumentasi | dbt docs di http://localhost:25480 (dinyalakan setelah model dibuat) |

Alamat dan password database disimpan di file `.env` yang tidak ikut di-commit. Cara mengisinya ada di `.env.example`.

Cek sambungan dbt ke database:

```bash
docker compose run --rm dbt dbt debug
```

## Data yang Dipakai

Sembilan file CSV. Nomor 1–5 adalah tabel minimal yang diminta assignment. Semuanya sudah tersimpan di schema `raw`, dan jumlah barisnya sama dengan file aslinya.

| # | Tabel | Isinya | Jumlah baris |
|---|-------|--------|-------------:|
| 1 | `orders` | Pesanan | 99.441 |
| 2 | `order_items` | Barang di dalam pesanan | 112.650 |
| 3 | `customers` | Pelanggan | 99.441 |
| 4 | `products` | Produk | 32.951 |
| 5 | `order_payments` | Pembayaran | 103.886 |
| 6 | `order_reviews` | Ulasan dan nilai bintang dari pembeli | 99.224 |
| 7 | `sellers` | Penjual | 3.095 |
| 8 | `geolocation` | Titik lokasi untuk setiap kode pos | 1.000.163 |
| 9 | `product_category_name_translation` | Nama kategori dalam bahasa Inggris | 71 |

## Source

File `models/staging/_olist__sources.yml` mendeklarasikan sembilan tabel di schema `raw` sebagai source `olist`. Source tidak membuat atau mengubah data: ia memberi nama yang bersih (misalnya `orders` untuk tabel `olist_orders_dataset`) dan memeriksa tabel mentah sebelum diolah. Model staging membacanya dengan `{{ source('olist', 'orders') }}`.

Source hanya punya 3 pemeriksaan, sengaja sedikit: `order_id` di `orders` unik dan tidak kosong, dan setiap `customer_id` di `orders` ada di tabel `customers`. Pemeriksaan lainnya (kunci, hubungan antar tabel, nilai yang diperbolehkan) ada di staging dan mart. Jalankan dengan `docker compose run --rm dbt dbt test --select "source:olist"`. Paket `dbt_utils` (lihat `packages.yml`) dipasang dengan `dbt deps` untuk pemeriksaan di lapisan berikutnya.

Hal yang ditemukan di data mentah dan dicatat di deskripsi source:

- `order_reviews`: `review_id` dan `order_id` tidak unik (99.224 baris untuk 98.673 pesanan), jadi sengaja tidak dites unik. Dirapikan di intermediate.
- `geolocation`: 1.000.163 titik untuk 19.015 kode pos, harus dirata-ratakan.
- `customers`: 99.441 `customer_id` tetapi hanya 96.096 `customer_unique_id`.
- `products`: 610 tanpa kategori, 13 kategori tanpa terjemahan, dan kolom `product_name_lenght`, `product_description_lenght` salah eja dari sumbernya.
- `price` dan `payment_value` bertipe `double`, diubah ke `numeric` di staging. Kolom tanggal sudah bertipe `timestamp`.

## Staging: keputusan pembersihan

Sembilan model staging (view di schema `staging`), satu per tabel sumber. Jumlah barisnya sama dengan tabel mentah (sudah dicocokkan satu per satu). Staging hanya merapikan, tidak menggabungkan, tidak menghitung, dan tidak membuang baris.

| Keputusan | Alasan |
|---|---|
| Nama kolom diseragamkan (`order_purchase_timestamp` → `purchased_at`, `geolocation_lat` → `latitude`, ejaan `lenght` → `length`) | nama pendek, konsisten, dan tanggal selalu berakhiran `_at` |
| `price`, `freight_value`, `payment_value` dari `double` ke `numeric(12,2)` | uang tidak boleh bertipe desimal mengambang. Dicek: jumlah totalnya sama persis dengan raw dan tidak ada nilai dengan lebih dari 2 desimal |
| Kota dan nama kategori huruf kecil, negara bagian huruf besar, spasi pinggir dibuang | supaya penulisan yang sama dianggap sama. Hasil cek: hanya 1 baris di `geolocation` yang berubah, sisanya sudah rapi |
| Judul dan isi ulasan yang kosong dijadikan `NULL` | satu cara untuk "tidak ada isi" |
| Tanggal yang kosong dibiarkan `NULL` | pesanan yang belum dikirim memang belum punya tanggal sampai; tidak diisi tebakan |
| Tipe tanggal tidak diubah | `dbt seed` sudah membacanya sebagai `timestamp` |
| Baris aneh dibiarkan dan dicatat di deskripsi kolom | 9 pembayaran bernilai 0, 3 cara bayar `not_defined`, 4 produk berat 0, 8 pesanan `delivered` tanpa tanggal sampai, 42 titik lokasi di luar Brasil. Staging tidak menghapus data; keputusan memakainya ada di lapisan berikutnya |
| Ulasan ganda dan titik lokasi banyak per kode pos dibiarkan | dirapikan di intermediate, bukan di staging |

Pemeriksaan di staging: `order_status` hanya berisi 8 nilai yang dikenal, kunci gabungan (`order_id`, `order_item_id`) unik, serta `customer_id` dan `product_id` unik.

## Intermediate: meringkas ke satu baris per kunci

Empat model (view di schema `intermediate`). Di sinilah jumlah baris berubah, dan sengaja: tabel yang punya banyak baris per pesanan diringkas dulu, supaya bisa digabung ke mart tanpa menggandakan angka. Kalau `orders`, `order_items`, dan `order_payments` digabung langsung, hasilnya 117.601 baris (bukan 99.441) dan total pembayaran naik dari R$ 16.008.872 menjadi R$ 20.308.135 (+27%).

| Model | Dari | Menjadi | Aturan |
|---|---|---|---|
| `int_order_items_agg` | 112.650 barang | 98.666 (1 per pesanan) | jumlah barang, jumlah penjual, jumlah harga, ongkir, dan total |
| `int_order_payments_agg` | 103.886 pembayaran | 99.440 (1 per pesanan) | jumlah pembayaran, total bayar, cicilan terbanyak, dan cara bayar bernilai terbesar |
| `int_order_reviews_latest` | 99.224 ulasan | 98.673 (1 per pesanan) | 547 pesanan punya ulasan ganda; dipakai yang terbaru (waktu dibuat, lalu waktu dijawab, lalu `review_id` supaya hasilnya selalu sama) |
| `int_geolocation_zip` | 1.000.163 titik | 19.015 (1 per kode pos) | koordinat dirata-ratakan dari titik di dalam Brasil saja; kota dan negara bagian diambil yang paling sering muncul |

Dicek setelah dibangun: jumlah baris sesuai, total harga, ongkir, dan pembayaran sama persis dengan staging (jumlah barang 112.650, jumlah pembayaran 103.886, jumlah titik 1.000.163 juga sama), dan 5 kode pos yang semua titiknya di luar Brasil tetap ada barisnya dengan koordinat kosong. Pemeriksaan di intermediate: kunci tiap model unik (4 tes), yaitu pagar supaya angka tidak digandakan saat digabung.

## Mart: tabel akhir dan grain-nya

Empat tabel di schema `marts` (materialized `table`), model bintang dengan dua tabel fakta.

| Model | Grain (satu baris =) | Baris | Alasan grain |
|---|---|--:|---|
| `fct_orders` | satu pesanan | 99.441 | pesanan adalah kejadian yang dihitung (jumlah, status, lama kirim, ulasan) dan kuncinya `order_id` sudah unik |
| `fct_order_items` | satu barang di dalam pesanan | 112.650 | kategori dan produk menempel pada barang, bukan pesanan; tanpa tabel ini penjualan per kategori tidak bisa dihitung |
| `dim_customers` | satu `customer_id` | 99.441 | sama dengan kunci di `fct_orders`; orang aslinya ada di `customer_unique_id` (96.096) |
| `dim_products` | satu produk | 32.951 | keterangan produk dan kategori Inggris untuk `fct_order_items` |

Aturan yang dipakai:

- `fct_orders` dimulai dari pesanan lalu `left join` ke tiga ringkasan intermediate yang masing-masing sudah satu baris per pesanan, jadi angka tidak terhitung dobel. 775 pesanan tanpa barang, 1 tanpa pembayaran, dan 768 tanpa ulasan tetap ada barisnya; jumlah dan uang yang kosong menjadi 0, `review_score` dibiarkan kosong.
- Semua status pesanan ikut (termasuk yang dibatalkan, 2.963). Menyaring hanya yang `delivered` dilakukan di query analisis, bukan di tabel.
- `payment_total` dan `items_total` sengaja dipisah dan tidak dipaksa sama: selisihnya R$ 165.318 karena 775 pesanan punya pembayaran tanpa barang dan 249 pesanan selisih lebih dari R$ 1 (kemungkinan bunga cicilan atau voucher).
- `dim_customers`: 279 pelanggan tidak mendapat koordinat (278 kode posnya tidak ada di data lokasi, 1 koordinatnya kosong).
- `dim_products`: kategori Inggris kosong untuk 610 produk tanpa kategori dan 13 produk tanpa terjemahan.
- Tidak ada tabel dimensi penjual; `seller_id` hanya menjadi kunci di `fct_order_items`.

Pemeriksaan di mart: kunci `fct_orders`, `dim_customers`, `dim_products` unik, kombinasi (`order_id`, `order_item_id`) di `fct_order_items` unik, hubungan fakta ke dimensi, dan 2 tes singular di folder `tests/`: jumlah baris `fct_orders` harus sama dengan `stg_orders`, dan jumlah harga, ongkir, serta banyaknya barang harus sama persis antara staging dan kedua tabel fakta.

Hasil verifikasi dengan query (pesanan `delivered`): penjualan per bulan dari `fct_orders` sama persis dengan hitungan langsung dari staging untuk semua bulan (misalnya 2018-08: 6.351 pesanan, R$ 838.576,64), dan total penjualan semua kategori dari `fct_order_items` (R$ 13.221.498,11) sama dengan staging. Lima kategori terlaku: health_beauty, watches_gifts, bed_bath_table, sports_leisure, computers_accessories. Dari 96.476 pesanan yang sudah sampai, 8,11% terlambat.

## Hasil menjalankan seluruh pipeline

Perintah: `docker compose run --rm dbt dbt build` (seed, model, dan tes dalam satu alur, sesuai urutan ketergantungan). Dijalankan dari awal pada 18 Desember 2026, 4 thread, ke database Neon.

| Hasil | Jumlah |
|---|--:|
| Seed dimuat ke `raw` | 9 |
| Model view (staging dan intermediate) | 13 |
| Model tabel (mart) | 4 |
| Tes (generic dan singular) | 20 |
| **Total langkah: lolos / peringatan / error / dilewati** | **46 / 0 / 0 / 0** |
| Waktu total | 8 menit 41 detik |

Waktu per seed (baris dimuat): `geolocation` 505,7 detik (1.000.163), `order_items` 176,9 detik (112.650), `orders` 168,6 detik (99.441), `order_reviews` 158,1 detik (99.224), `order_payments` 124,3 detik (103.886), `customers` 97,4 detik (99.441), `products` 68,0 detik (32.951), `sellers` 5,3 detik (3.095), `product_category_name_translation` 5,0 detik (71). Model dan tes sesudah seed selesai dalam hitungan detik (tiap view atau tabel 1 sampai 2 detik, tiap tes kurang dari 2 detik).

Setelah seed ulang, jumlah baris di `raw` sama persis dengan sebelumnya (99.441 pesanan, 112.650 barang, 1.000.163 titik lokasi, dst.), dan total `payment_total` di `fct_orders` tetap R$ 16.008.872,12.

Catatan: hampir seluruh waktu habis di `dbt seed`, terutama `geolocation` (satu juta baris dikirim lewat internet ke Neon). Ini alasan di bagian keterbatasan bahwa tabel besar sebaiknya dimuat dengan `COPY`, bukan `dbt seed`.

## Daftar Model

Model adalah satu file SQL yang menghasilkan satu tabel atau view.

| Lapisan | Nama model | Isinya |
|---------|------------|--------|
| Staging | `stg_orders`, `stg_order_items`, `stg_customers`, `stg_products`, `stg_order_payments`, `stg_order_reviews`, `stg_sellers`, `stg_geolocation`, `stg_product_category_translation` | tabel mentah yang sudah dirapikan, 1 model per tabel |
| Intermediate | `int_order_items_agg`, `int_order_payments_agg`, `int_order_reviews_latest`, `int_geolocation_zip` | ringkasan ke satu baris per pesanan atau kode pos |
| Mart (dimension) | `dim_customers`, `dim_products` | keterangan pelanggan dan produk |
| Mart (fact) | `fct_orders`, `fct_order_items` | kejadian yang dihitung: pesanan dan barang di pesanan |

## Ringkasan Pendekatan

Alurnya seperti memasak: bahan mentah dibersihkan, diracik, lalu disajikan.

```
CSV  →  Raw  →  Staging  →  Intermediate  →  Mart
```

1. **Raw**: data asli dimuat ke database apa adanya. Sembilan file CSV dimuat langsung ke database di Neon dengan `dbt seed` ke schema `raw`. Jumlah baris setiap tabel dicocokkan dengan file CSV, dan hasilnya sama. Kode pos dibaca sebagai teks supaya angka 0 di depan tidak hilang.
2. **Staging**: data dirapikan, misalnya nama kolom dan format tanggal.
3. **Intermediate**: data diringkas atau digabung sebelum menjadi tabel akhir.
4. **Mart**: tabel akhir siap analisis. *Fact* berisi kejadian yang bisa dihitung, *dimension* berisi keterangannya.
5. **Test**: pemeriksaan otomatis bahwa datanya benar.
6. **Menjalankan**: seluruh pipeline dijalankan dari awal sampai akhir.
