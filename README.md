# Day 25 - Data Build Tool (dbt)

Assignment Dibimbing Batch 16 (Data Engineering) oleh Muhamad Alan Dharma.

Pipeline data memakai dbt dan PostgreSQL untuk mengubah data mentah toko online Brasil ([Olist, 2016–2018](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)) menjadi tabel yang rapi dan siap dianalisis, misalnya untuk melihat penjualan per bulan atau produk yang paling laku.

## Alur Singkat

Alurnya seperti memasak: bahan mentah dibersihkan, diracik, lalu disajikan.

```
CSV  →  Raw  →  Staging  →  Intermediate  →  Mart
```

| Tahap | Ibaratnya | Yang dilakukan |
|-------|-----------|----------------|
| Raw | bahan mentah dari pasar | sembilan file CSV dimuat ke database apa adanya |
| Staging | bahan dicuci dan dipotong | nama kolom dan tipe data dirapikan, satu model untuk satu tabel |
| Intermediate | bahan diracik | tabel yang barisnya banyak diringkas jadi satu baris per pesanan |
| Mart | makanan siap saji | tabel akhir yang dipakai untuk analisis |

Semua model, dari data mentah sampai tabel akhir, bisa dilihat di gambar di bawah (hasil `dbt docs`). Kotak hijau adalah source, kotak biru adalah seed, model, dan tes.

![Lineage graph](docs/lineage.png)

## Struktur Folder

```
.
├── seeds/                  data mentah (file CSV)
├── models/
│   ├── staging/            merapikan data (view)
│   ├── intermediate/       meringkas data (view)
│   └── marts/              tabel akhir siap analisis (table)
├── tests/                  tes buatan sendiri (singular test)
├── macros/                 potongan SQL yang dipakai ulang
├── docs/lineage.png        gambar alur data dari dbt docs
├── docker/dbt/Dockerfile   resep memasang dbt
├── docker-compose.yml      daftar program: dbt, DbGate, dbt-docs
├── packages.yml            paket tambahan dbt (dbt_utils)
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
| Dokumentasi | dbt docs di http://localhost:25480 |

Alamat dan password database disimpan di file `.env` yang tidak ikut di-commit. Cara mengisinya ada di `.env.example`.

## Cara Menjalankan dari Awal

Yang dibutuhkan: Docker Desktop dan satu database PostgreSQL kosong di Neon.

1. Ambil proyeknya.

   ```bash
   git clone git@github.com:alandhar/dibimbing-assessment-day25.git
   cd dibimbing-assessment-day25
   ```

2. Salin `.env.example` menjadi `.env`, lalu isi dengan data database Neon (host, user, password, nama database).

   ```bash
   cp .env.example .env
   ```

3. Siapkan dbt: buat image-nya, pasang paket, lalu cek sambungan ke database.

   ```bash
   docker compose build dbt
   docker compose run --rm dbt dbt deps
   docker compose run --rm dbt dbt debug
   ```

4. Jalankan seluruh pipeline.

   ```bash
   docker compose run --rm dbt dbt build
   ```

   Perintah ini memuat 9 seed, membuat 13 view dan 4 tabel, lalu menjalankan 20 tes, semuanya sesuai urutan. Butuh sekitar 9 menit. Hampir semua waktunya habis untuk memuat CSV, terutama `geolocation` yang satu juta baris. Kalau raw sudah terisi dan ingin menjalankan modelnya saja:

   ```bash
   docker compose run --rm dbt dbt build --exclude resource_type:seed
   ```

5. Lihat dokumentasi dan lineage graph.

   ```bash
   docker compose --profile docs up -d dbt-docs
   ```

   Buka http://localhost:25480, pilih salah satu model, lalu klik ikon graph di pojok kanan bawah. Kalau sudah selesai: `docker compose stop dbt-docs`.

6. Lihat isi tabel (boleh dilewati).

   ```bash
   docker compose up -d dbgate
   ```

   Buka http://localhost:25424.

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

Data dimuat dengan `dbt seed`. Kode pos dibaca sebagai teks supaya angka 0 di depan tidak hilang.

## Source

Source adalah daftar tabel mentah yang jadi titik awal dbt. Ia tidak membuat atau mengubah data. Ia hanya memberi nama yang bersih, misalnya `orders` untuk tabel `olist_orders_dataset`, supaya model staging cukup menulis `{{ source('olist', 'orders') }}`. Daftarnya ada di `models/staging/_olist__sources.yml`.

Tesnya sengaja sedikit, hanya tiga: `order_id` di `orders` tidak ada yang kembar dan tidak kosong, dan setiap pesanan punya pelanggan. Pemeriksaan lain ada di lapisan berikutnya.

Sebelum membuat model, data mentahnya diperiksa dulu. Hal-hal yang ketemu:

- `order_reviews`: satu pesanan bisa punya lebih dari satu ulasan (99.224 baris untuk 98.673 pesanan).
- `geolocation`: satu kode pos punya banyak titik (1.000.163 titik untuk 19.015 kode pos).
- `customers`: ada 99.441 `customer_id`, tetapi orangnya hanya 96.096 (`customer_unique_id`). Satu orang bisa punya beberapa `customer_id`.
- `products`: 610 produk tidak punya kategori, 13 kategori tidak punya terjemahan, dan dua nama kolom salah eja dari sumbernya (`lenght`).
- `price` dan `payment_value` bertipe `double`. Tanggalnya sudah bertipe `timestamp`.
- Antar tabel tidak ada data yatim: setiap barang punya pesanan, produk, dan penjual, dan setiap pesanan punya pelanggan.

## Staging: Merapikan Data

Ada sembilan model staging, satu untuk setiap tabel sumber, berupa view di schema `staging`. Jumlah barisnya sama dengan tabel mentah (sudah dicocokkan satu per satu). Staging hanya merapikan. Tidak ada join, tidak ada hitungan, dan tidak ada baris yang dibuang.

| Yang dilakukan | Kenapa |
|---|---|
| Nama kolom dibuat pendek dan seragam, misalnya `order_purchase_timestamp` jadi `purchased_at`, `geolocation_lat` jadi `latitude`, dan `lenght` jadi `length` | lebih mudah dibaca. Kolom waktu selalu berakhiran `_at` |
| `price`, `freight_value`, `payment_value` diubah dari `double` ke `numeric(12,2)` | uang sebaiknya tidak disimpan sebagai desimal mengambang. Sudah dicek: total uangnya sama persis dengan sebelum diubah |
| Kota dan kategori ditulis huruf kecil, negara bagian huruf besar, spasi di pinggir dibuang | supaya tulisan yang sama dianggap sama. Ternyata datanya sudah rapi, hanya 1 baris di `geolocation` yang berubah |
| Judul dan isi ulasan yang kosong dijadikan `NULL` | supaya "tidak ada isi" hanya punya satu bentuk |
| Tanggal yang kosong tetap `NULL` | pesanan yang belum sampai memang belum punya tanggal sampai. Tidak diisi tebakan |
| Baris yang aneh dibiarkan, hanya dicatat di deskripsi | 9 pembayaran bernilai 0, 3 cara bayar `not_defined`, 4 produk berat 0, 8 pesanan `delivered` tanpa tanggal sampai, 42 titik lokasi di luar Brasil. Staging tidak menghapus data |
| Ulasan ganda dan titik lokasi yang banyak dibiarkan | dirapikan di intermediate |

## Intermediate: Meringkas Jadi Satu Baris

Di sini jumlah baris berubah, dan itu disengaja. Tabel yang punya banyak baris untuk satu pesanan diringkas dulu, supaya nanti bisa digabung tanpa menggandakan angka.

Kalau `orders`, `order_items`, dan `order_payments` digabung langsung, hasilnya 117.601 baris, bukan 99.441. Total pembayaran ikut naik dari R$ 16.008.872 jadi R$ 20.308.135 (naik 27%), padahal pembayarannya sama.

| Model | Dari | Menjadi | Cara kerjanya |
|---|---|---|---|
| `int_order_items_agg` | 112.650 barang | 98.666 pesanan | dihitung jumlah barang, jumlah penjual, jumlah harga, ongkir, dan totalnya |
| `int_order_payments_agg` | 103.886 pembayaran | 99.440 pesanan | dijumlahkan, lalu dipilih cara bayar yang nilainya terbesar |
| `int_order_reviews_latest` | 99.224 ulasan | 98.673 pesanan | kalau ada beberapa ulasan, dipakai yang terbaru |
| `int_geolocation_zip` | 1.000.163 titik | 19.015 kode pos | koordinat dirata-ratakan, hanya dari titik yang ada di Brasil |

Beberapa catatan:

- Ada 547 pesanan dengan lebih dari satu ulasan. Urutan pemilihan: waktu dibuat terbaru, lalu waktu dijawab terbaru, lalu `review_id`. Yang terakhir itu supaya hasilnya selalu sama kalau dijalankan lagi.
- Ada 2.246 pesanan yang dibayar dengan lebih dari satu jenis cara bayar, jadi harus ada aturan untuk memilih satu.
- Lima kode pos punya titik yang semuanya di luar Brasil. Barisnya tetap ada, koordinatnya dikosongkan. Kota dan negara bagian diambil yang paling sering muncul, karena satu kode pos bisa tertulis dengan beberapa ejaan kota.
- Dicek setelah dibuat: jumlah baris sesuai dan total harga, ongkir, serta pembayaran sama persis dengan staging.

## Mart: Tabel Akhir

Ada empat tabel di schema `marts` (berupa `table`). Skemanya bintang: dua tabel fakta (kejadian yang dihitung) dan dua tabel dimensi (keterangannya).

| Model | Satu baris mewakili | Baris | Kenapa begitu |
|---|---|--:|---|
| `fct_orders` | satu pesanan | 99.441 | pesanan adalah kejadian yang dihitung, dan kuncinya `order_id` sudah unik |
| `fct_order_items` | satu barang di dalam pesanan | 112.650 | kategori menempel pada barang, bukan pesanan. Tanpa tabel ini, penjualan per kategori tidak bisa dihitung |
| `dim_customers` | satu `customer_id` | 99.441 | sama dengan kunci di `fct_orders` |
| `dim_products` | satu produk | 32.951 | keterangan produk dan nama kategori Inggris untuk `fct_order_items` |

Aturan yang dipakai:

- `fct_orders` dimulai dari pesanan, lalu `left join` ke tiga tabel ringkasan di intermediate. Dengan begitu pesanan yang tidak punya barang (775), pembayaran (1), atau ulasan (768) tetap ada. Jumlah barang dan uang yang kosong jadi 0. Nilai bintang yang kosong dibiarkan kosong.
- Semua status pesanan ikut, termasuk yang dibatalkan. Memilih "hanya yang sudah sampai" dilakukan di query analisis, bukan di tabel.
- `payment_total` dan `items_total` sengaja dipisah dan tidak dipaksa sama. Selisih totalnya R$ 165.318, karena 775 pesanan punya pembayaran tanpa barang dan 249 pesanan selisihnya lebih dari R$ 1 (kemungkinan bunga cicilan atau voucher).
- 279 pelanggan tidak punya koordinat (278 kode posnya tidak ada di data lokasi, 1 koordinatnya kosong).
- Kategori Inggris kosong untuk 610 produk tanpa kategori dan 13 produk yang tidak punya terjemahan.

### Daftar Model

| Lapisan | Nama model | Isinya |
|---------|------------|--------|
| Staging | `stg_orders`, `stg_order_items`, `stg_customers`, `stg_products`, `stg_order_payments`, `stg_order_reviews`, `stg_sellers`, `stg_geolocation`, `stg_product_category_translation` | tabel mentah yang sudah dirapikan |
| Intermediate | `int_order_items_agg`, `int_order_payments_agg`, `int_order_reviews_latest`, `int_geolocation_zip` | ringkasan satu baris per pesanan atau kode pos |
| Mart (dimension) | `dim_customers`, `dim_products` | keterangan pelanggan dan produk |
| Mart (fact) | `fct_orders`, `fct_order_items` | pesanan dan barang di dalam pesanan |

## Test dan Hasilnya

Total ada 20 tes. Semuanya lolos.

| Lapisan | Jumlah | Yang diperiksa |
|---------|-------:|----------------|
| Source | 3 | `order_id` unik dan tidak kosong, setiap pesanan punya pelanggan |
| Staging | 5 | status pesanan hanya salah satu dari 8 yang dikenal, pasangan (`order_id`, `order_item_id`) unik, `customer_id` unik dan tidak kosong, `product_id` unik |
| Intermediate | 4 | kunci tiap model unik (`order_id` atau kode pos) |
| Mart | 8 | kunci `fct_orders`, `dim_customers`, `dim_products` unik, pasangan (`order_id`, `order_item_id`) di `fct_order_items` unik, fakta mengacu ke dimensi yang ada, dan dua tes singular |

Dua tes singular ada di folder `tests/`:

1. `assert_fct_orders_has_one_row_per_order.sql`: jumlah baris `fct_orders` harus sama dengan `stg_orders`. Kalau ada join yang menggandakan baris, tes ini gagal. Contohnya, kalau pembayaran digabung langsung ke pesanan, barisnya jadi 103.887, bukan 99.441.
2. `assert_order_money_matches_staging.sql`: jumlah harga, ongkir, dan banyaknya barang harus sama persis antara staging dan kedua tabel fakta. Kalau ada baris yang hilang atau terhitung dobel, tes ini gagal.

Cara membaca hasil tes: tes dbt adalah query yang mencari baris yang melanggar aturan. Kalau tidak ada baris yang ketemu, tes lolos. Pada proyek ini semuanya lolos karena datanya sudah diperiksa dulu sebelum modelnya dibuat. Tes ini lebih berfungsi sebagai penjaga: kalau nanti data dimuat ulang atau modelnya diubah dan ada yang rusak, langsung ketahuan.

Menjalankan tes saja:

```bash
docker compose run --rm dbt dbt test
```

## Hasil Menjalankan Pipeline

Perintah: `docker compose run --rm dbt dbt build`, dijalankan dari awal pada 18 Desember 2026 dengan 4 thread ke database Neon.

| Hasil | Jumlah |
|---|--:|
| Seed dimuat ke `raw` | 9 |
| Model view (staging dan intermediate) | 13 |
| Model tabel (mart) | 4 |
| Tes | 20 |
| Langkah lolos / peringatan / error / dilewati | 46 / 0 / 0 / 0 |
| Waktu total | 8 menit 41 detik |

Waktu memuat tiap seed: `geolocation` 505,7 detik, `order_items` 176,9 detik, `orders` 168,6 detik, `order_reviews` 158,1 detik, `order_payments` 124,3 detik, `customers` 97,4 detik, `products` 68,0 detik, `sellers` 5,3 detik, dan `product_category_name_translation` 5,0 detik. Sesudah seed selesai, model dan tes hanya butuh beberapa detik.

Setelah dimuat ulang, jumlah baris di `raw` sama persis dengan sebelumnya, dan total `payment_total` di `fct_orders` tetap R$ 16.008.872,12.

## Memeriksa Hasilnya dengan Query

Hasil mart dicek dengan dua query, lalu dicocokkan dengan hitungan langsung dari staging. Angkanya sama.

Penjualan per bulan (pesanan yang sudah `delivered`):

```sql
select purchase_month, count(*) as pesanan, round(sum(items_price), 2) as penjualan
from marts.fct_orders
where order_status = 'delivered'
group by purchase_month
order by purchase_month;
```

Tiga bulan terbaik: 2017-11 (7.289 pesanan, R$ 987.765,37), 2018-05 (6.749 pesanan, R$ 977.544,69), dan 2018-04 (6.798 pesanan, R$ 973.534,09).

Penjualan per kategori produk:

```sql
select coalesce(p.category_name_english, p.category_name, 'tanpa kategori') as kategori,
       count(*) as barang,
       round(sum(f.price), 2) as penjualan
from marts.fct_order_items f
join marts.dim_products p using (product_id)
where f.order_status = 'delivered'
group by 1
order by penjualan desc
limit 5;
```

| Kategori | Barang | Penjualan (R$) |
|---|--:|--:|
| health_beauty | 9.465 | 1.233.131,72 |
| watches_gifts | 5.859 | 1.166.176,98 |
| bed_bath_table | 10.953 | 1.023.434,76 |
| sports_leisure | 8.431 | 954.852,55 |
| computers_accessories | 7.644 | 888.724,61 |

Total penjualan semua kategori (R$ 13.221.498,11) sama dengan hitungan dari staging. Beberapa angka lain dari `fct_orders`: dari 96.476 pesanan yang sudah sampai, 6,77% terlambat (sampai sesudah hari perkiraan). Rata-rata lama kirim 12,5 hari, dan rata-rata bintang ulasan 4,09.

## Dokumentasi dan Lineage

Semua model dan kolom punya deskripsi di file YAML (`_olist__sources.yml`, `_olist__models.yml`, `_intermediate__models.yml`, `_marts__models.yml`). Dokumentasinya dibuat dengan `dbt docs generate` lalu ditampilkan dengan `dbt docs serve`, dan gambar alur datanya ada di bagian atas README.

Satu hal yang kelihatan di gambar: sembilan kotak biru paling atas adalah seed, dan kotak hijau di bawahnya adalah source. Keduanya menunjuk ke tabel yang sama di database, tetapi dbt tidak tahu itu, jadi di gambar keduanya tidak tersambung.

## Praktik yang Dipakai

- Struktur folder dipisah per lapisan (`staging`, `intermediate`, `marts`), dan tiap lapisan punya satu file YAML untuk deskripsi dan tes.
- Nama model mengikuti awalan: `stg_`, `int_`, `dim_`, `fct_`. Dari namanya sudah kelihatan modelnya ada di lapisan mana.
- Satu file untuk satu model, satu tujuan untuk setiap lapisan. Staging hanya merapikan, intermediate hanya meringkas, mart hanya menyajikan.
- Semua keterkaitan antar model memakai `source()` dan `ref()`. Tidak ada nama tabel yang ditulis langsung, jadi dbt bisa mengurutkan sendiri dan menggambar lineage.
- Materialization disesuaikan: staging dan intermediate berupa view (ringan dan selalu terbaru), mart berupa table (cepat dibaca untuk analisis).
- Tes dan dokumentasi ditulis bersamaan dengan modelnya, bukan di akhir.
- Setiap model diperiksa dengan membandingkan jumlah baris dan total uang dengan lapisan sebelumnya.
- Alamat dan password database tidak ditulis di kode. Semuanya dibaca dari `.env` yang tidak ikut di-commit.
- Dijalankan di Docker, jadi lingkungannya sama di komputer mana pun.
- Perubahan di-commit per lapisan, supaya gampang ditelusuri.

## Keterbatasan dan Rencana Pengembangan

Keterbatasan yang ada sekarang:

- Data mentah dimuat dengan `dbt seed`. Cara ini sederhana, tetapi lambat untuk file besar (`geolocation` butuh sekitar 8,5 menit) dan CSV-nya ikut tersimpan di git. Untuk data yang lebih besar, `COPY` atau skrip Python lebih tepat.
- Seed dan source belum tersambung di lineage graph (lihat penjelasan di atas).
- Tes baru dijalankan pada data yang bersih. Belum diuji dengan data yang sengaja dirusak untuk memastikan tesnya benar-benar bisa gagal. Yang sudah dicek hanya hitungannya: kalau satu join menggandakan baris, jumlah barisnya memang berbeda.
- Belum ada tabel dimensi penjual (`seller_id` hanya jadi kunci di `fct_order_items`) dan belum ada dimensi tanggal.
- Hanya ada satu lingkungan (`dev`), dan aturan nama schema membuat nama schema selalu persis seperti yang ditulis. Kalau nanti ada lingkungan produksi di database yang sama, namanya bisa bertabrakan.
- Semua model dibuat ulang setiap kali dijalankan. Belum ada model incremental, jadi kalau datanya bertambah banyak akan makin lama.
- Pemisahan titik di dalam Brasil memakai batas kasar (lintang −34 sampai 6, bujur −74 sampai −34), bukan batas wilayah yang tepat.
- Nilai uang tetap dalam real Brasil (BRL), tidak dikonversi.
- Tidak ada penjadwalan. Pipeline dijalankan manual.

Rencana pengembangan:

- Memuat tabel besar dengan `COPY`, dan menyisakan `dbt seed` hanya untuk tabel kecil seperti terjemahan kategori.
- Menambah `dim_sellers` dan `dim_date`.
- Menjadikan `fct_order_items` model incremental kalau datanya terus bertambah.
- Menambah tes yang lebih ketat (misalnya rentang nilai dan kesegaran data) dan mengujinya dengan data rusak.
- Menjalankan `dbt build` otomatis dengan CI setiap ada perubahan, dan menjadwalkannya, misalnya dengan Airflow atau cron.
- Menambah dashboard di atas tabel mart.

## Refleksi

### 1. Bagian mana yang paling membuat saya paham pentingnya modularisasi dan kualitas data?

Bagian intermediate dan mart, saat tabel mulai digabung. Waktu pesanan, barang, dan pembayaran digabung langsung, hasilnya 117.601 baris, padahal pesanannya cuma 99.441. Total pembayaran ikut naik 27% (dari R$ 16,0 juta jadi R$ 20,3 juta). Query-nya jalan tanpa error, angkanya saja yang salah. Penyebabnya satu pesanan bisa punya banyak barang dan banyak pembayaran, jadi barisnya berlipat.

Dari situ saya paham kenapa pipeline dipisah per lapisan:

- Staging hanya merapikan, jadi jumlah barisnya harus sama dengan data mentah.
- Intermediate meringkas jadi satu baris per pesanan sebelum digabung.
- Mart baru menggabungkan tabel yang sudah satu baris per pesanan.

Kalau ada angka yang janggal, saya tahu harus mencarinya di lapisan mana. Test menjaga hasilnya: dua test singular memastikan jumlah baris `fct_orders` sama dengan `stg_orders`, dan total uangnya sama dengan data sumber.

Pengaruhnya ke dataset akhir: `fct_orders` tepat 99.441 baris, total uangnya sama dengan sumber, dan masalah di data (ulasan ganda, lokasi di luar Brasil, pesanan tanpa barang) ditangani di satu tempat, jadi semua orang yang memakai tabel ini mendapat angka yang sama.

### 2. Insight apa yang membuat saya sadar bahwa pipeline bukan hanya soal menulis SQL?

Menulis SQL-nya ternyata bagian yang paling sebentar. Yang saya sadari:

- **Periksa data dulu.** Keputusan seperti memakai ulasan terbaru dan memilih cara bayar utama datang dari temuan di data, bukan dari SQL.
- **Test lolos belum tentu berarti benar.** Test di proyek ini lolos karena datanya sudah diperiksa dulu. Fungsinya menjaga kalau nanti ada yang berubah. Test saya juga belum diuji dengan data yang sengaja dirusak.
- **Dokumentasi mencatat yang tidak kelihatan dari kode**, misalnya kenapa `payment_total` tidak selalu sama dengan `items_total`, atau kenapa 610 produk tidak punya kategori. Semua kolom sudah saya beri deskripsi, jadi orang lain tidak perlu menebak.
- **Best practices bikin pipeline bisa dirawat orang lain**: struktur folder, penamaan, `ref()` dan `source()`, password di `.env`, dan README. Orang lain cukup menjalankan `dbt build` untuk mendapat hasil yang sama.
- **Menjalankan dari awal sampai akhir menunjukkan masalah yang tidak kelihatan di SQL**, seperti memuat satu juta baris dengan `dbt seed` yang butuh hampir 8,5 menit.

Jadi pipeline yang baik bukan hanya SQL yang benar hari ini, tetapi juga punya test, dokumentasi, dan aturan yang sama supaya tetap benar ketika data atau orangnya berubah.
