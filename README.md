# DuitChat

Aplikasi pencatat keuangan pribadi lewat chat, untuk anak muda Indonesia. Cukup ketik seperti ngobrol, misalnya "hari ini keluar 25k buat beras, bensin 50k", lalu DuitChat memecahnya jadi transaksi, menebak kategorinya, dan meminta konfirmasi sebelum disimpan.

DuitChat **bukan** dompet digital. Aplikasi ini tidak memindahkan uang, hanya mencatat.

> Status: **tahap awal**. Yang sudah ada baru prototipe tampilan (HTML) untuk menguji alur. Aplikasi aslinya belum dibuat.

## Fitur yang direncanakan

- **Catat lewat chat**: nominal gaya sehari-hari ("25k", "4,5jt", "goceng"), beberapa transaksi dalam satu pesan, kartu konfirmasi Simpan / Edit / Batal.
- **Pemasukan dan pengeluaran terpisah** di halaman Transaksi.
- **Laporan** mingguan atau bulanan dalam bentuk teks atau PDF, dengan diagram lingkaran per kategori dan persennya.
- **Celengan kalender**: atur target dan nominal harian, lalu tanggal yang sudah disetor tercoret.
- **Dompet, transfer, aset, dan kekayaan bersih.**
- **Mode AI**: bertanya soal keuanganmu lewat chat.
- (Versi 2) Deteksi transaksi bank otomatis dan scan struk.

## Mencoba prototipe

Butuh [Node.js](https://nodejs.org) versi berapa pun yang masih didukung.

```bash
node prototype/serve.js
```

Lalu buka http://localhost:5173 di browser. Supaya tampilannya seperti di HP, buka DevTools (F12) lalu aktifkan mode perangkat. Data tersimpan di browser saja (localStorage). Tekan "Isi data contoh" di Beranda untuk melihat semua bagian terisi.

Alasan desain dan batasan prototipe ada di [prototype/CATATAN-DESAIN.md](prototype/CATATAN-DESAIN.md).

## Struktur folder

```
DuitChat/
├── app/                Aplikasi Flutter (Android)
├── prototype/          Prototipe tampilan (HTML + server statis kecil)
├── supabase/
│   └── migrations/     Skema database (tabel, RLS) dan kategori bawaan, dijalankan berurutan
├── .env.example        Contoh variabel lingkungan (salin jadi .env)
└── README.md
```

## Rencana pengerjaan

1. [x] Buat repo: README, `.gitignore`, `.env.example`
2. [x] Minggu 1: login, tabel database, input manual, halaman Transaksi
3. [x] Minggu 2: halaman chat, parser kamus kata kunci, kartu konfirmasi
4. [ ] Minggu 3: sambungkan AI untuk kalimat yang tidak dikenali, laporan teks/PDF + diagram
5. [ ] Minggu 4: celengan kalender, beranda, rapikan UI, screenshot, rilis APK

## Teknologi

| Bagian | Pilihan |
| --- | --- |
| Aplikasi (Android) | [Flutter](https://flutter.dev) (bahasa Dart) |
| Database, login, penyimpanan | [Supabase](https://supabase.com) (PostgreSQL + Auth) |
| Pemanggilan AI | Supabase Edge Function, supaya API key tidak ada di aplikasi |
| Diagram & PDF | `fl_chart` dan paket `pdf` |

Flutter dipilih karena target utamanya HP Android, rencananya merilis APK, dan fitur deteksi notifikasi bank (versi 2) hanya bisa dibuat di aplikasi Android asli.

## Keamanan

- File `.env` berisi rahasia (misalnya API key AI) dan **tidak boleh di-commit**. Sudah dimasukkan ke `.gitignore`.
- API key AI hanya disimpan di server, tidak pernah ditanam di aplikasi HP.
