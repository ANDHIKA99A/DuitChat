# Aplikasi DuitChat (Flutter)

Kode aplikasi Android DuitChat. Penjelasan proyek lengkap ada di [README utama](../README.md).

## Menjalankan

Butuh Flutter SDK (stable) dan HP Android dengan USB debugging aktif.

```bash
cd app
flutter pub get
flutter run
```

## Struktur penting

- `lib/`: kode Dart aplikasi (titik awalnya `lib/main.dart`)
- `test/`: pengujian
- `android/`: pengaturan khusus Android (ID aplikasi `io.github.andhika99a.duitchat`)
- `web/`: versi browser, hanya untuk mencoba tampilan dengan cepat
