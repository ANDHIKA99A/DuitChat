# DuitChat

Aplikasi pencatat keuangan pribadi lewat chat, untuk anak muda Indonesia. Cukup ketik seperti ngobrol, misalnya "hari ini keluar 25k buat beras, bensin 50k", lalu DuitChat memecahnya jadi transaksi, menebak kategorinya, dan meminta konfirmasi sebelum disimpan.

DuitChat **bukan** dompet digital. Aplikasi ini tidak memindahkan uang, hanya mencatat.

## Download

APK Android terbaru ada di halaman **[Releases](https://github.com/ANDHIKA99A/DuitChat/releases/latest)**. Unduh file `DuitChat-<versi>.apk` (satu file untuk semua HP Android 5.0 ke atas).

Cara memasang:

1. Buka file APK yang sudah diunduh (dari notifikasi atau folder Download).
2. Kalau muncul peringatan "sumber tidak dikenal", izinkan browser atau File Manager memasang aplikasi, lalu kembali dan tekan **Pasang**.
3. Kalau Play Protect bertanya, pilih **Tetap pasang**. Aplikasi ini belum ada di Play Store, jadi Google belum mengenalnya.
4. Buka DuitChat, daftar dengan email dan password, lalu ikuti slide perkenalannya.

Versi baru dipasang di atas versi lama dengan cara yang sama. Data tidak hilang karena tersimpan di server.

## Fitur

- **Catat lewat chat**: nominal gaya sehari-hari ("25k", "4,5jt", "goceng"), beberapa transaksi dalam satu pesan, kartu konfirmasi Simpan / Edit / Batal.
- **Pemasukan dan pengeluaran terpisah** di halaman Transaksi.
- **Laporan** mingguan atau bulanan dalam bentuk teks atau PDF, dengan diagram lingkaran per kategori dan persennya.
- **Celengan kalender**: atur target dan nominal harian, lalu tanggal yang sudah disetor tercoret.
- **Dompet, transfer, aset, dan kekayaan bersih.**
- **Mode AI**: bertanya soal keuanganmu lewat chat.
- **Scan struk belanja**: foto struk, AI membaca total, toko, dan tanggalnya.
- (Versi 2) Deteksi transaksi bank otomatis.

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
5. [x] Minggu 4: celengan kalender, aset, beranda, scan struk, panduan, rilis APK pertama
6. [ ] Berikutnya: screenshot di README, saklar Mode AI, deteksi transaksi bank otomatis

## Teknologi

| Bagian | Pilihan |
| --- | --- |
| Aplikasi (Android) | [Flutter](https://flutter.dev) (bahasa Dart) |
| Database, login, penyimpanan | [Supabase](https://supabase.com) (PostgreSQL + Auth) |
| Pemanggilan AI | Supabase Edge Function, supaya API key tidak ada di aplikasi |
| Diagram & PDF | `fl_chart` dan paket `pdf` |

Flutter dipilih karena target utamanya HP Android, rencananya merilis APK, dan fitur deteksi notifikasi bank (versi 2) hanya bisa dibuat di aplikasi Android asli.

## Menyalakan AI (Gemini lewat Edge Function)

Chat tetap jalan tanpa AI, memakai kamus kata kunci. AI dipanggil untuk kata yang belum dikenal kamus, kalimat yang tidak dipahami parser (transaksi, pertanyaan, minta saran, atau obrolan soal uang), dan scan struk. Pertanyaan umum ("saldo gopay berapa?") dihitung langsung di aplikasi.

1. Jalankan `supabase/migrations/20261205000003_isi_saldo.sql` dan `20261205000004_kuota_ai.sql` di SQL Editor Supabase.
2. Buat API key di [Google AI Studio](https://aistudio.google.com/apikey), lalu simpan sebagai secret `GEMINI_API_KEY` di **Edge Functions > Secrets**.
3. Deploy fungsinya dari folder proyek (tanpa Docker):

   ```
   npx supabase login
   npx supabase functions deploy jago-ai --remote=<ref-proyek> --use-api
   ```

4. Di aplikasi, buka menu titik tiga > **Cek koneksi AI**. Semua baris harus hijau.

Model teks bawaannya `gemini-flash-lite-latest`, dengan cadangan `gemini-flash-latest` yang dikirim bersamaan kalau jawaban pertama lebih dari 3,5 detik. Model bisa diganti lewat secret `GEMINI_MODEL_CEPAT` dan `GEMINI_MODEL`. Login diperiksa dua kali: oleh gateway Supabase (Verify JWT) dan oleh fungsi kuota di database sebelum Gemini dipanggil.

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

## Beranda

- Kartu saldo besar bisa diganti lewat tombol titik tiga: total kekayaan bersih, total semua dompet, satu dompet, atau satu celengan. Pilihan disimpan di HP (bukan di server), begitu juga pilihan menyembunyikan nominal (ikon mata).
- Grafik **Arus uang**: garis pemasukan (hijau) dan pengeluaran (merah) untuk 7 hari, bulan ini, atau 6 bulan terakhir. Ketuk titik di grafik untuk melihat angkanya.

- Dompet yang namanya dikenali (BCA, BRI, BNI, Mandiri, BSI, GoPay, OVO, DANA, Jago, CIMB, Permata) memakai logo aslinya. Nama lain memakai ikon 3D sesuai tipe dompet.

Ikon 3D memakai [3dicons](https://3dicons.co) (lisensi CC0, bebas dipakai), diperkecil ke WebP 128 px supaya ukuran APK tetap kecil. Logo bank dan e-wallet diambil dari Wikimedia Commons dan merupakan merek dagang pemiliknya masing-masing. Logo hanya dipakai sebagai penanda dompet; DuitChat tidak berafiliasi dengan bank atau e-wallet tersebut. Rinciannya di `app/assets/KREDIT.md`.

## Scan struk belanja

Tombol **Scan** bulat di tengah menu bawah membuka kamera atau galeri. Foto diperkecil di HP (sisi terpanjang 1600 px), lalu dikirim ke Edge Function `jago-ai` (mode `struk`). Gemini membaca total yang dibayar, nama toko, tanggal, dan daftar barang. Hasilnya dicek dulu di form sebelum disimpan sebagai satu pengeluaran dengan sumber `struk`.

- Foto hanya diteruskan ke Gemini, tidak disimpan di Supabase.
- Satu scan memakai 1 dari 30 kuota AI harian.
- Setelah mengubah `supabase/functions/jago-ai/index.ts`, tempel ulang isinya di dashboard Supabase (Edge Functions > jago-ai > Code), lalu Deploy.

## Panduan pengguna

Saat pertama kali masuk di sebuah HP, muncul 5 slide perkenalan (bisa dilewati). Panduan lengkap berisi langkah-langkah tiap fitur ada di menu titik tiga > **Panduan**.

## Membuat APK rilis

APK yang dibagikan harus ditandatangani kunci rilis yang sama setiap versi. Kalau kuncinya berbeda, HP menolak memasang versi baru di atas versi lama.

1. Buat keystore sekali saja, simpan di luar repo, dan cadangkan (hilang = tidak bisa merilis pembaruan):

   ```
   keytool -genkey -v -keystore D:\dev\keystore\duitchat-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias duitchat
   ```

2. Salin `app/android/key.properties.example` jadi `app/android/key.properties`, lalu isi password-nya. File ini tidak ikut git.
3. Build satu APK untuk semua HP:

   ```
   flutter build apk --release --dart-define-from-file=env.json
   ```

   Hasilnya `build/app/outputs/flutter-apk/app-release.apk`. Untuk mencoba di HP sendiri, `--split-per-abi` membuat APK per jenis prosesor yang lebih kecil (pakai `app-arm64-v8a-release.apk`).

Tanpa `key.properties`, build rilis memakai kunci debug dan Gradle memberi peringatan. APK itu boleh untuk mencoba, tapi jangan dibagikan. Versi debug juga jauh lebih besar dan lambat, jangan dipakai untuk mengukur kelancaran.

## Keamanan

- File `.env` berisi rahasia (misalnya API key AI) dan **tidak boleh di-commit**. Sudah dimasukkan ke `.gitignore`.
- API key AI hanya disimpan di server, tidak pernah ditanam di aplikasi HP.
