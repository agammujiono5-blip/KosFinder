# Checklist Screenshot

Simpan semua gambar di folder `screenshots/` dengan nama di bawah. Isi kolom
"Ada?" setelah diambil dari emulator/perangkat.

| # | Nama file | Layar / Kondisi | Ada? |
|---|---|---|---|
| 1 | `01_splash.png` | Splash (logo KosFinder) | ☐ |
| 2 | `02_onboarding.png` | Onboarding | ☐ |
| 3 | `03_login.png` | Login (kosong + validasi) | ☐ |
| 4 | `04_register.png` | Registrasi | ☐ |
| 5 | `05_beranda.png` | Beranda berisi daftar kos | ☐ |
| 6 | `06_filter.png` | Filter harga/kategori/fasilitas | ☐ |
| 7 | `07_detail.png` | Detail kos | ☐ |
| 8 | `09_cari_lokasi.png` | Cari Lokasi + hasil geocoding | ☐ |
| 9 | `10_kos_saya.png` | Kos yang Saya Simpan (gabungan daftar simpanan) | ☐ |
| 10 | `10a_booking.png` | Booking Kos: daftar booking + ringkasan total | ☐ |
| 11 | `10b_booking_form.png` | Booking Kos: form tambah/ubah booking | ☐ |
| 12 | `11_profil.png` | Profil & pengaturan | ☐ |
| 13 | `07a_buka_website.png` | Job 7a: browser terbuka | ☐ |
| 14 | `07b_buka_maps.png` | Job 7b: aplikasi peta terbuka | ☐ |
| 15 | `07c_bagikan.png` | Job 7c: sheet bagikan | ☐ |
| 16 | `07e_deeplink_detail.png` | Job 7e: detail setelah `adb … kosfinder://kos/seed-01` | ☐ |
| 17 | `11a_loading.png` | Job 11: FutureBuilder loading | ☐ |
| 18 | `11b_error.png` | Job 11: FutureBuilder error (baseUrl salah/offline) | ☐ |
| 19 | `11c_kosong.png` | Job 11: alamat tidak ditemukan | ☐ |
| 20 | `11d_data.png` | Job 11: daftar hasil | ☐ |
| 21 | `overflow_320.png` | (opsional) layar 320 px tanpa garis kuning-hitam | ☐ |
| 22 | `overflow_412.png` | (opsional) layar 412 px tanpa garis kuning-hitam | ☐ |

## Cara mengambil

```bash
flutter devices                      # pastikan emulator/perangkat terdeteksi
flutter run                          # lalu ambil lewat tombol screenshot emulator
adb exec-out screencap -p > screenshots/05_beranda.png   # alternatif via adb
```

Sambungkan kabel / emulator dulu; tanpa perangkat tangkapan layar tidak bisa
diambil otomatis.
