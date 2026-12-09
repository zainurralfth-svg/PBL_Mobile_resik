# RESIK

## Menjalankan aplikasi dengan API lokal di HP fisik

`localhost` hanya menunjuk ke perangkat yang menjalankan aplikasi. Untuk
mengakses backend lokal dari HP, sambungkan HP dan laptop ke jaringan yang sama,
lalu jalankan backend agar menerima koneksi jaringan:

```powershell
php artisan serve --host=0.0.0.0 --port=8000
```

Di terminal lain, jalankan Flutter dengan IPv4 laptop pada jaringan tersebut:

```powershell
flutter run --dart-define=API_BASE=http://<IP-laptop>:8000
```

`API_BASE` adalah alamat server tanpa `/api`; aplikasi menambahkan `/api`
secara otomatis. Izinkan koneksi masuk TCP port 8000 di Windows Firewall pada
jaringan tepercaya. Perintah yang sama membuat browser dan HP memakai API
tersebut tanpa `adb reverse`. Jika IP laptop berubah, ganti nilainya.
