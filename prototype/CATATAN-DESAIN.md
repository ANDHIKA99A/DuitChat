# Catatan desain prototipe DuitChat

Prototipe ini dipakai untuk melihat dan menguji alur, bukan aplikasi final. Isinya satu file HTML, datanya disimpan di browser (localStorage), dan belum ada akun, server, atau AI sungguhan.

Cara membuka: jalankan `node prototype/serve.js`, lalu buka http://localhost:5173.

## Design Read

Arah prototipe: aplikasi pencatat keuangan di HP untuk mahasiswa dan pekerja muda Indonesia, gayanya **lembut dan manis**, dengan header hijau sage dan maskot celengan ayam.
Dial: **ENERGY 3 / RHYTHM 2 / MOTION 2**.

Ini revisi ketiga. Pemilik proyek mengirim screenshot aplikasi pencatat keuangan berwarna hijau dan minta gaya serta fiturnya mirip. Yang diambil hanya **bahasa tata letaknya**: header hijau dengan sudut bawah membulat, pill di header, angka besar dengan tombol mata, kartu kecil yang bisa digeser, dan kartu Mode AI yang menumpuk di tepi header. Nama, maskot, ikon, warna persis, dan isi tetap milik DuitChat sendiri, jadi ini bukan tiruan aplikasi itu.

## Fitur yang ditambah di revisi ini

| Fitur | Cara kerja di prototipe |
| --- | --- |
| **Dompet** (Cash, bank, e-wallet) | Tiap transaksi masuk ke satu dompet. Saldo dompet = saldo awal + pemasukan − pengeluaran ± transfer. Chat mengenali nama dompet ("kopi 18k pakai gopay"). Jika dompet belum dibuat, transaksi dicatat ke dompet bawaan dan kartunya memberi tahu. Dompet yang masih punya transaksi tidak bisa dihapus. |
| **Transfer antar dompet** | Lewat tombol Transfer atau chat ("transfer 100k dari bca ke gopay", "tarik tunai 50k dari bca"). Transfer tidak dihitung sebagai pemasukan atau pengeluaran. |
| **Aset & kekayaan bersih** | Aset (emas, kendaraan, properti, investasi) dicatat dengan nilai perkiraan. Kekayaan bersih = total semua dompet + total aset. |
| **Saklar Mode AI** | Aktif: tombol tengah membuka Chat, dan Jago menjawab pertanyaan. Mati: tombol tengah berubah jadi "Catat" (form manual), chat tetap mencatat dari kamus tapi tidak menjawab pertanyaan. |
| **Tanya AI** | "kategori apa paling boros bulan ini?", "saldo gopay berapa?", "berapa kekayaan bersihku?", "berapa habis buat jajan bulan ini?", "rata-rata pengeluaran minggu ini?". Jawabannya dihitung dari catatan dengan aturan sederhana, dan tiap jawaban menyebutkan hal ini. Di aplikasi asli, pertanyaan bebas dijawab AI. |

## Alasan tiap keputusan

| Keputusan | Alasan |
| --- | --- |
| Hijau sage `#4A7642` untuk header dan tombol utama | Mengikuti arah dari screenshot yang dikirim: hijau yang lebih kalem dan lembut daripada hijau tua sebelumnya. Kontras dengan teks putih 5,3:1. Teks kecil di header memakai `#F0F6EC` (4,8:1). |
| Latar kartu kecil dan pill di header: hijau gelap transparan | Kalau memakai putih transparan, teks putih hanya 3,8:1 (gagal). Dengan hijau gelap, kontrasnya 7,3:1. |
| Latar halaman `#F4F6F1` (abu kehijauan), kartu putih | Satu keluarga dengan sage dan lebih tenang daripada krem yang dulu. Kartu putih tetap terpisah dari latar. |
| Font hanya **Plus Jakarta Sans**, judul tebal 800 | Screenshot acuan memakai sans tebal yang bersih. Fredoka dibuang supaya hanya ada satu font. Plus Jakarta Sans dibuat di Jakarta dan tetap ramah dibaca. |
| Maskot **Jago** tetap dipakai, sekarang di header dan kartu Mode AI | Posisinya sama dengan maskot di aplikasi acuan (kanan header), tapi karakternya milik DuitChat: celengan ayam yang nyambung dengan fitur celengan. |
| Pill Kekayaan bersih / Bulan ini / Celengan | Ketiganya mengganti isi header, jadi angka utama bisa dilihat tanpa pindah halaman. Semuanya berfungsi. |
| Kartu kecil yang bisa digeser + titik | Menampung empat ringkasan (dompet, aset, masuk, keluar) tanpa memanjangkan header. Titiknya mengikuti posisi geser. Tiap kartu bisa diketuk dan membawa ke bagian terkait. |
| Bayangan hanya di kartu Mode AI, tombol Manual, tombol Chat, tombol + dan dialog | Bayangan hanya untuk elemen yang benar-benar menumpuk di atas elemen lain. Kartu Mode AI menimpa tepi header, jadi butuh bayangan supaya terbaca sebagai lapisan di atasnya. |
| Saklar Mode AI dengan tulisan "AI aktif" / "AI mati" | Status tidak hanya ditunjukkan lewat warna saklar. Saklar memakai `role="switch"` sehingga bisa dipakai dengan keyboard dan pembaca layar. |
| Warna peach hanya untuk kotak total pengeluaran | Sisa warna peach dari revisi sebelumnya diganti dengan sage/mint supaya palet tetap 2 warna inti + 1 aksen kuning. |
| Aksen kuning `#F2B53A` | Tetap hanya untuk koin, garis coretan kalender, dan ujung progress bar. Semuanya berhubungan dengan uang yang terkumpul. |
| Ikon dompet dibuat umum (uang, gedung bank, HP), bukan logo bank | Logo BCA, GoPay, dan lain-lain adalah merek orang lain dan tidak boleh dipakai tanpa izin. |
| Motif gerigi struk dan cap "Tercatat" | Tetap dipakai, karena aplikasi ini aplikasi *pencatat*. |
| Gerakan: pesan baru muncul pelan, garis coretan tergambar saat tanggal tercoret, saklar bergeser | Animasinya singkat, hanya jalan sekali, dan dimatikan jika `prefers-reduced-motion` aktif. |

## Yang sengaja tidak dibuat

- **Scan struk** dan **deteksi transaksi BCA otomatis**: butuh AI pembaca gambar dan izin notifikasi HP, jadi tidak bisa dibuat jujur di prototipe web. Keduanya ditulis di bagian "Belum ada di prototipe ini".
- **Periode gajian sendiri**: tidak dipilih di revisi ini.
- Logo: nama "DuitChat" ditulis sebagai teks saja sampai logo asli ditentukan. Jago adalah maskot, bukan logo.
- Foto profil, nama pengguna, dan notifikasi: belum ada login, jadi tidak ada isinya. Sapaan di header memakai waktu (pagi/siang/sore/malam), bukan nama.
- Angka di layar: semua dihitung dari data yang kamu masukkan. "Isi data contoh" menambah dompet, transaksi, transfer, aset, dan target celengan contoh yang diberi label, dan semuanya bisa dihapus.

## Batasan parser chat (prototipe)

- Kamus kata kunci: satu kata/frasa dicocokkan ke satu kategori. Koreksi lewat Edit disimpan ke kamus pribadi.
- Kata yang tidak dikenal masuk "Lainnya" dengan catatan. Di aplikasi asli, kata seperti ini dikirim ke AI.
- Angka tanpa satuan di bawah 1000 dianggap ribuan ("bensin 50" jadi Rp50.000), dan kartunya menjelaskan anggapan ini.
- Dompet hanya terbaca kalau namanya disebut di bagian kalimat yang sama ("kopi 18k pakai gopay, bensin 50k": kopi ke GoPay, bensin ke dompet bawaan). Dompet bisa diganti lewat Edit sebelum disimpan.
- Tanya AI hanya mengenali pola pertanyaan tertentu. Pertanyaan lain dijawab dengan contoh pertanyaan yang bisa dicoba.
