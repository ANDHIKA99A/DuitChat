# Aplikasi DuitChat (Flutter)

Kode aplikasi Android DuitChat. Penjelasan proyek lengkap ada di [README utama](../README.md).

## Menjalankan

Butuh Flutter SDK (stable), HP Android dengan USB debugging aktif, dan proyek Supabase yang sudah menjalankan file di `../supabase/migrations/`.

1. Salin `env.example.json` menjadi `env.json`, lalu isi `SUPABASE_URL` dan `SUPABASE_PUBLISHABLE_KEY` dari dashboard Supabase (Project Settings → API Keys). File `env.json` tidak ikut di-commit.
2. Jalankan:

```bash
cd app
flutter pub get
flutter run --dart-define-from-file=env.json
```

Kalau `--dart-define-from-file` lupa ditulis, aplikasi menampilkan layar "Pengaturan Supabase belum ada".

## Struktur penting

- `lib/`: kode Dart aplikasi (titik awalnya `lib/main.dart`)
- `test/`: pengujian
- `android/`: pengaturan khusus Android (ID aplikasi `io.github.andhika99a.duitchat`)
- `web/`: versi browser, hanya untuk mencoba tampilan dengan cepat
