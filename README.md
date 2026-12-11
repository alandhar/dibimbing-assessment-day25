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

## Daftar Model

Model adalah satu file SQL yang menghasilkan satu tabel atau view.

| Lapisan | Nama model | Isinya |
|---------|------------|--------|
| Staging | | |
| Intermediate | | |
| Mart (dimension) | | |
| Mart (fact) | | |

## Ringkasan Pendekatan

Alurnya seperti memasak: bahan mentah dibersihkan, diracik, lalu disajikan.

```
CSV  →  Raw  →  Staging  →  Intermediate  →  Mart
```

1. **Raw**: data asli dimuat ke database apa adanya. Sembilan file CSV dimuat dengan `dbt seed` ke schema `raw`, lalu disalin ke database di Neon. Jumlah baris setiap tabel dicocokkan, dan hasilnya sama. Kode pos dibaca sebagai teks supaya angka 0 di depan tidak hilang.
2. **Staging**: data dirapikan, misalnya nama kolom dan format tanggal.
3. **Intermediate**: data diringkas atau digabung sebelum menjadi tabel akhir.
4. **Mart**: tabel akhir siap analisis. *Fact* berisi kejadian yang bisa dihitung, *dimension* berisi keterangannya.
5. **Test**: pemeriksaan otomatis bahwa datanya benar.
6. **Menjalankan**: seluruh pipeline dijalankan dari awal sampai akhir.
