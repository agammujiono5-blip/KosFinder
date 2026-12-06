# KosFinder — Aplikasi Pencarian Kos di Sekitar Kampus

Proyek Akhir mata kuliah **TIN6145 — Pemrograman Aplikasi Perangkat Bergerak**
(Universitas Negeri Yogyakarta), dibangun dengan **Flutter** dan **Firebase**.

| | |
|---|---|
| **Nama aplikasi** | KosFinder (`kosfinder`) |
| **Kelas / Kelompok** | Teknologi INformasi J |
| **Anggota 1** | Muhammad Agam M (44) |
| **Kampus acuan** | Universitas Negeri Yogyakarta (UNY) |

> KosFinder membantu mahasiswa mencari kos di sekitar kampus: daftar dan
> pencarian kos, filter harga/kategori/fasilitas, detail kos dengan peta,
> favorit, serta berbagi info kos lewat implicit intent.

---

## Daftar Isi

1. [Fitur Utama](#1-fitur-utama)
2. [Teknologi & Package](#2-teknologi--package)
3. [Struktur Folder](#3-struktur-folder)
4. [Cara Menjalankan](#4-cara-menjalankan)
5. [Konfigurasi Firebase](#5-konfigurasi-firebase)
6. [Akun Uji Coba](#6-akun-uji-coba)
7. [Pemetaan Modul → File → Layar](#7-pemetaan-modul--file--layar)
8. [Catatan Konfigurasi API](#8-catatan-konfigurasi-api)
9. [Panduan Uji Error Job 11](#9-panduan-uji-error-job-11)
10. [Pemeriksaan Overflow](#10-pemeriksaan-overflow)
11. [Screenshot & Pengujian Perangkat](#11-screenshot--pengujian-perangkat)
12. [Sumber Eksternal](#12-sumber-eksternal)

---

## 1. Fitur Utama

- **Splash & Onboarding** — merek KosFinder lalu pengenalan singkat aplikasi.
- **Login / Registrasi** — Firebase Authentication (email & kata sandi), fitur
  "Ingat saya" untuk menyimpan email, dan lupa kata sandi.
- **Beranda** — daftar kos berupa kartu, pencarian nama/alamat, dan filter.
- **Filter** — rentang harga (slider), kategori (Putri/Pria/Campur), dan
  fasilitas; hasil filter dikembalikan ke Beranda dan disimpan otomatis.
- **Detail Kos** — foto, harga, fasilitas, nomor HP pemilik (data Google
  Maps), tombol favorit, dan tombol **Telepon**, **WhatsApp**, **Buka di
  Maps**, serta **Bagikan**.
- **Kos yang Saya Simpan** — satu halaman untuk semua kos yang ditandai
  pengguna (ikon bookmark di Beranda/Detail). Tersimpan di Firestore
  (`users/{uid}/favorites`) + cache lokal, bisa dicari, diringkas total
  sewanya, dan dihapus dari simpanan.
- **Booking Kos** — pemesanan kos langsung dari aplikasi dengan CRUD lengkap:
  buat booking (pilih kos, nomor kamar, tanggal masuk, durasi, catatan),
  lihat daftar + total biaya, ubah, ubah status (Aktif/Selesai/Dibatalkan),
  dan hapus. Data di Firestore (`users/{uid}/bookings`) + cache sqflite;
  setiap pengguna hanya mengelola booking miliknya sendiri.
- **Cari Lokasi** — geocoding alamat memakai REST API Nominatim/OpenStreetMap.
- **Ganti Lokasi** — patokan lokasi "Lokasi kamu" di Beranda bisa diganti ke
  kampus lain atau titik pilihan di Google Maps (disimpan di
  SharedPreferences).
- **Profil & Pengaturan** — ubah profil, ganti lokasi, tema gelap/terang, dan
  keluar.
- **Deep Link** — `kosfinder://kos/<id>` dan `https://kosfinder.app/kos/<id>`
  membuka langsung Detail Kos.
- **Mode offline** — bila Firebase belum siap, aplikasi tetap berjalan memakai
  8 data kos contoh (`lib/utils/kos_contoh.dart`).

---

## 2. Teknologi & Package

| Kebutuhan | Package |
|---|---|
| State management (Job 9) | `provider` |
| Firebase Auth & Firestore | `firebase_core`, `firebase_auth`, `cloud_firestore` |
| Penyimpanan lokal (Job 10) | `shared_preferences`, `sqflite` |
| Geocoding REST (Job 11) | `http` |
| Implicit intent (Job 7) | `url_launcher`, `share_plus` |
| Deep link (Job 7e) | `app_links` |
| Font | `google_fonts` (Poppins) |
| Format angka/tanggal | `intl` |
| Konfigurasi API (`.env`) | `flutter_dotenv` |

Versi lengkap ada di [`pubspec.yaml`](pubspec.yaml).

---

## 3. Struktur Folder

```
lib/
├── config/       # app_config.dart, app_theme.dart, firebase_config.dart
├── models/       # kos, booking, user_profile, geo_result, kos_filter,
│                 # lokasi_kampus
├── services/     # auth, kos, booking, local_db (sqflite), prefs, geocoding,
│                 # intent (Job 7), deep_link, navigation
├── providers/    # auth, kos, favorite, booking, settings (Job 9)
├── screens/      # splash, onboarding, login, register, home, filter,
│                 # detail, favorites (kos yang saya simpan), booking,
│                 # booking form, cari lokasi, ganti lokasi, profil, dst.
├── widgets/      # komponen reusable (kartu kos, tombol, state view, dll.)
├── utils/        # formatters, validators, error_messages, kos_contoh,
│                 # lokasi_maps (baca koordinat dari tautan Maps)
├── routes.dart   # seluruh named route
└── main.dart     # inisialisasi Firebase, Provider, deep link
docs/
└── uji_job7.md   # langkah uji adb untuk Job 7
firestore.rules   # aturan keamanan Firestore
```

---

## 4. Cara Menjalankan

### Prasyarat

- Flutter SDK 3.x (`flutter --version`)
- Android Studio / Xcode untuk emulator atau perangkat fisik
- Akun Firebase dengan project aktif

### Langkah

```bash
# 1. Ambil dependensi
flutter pub get

# 2. Siapkan konfigurasi API (.env). Salin template lalu isi bila perlu.
cp .env.example .env

# 3. (Hanya bila memakai project Firebase milikmu) hubungkan:
#    flutterfire configure

# 4. Jalankan di emulator/perangkat  <-- selalu `pub get` dulu setelah unzip
flutter run

# 5. Uji & analisis
flutter test
flutter analyze
```

> ZIP yang dikumpulkan sudah melalui `flutter clean` (tidak berisi `build/` dan
> `.dart_tool/`), jadi **wajib** menjalankan `flutter pub get` sebelum
> `flutter run`. Pastikan perangkat terhubung (`flutter devices`) dan
> `flutter doctor` tidak menampilkan error platform yang dipakai.

> **Penting:** semua kredensial Firebase dibaca dari `.env` (lihat
> `lib/firebase_options.dart`), tidak ada yang ditulis langsung di kode.
> File native `android/app/google-services.json`,
> `ios/Runner/GoogleService-Info.plist`, dan `firebase.json` **tidak** ikut ke
> Git (lihat `.gitignore`) karena berisi API key. Hasilkan ulang dengan:
>
> ```bash
> flutterfire configure   # membuat ketiga file di atas
> ```
>
> lalu salin nilai `apiKey`, `appId`, `messagingSenderId`, `projectId`,
> `storageBucket`, dan `iosBundleId` ke `.env`.

### Konfigurasi API lewat `.env`

Base URL API, User-Agent Nominatim, batas waktu, dan skema deep link tidak lagi
ditulis di kode, melainkan dibaca dari file `.env` (package `flutter_dotenv`).

- `.env.example` → template (aman di-commit).
- `.env` → berisi nilai asli, **tidak** ikut ke Git (lihat `.gitignore`).

Bila `.env` tidak ada, aplikasi tetap berjalan memakai nilai default di
`lib/config/app_config.dart`, **tetapi Firebase akan nonaktif** (login dan
sinkronisasi Firestore mati; aplikasi hanya menampilkan cache/data contoh).
Karena itu `cp .env.example .env` dan pengisian nilai `FIREBASE_*` **wajib**
dilakukan sebelum demo.

### Catatan build Android

Project ini diuji dengan **JDK 21**. Bila muncul error
`Unsupported class file major version 71`, arahkan Gradle ke JDK 21:

```bash
export JAVA_HOME=$(/usr/libexec/java_home -v 21)
flutter build apk --debug
```

---

## 5. Konfigurasi Firebase

1. Buka [Firebase Console](https://console.firebase.google.com/) → project
   `flutterapp-5ed5a` (atau project milikmu).
2. **Authentication → Sign-in method** → aktifkan **Email/Password**.
3. **Firestore Database** → buat database. Project ini memakai database dengan
   ID **`default`** (lihat `FirebaseSetup` di
   `lib/config/firebase_config.dart`). Bila kamu membuat database baru dengan
   nama lain, ganti nilai `databaseId` di file tersebut.
4. Deploy aturan keamanan:

   ```bash
   firebase deploy --only firestore:rules
   ```

   Isi aturan (lihat [`firestore.rules`](firestore.rules)):
   - `users/{uid}` — hanya pemilik dokumen yang boleh membaca dan menulis
     (profil berisi data pribadi).
   - `kos/{kosId}` — semua pengguna login boleh membaca; data diisi pengelola
     lewat Console, aturan membatasi tulis ke `ownerId` dokumen dengan
     validasi tipe field.
   - `users/{uid}/favorites/{kosId}` — hanya pemilik bisa membaca/menulis.
   - `users/{uid}/bookings/{bookingId}` — hanya pemilik bisa membaca,
     membuat, mengubah, dan menghapus booking-nya; field divalidasi
     (kamar wajib, durasi ≥ 1, status `aktif/selesai/dibatalkan`).
5. **Struktur dokumen** yang dipakai aplikasi:

   ```
   users/{uid}
     ├─ nama, email, telepon, fotoUrl, createdAt, ...
     ├─ favorites/{kosId}   → { kosId, createdAt }
     └─ bookings/{bookingId}
          → { uid, kosId, namaKos, kamar, tanggalMasuk, durasiBulan,
              hargaPerBulan, catatan, status, createdAt }

   kos/{kosId}
     ├─ nama, harga, alamat, lat, lng, fasilitas[], kategori
     └─ fotoUrl, telepon, mapsUrl, ownerId, createdAt
   ```

6. Data kos diisi oleh **pengelola** lewat Firebase Console (KosFinder
   adalah aplikasi pencari kos). Saat database masih kosong, tekan tombol
   **Muat Data Contoh** di Beranda untuk menampilkan 8 kos contoh di
   perangkat (hanya di cache lokal, tidak menulis ke Firestore).

---

## 6. Akun Uji Coba

Aplikasi **tidak** membawa akun bawaan (sesuai aturan keamanan Firebase).
Buat akun sebelum demo:

1. Jalankan aplikasi → **Daftar**.
2. Isi nama, email (mis. `demo@kosfinder.app`) dan kata sandi minimal 6
   karakter → daftar.
3. Setelah login, tandai kos lewat ikon bookmark di Beranda/Detail (masuk ke
   **Kos yang Saya Simpan**) atau tekan **Booking Kos Ini** di Detail untuk
   membuat pemesanan, lalu kelola dari menu **Booking Kos** di drawer.

> Untuk presentasi, siapkan **satu akun demo** di Firebase Console dan catat
> email + kata sandinya (kata sandi tidak dapat dibaca dari Console — buat
> ulang akun bila lupa). Isi tabel di bawah sebelum mengumpulkan:

| Peran | Email | Kata sandi |
|---|---|---|
| Pengguna (pencari kos) | _isi sendiri_ | _isi sendiri_ |

---

## 7. Pemetaan Modul → File → Layar

Nomor modul mengikuti rubrik TIN6145. Kolom **Layar** adalah halaman yang
benar-benar menampilkan modul tersebut.

| Modul | Implementasi (file & class) | Layar |
|---|---|---|
| **Job 1** — Pengenalan Flutter | `lib/main.dart` (`main`, `KosFinderApp`), struktur `lib/{models,services,providers,screens,widgets,utils,config}` | Splash → Onboarding → Login |
| **Job 2** — Dasar Dart | `lib/models/kos_filter.dart` (`KosFilter`, `List`/`Set`), `lib/models/kos.dart` (`_keDaftarString`), `lib/utils/{validators,formatters,error_messages}.dart` | Filter, Login, Register |
| **Job 3** — OOP & Asynchronous | `Kos` (`fromJson`/`toMap`/`fromDbMap`), `Booking` (`lib/models/booking.dart`, `StatusBooking` enum), `UserProfile`, `GeoResult.fromJson` (`lib/models/geo_result.dart`), `async/await + try/catch` di `lib/services/*` dan `lib/providers/*` | — |
| **Job 4** — Widget Flutter | `MaterialApp` (`main.dart`), 11 `AppBar`, `HomeScreen`/`LoginScreen` (Stateful), `DetailScreen`/`KosCard` (Stateless), `Image.network` (`lib/widgets/kos_card.dart`) | Semua |
| **Job 5** — Layout Dasar | `home_screen.dart` (`Row`/`Column`/`Expanded`), `detail_screen.dart` (`Stack`), `search_location_screen.dart` (`Padding`/`Container`) | Beranda, Detail, Cari Lokasi |
| **Job 6** — Layout Responsif & Reusable | `ListView` (`home_screen.dart`), `ListView.separated` (`favorites_screen.dart`, `booking_screen.dart`); widget reusable: `KosListItemCard` (`lib/widgets/kos_card.dart`), `KosCard` (`lib/widgets/kos_cards.dart`), `FacilityChip`, `LoadingView/ErrorView/EmptyView` (`lib/widgets/state_views.dart`); `MediaQuery`/`SafeArea` | Beranda, Kos yang Saya Simpan, Booking Kos, Detail, Filter |
| **Job 7** — Implicit Intent | `lib/services/intent_service.dart` (tel `:40`, WhatsApp, `geo:` Maps, Bagikan), `deep_link_service.dart` + `navigation_service.dart`, `AndroidManifest.xml` (`<queries>`) | Detail (tombol Telepon/WhatsApp/Maps/Bagikan), Detail dari Deep Link |
| **Job 8** — Navigasi Multi-halaman | `lib/routes.dart` (`AppRoutes`, `onGenerateRoute`) — 16 halaman; argumen & `Navigator.pop` (`filter_screen.dart`, `search_location_screen.dart`, `edit_profile_screen.dart`, `booking_form_screen.dart`); `Drawer` (`lib/widgets/app_drawer.dart`) | Semua |
| **Job 9** — State Management | `lib/providers/{auth,kos,favorite,booking,settings}_provider.dart` (`ChangeNotifier`), `MultiProvider` + `ChangeNotifierProxyProvider` (`main.dart`) | Semua |
| **Job 10** — Penyimpanan Lokal | `lib/services/prefs_service.dart` (`SharedPreferences`: tema, filter, email, onboarding, lokasi), `local_db_service.dart` (`sqflite`: tabel `kos` + `favorites` + `bookings`, migrasi v4) | Beranda (cache offline), Kos yang Saya Simpan, Booking Kos, Profil (tema) |
| **Job 11** — REST API + FutureBuilder | `lib/services/geocoding_service.dart` (`http`, HTTPS, `User-Agent`, timeout, throttle 1 req/detik), `lib/screens/search_location_screen.dart` (`FutureBuilder` loading → error → kosong → data), `lib/models/geo_result.dart` | Cari Lokasi |
| **Job 12** — Autentikasi & Firebase | `lib/services/auth_service.dart` (registrasi, login, logout, reset, profil Firestore), `lib/services/booking_service.dart` (CRUD `users/{uid}/bookings`), `lib/providers/auth_provider.dart`, `lib/utils/{validators,error_messages}.dart`, `firestore.rules` | Login, Register, Profil, Edit Profil, Booking Kos |

---

## 8. Catatan Konfigurasi API

Semua nilai konfigurasi ada di **`lib/config/app_config.dart`**:

| Konstanta | Nilai | Keterangan |
|---|---|---|
| `nominatimBaseUrl` | `https://nominatim.openstreetmap.org` | Endpoint REST geocoding (wajib HTTPS). |
| `userAgent` | `KosFinder/1.0 (Proyek Akhir TIN6145 UNY; kontak: ...)` | Header wajib menurut [kebijakan Nominatim](https://operations.osmfoundation.org/policies/nominatim/). |
| `geocodingMinInterval` | 1 detik | Batas maksimal 1 permintaan per detik (antrean di `GeocodingService`). |
| `networkTimeout` | 12 detik | Batas waktu permintaan. |
| `deepLinkHost` / `deepLinkScheme` | `kosfinder.app` / `kosfinder` | Link yang ditangkap Manifest. |
| `usersCollection` / `kosCollection` | `users` / `kos` | Nama koleksi Firestore. |

**Request yang dikirim** (bisa dilihat di log `flutter run`):

```
GET https://nominatim.openstreetmap.org/search
      ?q=Karangmalang%2C%20Yogyakarta&format=json&limit=5&addressdetails=0
Headers:
  User-Agent: KosFinder/1.0 (...)
  Accept: application/json
  Accept-Language: id
```

---

## 9. Panduan Uji Error Job 11

`GeocodingService` menangani empat kondisi yang wajib ditampilkan:

| Kondisi | Cara memicu | Tampilan |
|---|---|---|
| **Loading** | Ketuk **Cari** (respons jaringan butuh waktu) | Spinner + “Mencari alamat...” |
| **Error** | Lihat cara memicu di bawah | “Pencarian gagal” + pesan + **Coba Lagi** |
| **Kosong** | Cari teks acak, mis. `qwertyuiop zxcvbn` | “Alamat tidak ditemukan” + **Coba Lagi** |
| **Data** | Cari `Karangmalang, Yogyakarta` | Daftar hasil; ketuk satu untuk mengisi koordinat |

### Memicu kondisi error (untuk screenshot)

1. Buka `lib/config/app_config.dart`.
2. Ubah sementara:

   ```dart
   static const String nominatimBaseUrl =
       'https://contoh-endpoint-tidak-ada.invalid'; // sementara
   ```

3. `flutter run` → Beranda → tambah/ubah kos → **Cari Koordinat** →
   ketik alamat → **Cari**. Muncul “Pencarian gagal” dengan pesan koneksi.
4. Ambil screenshot kondisi **loading**, **error**, **kosong**, dan **data**.
5. **Kembalikan** `nominatimBaseUrl` ke
   `https://nominatim.openstreetmap.org` lalu `flutter run` ulang.
   (Jangan lupa: nilai yang salah tidak boleh ikut ter-ZIP!)

Alternatif cepat: matikan koneksi internet perangkat → kondisi error harus
muncul dengan pesan timeout/koneksi.

---

## 10. Pemeriksaan Overflow

Overflow diuji otomatis lewat widget test pada lebar **320, 360, 393, 412 px**
dan layar pendek **320×480**, termasuk teks sistem **1.5×**
(`test/overflow_test.dart`):

```bash
flutter test test/overflow_test.dart
```

Halaman yang diperiksa: kartu kos, login, filter, dan Cari Lokasi. Jalankan juga
seluruh test:

```bash
flutter test
```

Pemeriksaan manual yang disarankan (emulator):
Android Studio → **Device Manager** → *Create Device* → ubah resolusi ke
320×568 dan 412×915, atau aktifkan **Settings → Display → Display size: Large**
dan **Font size: Largest** pada perangkat fisik.

---

## 11. Screenshot & Pengujian Perangkat

Folder `screenshots/` berisi daftar tangkapan layar yang dipakai di laporan
dan presentasi (lihat `screenshots/CHECKLIST.md`).

| File | Kondisi |
|---|---|
| `01_splash.png` | Splash |
| `02_onboarding.png` | Onboarding |
| `03_login.png` | Login |
| `04_register.png` | Registrasi |
| `05_beranda.png` | Beranda |
| `06_filter.png` | Filter |
| `07_detail.png` | Detail kos |
| `09_cari_lokasi.png` | Cari Lokasi (hasil geocoding) |
| `10_kos_saya.png` | Kos yang Saya Simpan (gabungan daftar simpanan) |
| `10a_booking.png` | Booking Kos: daftar + ringkasan total |
| `10b_booking_form.png` | Booking Kos: form tambah/ubah |
| `11_profil.png` | Profil |
| `07a_buka_website.png` | Job 7a: telepon / WhatsApp (nama file lama) |
| `07b_buka_maps.png` | Job 7b: peta |
| `07c_bagikan.png` | Job 7c: sheet bagikan |
| `07e_deeplink_detail.png` | Job 7e: detail dari adb |
| `11a_loading.png` | Job 11: loading |
| `11b_error.png` | Job 11: error |
| `11c_kosong.png` | Job 11: kosong |
| `11d_data.png` | Job 11: data |

Langkah pengujian Job 7 (telepon/WhatsApp, peta, bagikan, deep link via `adb`)
ada di **[`docs/uji_job7.md`](docs/uji_job7.md)**.

---

## 12. Sumber Eksternal

| Sumber | Dipakai untuk |
|---|---|
| [Flutter](https://flutter.dev) & [Dart](https://dart.dev) | Kerangka aplikasi |
| [Firebase](https://firebase.google.com/docs/flutter/setup) (Auth, Firestore) | Autentikasi & database |
| [Nominatim / OpenStreetMap](https://nominatim.org/release-docs/latest/api/Search/) | REST API geocoding (Job 11) |
| [OpenStreetMap](https://www.openstreetmap.org) | Penyedia data peta & link peta |
| [Google Fonts — Poppins](https://fonts.google.com/specimen/Poppins) | Tipografi aplikasi |
| [Google Maps](https://www.google.com/maps) | Data contoh kos: nama, alamat, koordinat, nomor HP pemilik, dan tautan `place_id` (diambil 2 Desember 2026). Lihat catatan di bagian [13](#13-pengujian-yang-sudah-dijalankan) |
| [Unsplash](https://unsplash.com) | Foto contoh kos (8 foto, lisensi Unsplash): lihat daftar di bawah. **Foto Google Maps tidak dipakai** karena hak cipta pemiliknya |
| [pub.dev](https://pub.dev) | `provider`, `url_launcher`, `share_plus`, `app_links`, `sqflite`, `intl`, dll. |
| [Icons8 / Material Icons](https://fonts.google.com/icons) | Ikon antarmuka |

**Foto contoh dari Unsplash (`lib/utils/kos_contoh.dart`):**

- `photo-1484154218962-a197022b5858`
- `photo-1493809842364-78817add7ffb`
- `photo-1502672260266-1c1ef2d93688`
- `photo-1505691938895-1758d7feb511`
- `photo-1522708323590-d24dbb6b0267`
- `photo-1522771739844-6a9f6d5f14af`
- `photo-1554995207-c18c203602cb`
- `photo-1560448204-e02f11c3d0e2`

URL lengkap: `https://images.unsplash.com/<id>?w=900`

---

## 13. Pengujian yang Sudah Dijalankan

Hasil yang benar-benar dikerjakan saat pengembangan (bukan perkiraan):

| Pemeriksaan | Hasil |
|---|---|
| `flutter analyze` | **No issues found** |
| `flutter test` | **107 test lulus** (termasuk `overflow_test.dart` — layar 320–412 px & teks 1.5×, `route_type_test.dart`, `booking_model_test.dart`, `booking_navigation_test.dart`, `auth_uid_test.dart`, `lokasi_maps_test.dart`, `kos_contoh_test.dart`) |
| Overflow 320/360/393/412 px & teks 1.5× | Lulus otomatis; perbaikan: baris “Belum punya akun? – Daftar” dan “Lupa kata sandi?” di Login, judul bagian Filter, serta Timer Splash yang kini dibatalkan di `dispose()` |
| `flutter build apk --debug` & `--release` | Berhasil (JDK 21 + Android SDK 36); APK release ada di `dist/KosFinder-release.apk` |
| Manifest APK (aapt2) | `intent-filter` VIEW (https + skema `kosfinder`), `<queries>` VIEW/DIAL (tel)/SEND/PROCESS_TEXT terverifikasi |
| Data contoh Google Maps | 8 kos; 6 punya nomor HP publik (lulus validasi `08…`), 2 (B20 & C30) belum punya nomor publik di Maps sehingga tombol menampilkan “Nomor telepon kos ini belum tersedia” |

> **Catatan data Google Maps.** Nama, alamat, koordinat, dan nomor HP dibaca
> sekali dari profil tempat publik di Google Maps lalu disalin ke
> `lib/utils/kos_contoh.dart`; aplikasi **tidak** menghubungi Google saat
> berjalan. Harga dan fasilitas tidak tersedia di Maps, jadi tetap contoh.
> Foto kos tetap dari Unsplash karena foto Google Maps dilindungi hak cipta.
> Nomor HP merupakan informasi kontak publik, tetapi sebaiknya dikonfirmasi
> ke pemilik kos sebelum presentasi.

**Belum diuji di perangkat**: login/registrasi Firebase, favorit, Job 7a–7e
via `adb`, dan kondisi error Job 11 (butuh emulator/perangkat + database
Firestore yang aktif). Jalankan langkah di bagian
[9](#9-panduan-uji-error-job-11) dan [11](#11-screenshot--pengujian-perangkat)
sebelum presentasi.

---

## Lisensi & Atribusi

Proyek ini dibuat untuk keperluan akademik TIN6145 UNY. Pencarian alamat
saat berjalan memakai OpenStreetMap (© OpenStreetMap contributors, ODbL).
Data contoh kos (nama tempat, alamat, nomor kontak) berasal dari profil
publik Google Maps dan hanya dipakai untuk demonstrasi akademik; foto tetap
dari Unsplash sesuai lisensinya.
