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
4. [x] Minggu 3: sambungkan AI untuk kalimat yang tidak dikenali, laporan teks/PDF + diagram, isi saldo dompet
5. [ ] Minggu 4: celengan kalender, beranda, rapikan UI, screenshot, rilis APK

## Teknologi

| Bagian | Pilihan |
| --- | --- |
| Aplikasi (Android) | [Flutter](https://flutter.dev) (bahasa Dart) |
| Database, login, penyimpanan | [Supabase](https://supabase.com) (PostgreSQL + Auth) |
| Pemanggilan AI | Supabase Edge Function, supaya API key tidak ada di aplikasi |
| Diagram & PDF | `fl_chart` dan paket `pdf` |

Flutter dipilih karena target utamanya HP Android, rencananya merilis APK, dan fitur deteksi notifikasi bank (versi 2) hanya bisa dibuat di aplikasi Android asli.

## Menyalakan AI (Gemini lewat Edge Function)

Chat tetap jalan tanpa AI, memakai kamus kata kunci. AI hanya dipanggil untuk kata yang belum dikenal kamus, kalimat yang tidak dipahami parser, dan pertanyaan bebas. Pertanyaan umum ("saldo gopay berapa?") dihitung langsung di aplikasi.

1. Jalankan `supabase/migrations/20261205000003_isi_saldo.sql` dan `20261205000004_kuota_ai.sql` di SQL Editor Supabase.
2. Buat API key di [Google AI Studio](https://aistudio.google.com/apikey).
3. Di dashboard Supabase, buka **Edge Functions**, buat fungsi bernama `jago-ai`, lalu tempel isi `supabase/functions/jago-ai/index.ts`.
4. Di pengaturan fungsi, matikan **Verify JWT**. Fungsi ini memeriksa login sendiri lewat `auth.getUser()`.
5. Di **Edge Functions > Secrets**, tambahkan `GEMINI_API_KEY`. Model bawaannya `gemini-flash-latest`. Untuk memakai model lain, tambahkan secret `GEMINI_MODEL`.

Tiap pengguna bisa memakai AI 30 kali sehari (tabel `ai_pemakaian`). Yang dikirim ke AI hanya kalimat chat, nama kategori dan dompet, atau ringkasan angka per kategori. Catatan per transaksi tidak ikut dikirim.

## Hapus riwayat chat dan reset data

Menu titik tiga di kanan atas:

- **Hapus riwayat chat** (Beranda dan Chat): semua pesan dengan Jago dihapus, transaksi yang dicatat lewat chat tetap ada.
- **Reset data keuangan** (Beranda): semua transaksi, transfer, isi saldo, dan chat dihapus, saldo awal semua dompet jadi Rp0. Akun, daftar dompet, dan kata yang sudah diingat Jago tetap. Harus mengetik `RESET` dulu supaya tidak terhapus karena salah ketuk.

Keduanya butuh `supabase/migrations/20261205000005_hapus_reset.sql` dijalankan di SQL Editor. Penghapusan dilakukan satu fungsi database, jadi kalau gagal di tengah jalan tidak ada data yang terhapus setengah-setengah.

## Celengan kalender

Buat target (misalnya "HP baru", Rp1.500.000, Rp20.000 per hari), lalu setor tiap hari. Tanggal yang setorannya mencapai nominal harian dicoret di kalender. Tanggal terlewat bisa dirapel dengan mengetuknya. Lewat chat: "nabung 10k", "nabung 20rb hp baru pakai gopay".

- Uang yang disetor diambil dari saldo dompet, tapi **tidak** dihitung sebagai pengeluaran.
- Menghapus target mengembalikan semua setorannya ke dompet asal.
- Butuh `supabase/migrations/20261205000006_celengan_dompet.sql` dijalankan di SQL Editor.

## Aset & kekayaan bersih

Di Beranda, bagian Aset: catat emas, kendaraan, properti, investasi, atau barang lain dengan nilai perkiraan kalau dijual hari ini.

**Kekayaan bersih = saldo semua dompet + uang di celengan + nilai aset.** Belum ada fitur utang, jadi belum ada yang dikurangkan. Tanyakan ke Jago: "berapa kekayaan bersihku?". Kalau pertanyaan diteruskan ke AI, yang dikirim hanya total aset per jenis, tanpa nama asetnya.

## Membuat APK rilis yang kecil

```
flutter build apk --release --split-per-abi --dart-define-from-file=env.json
```

`--split-per-abi` membuat satu APK per jenis prosesor. Untuk HP Android sekarang pakai `app-arm64-v8a-release.apk`. Versi debug jauh lebih besar dan lambat, jangan dipakai untuk mengukur kelancaran.

## Keamanan

- File `.env` berisi rahasia (misalnya API key AI) dan **tidak boleh di-commit**. Sudah dimasukkan ke `.gitignore`.
- API key AI hanya disimpan di server, tidak pernah ditanam di aplikasi HP.
