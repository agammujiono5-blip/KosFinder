# Panduan Pengujian Job 7 (Implicit Intents)

Semua perintah dijalankan di terminal dari folder proyek, dengan emulator atau
perangkat Android tersambung (`flutter devices` menampilkannya).

> Catatan: hasil uji di bawah **harus kamu jalankan sendiri**. Dokumentasi ini
> hanya menyiapkan langkah dan perintahnya; hasil tangkapan layar disimpan di
> folder `screenshots/` dengan nama yang tertera.

---

## 0. Persiapan

1. Jalankan aplikasi lalu tekan tombol "Muat Data Contoh" di Beranda (data
   contoh dimuat di perangkat), atau isi Firestore dari Console.
2. Pastikan kos `seed-01` ada di daftar Beranda.
3. Lihat log aplikasi di terminal `flutter run` untuk membaca pesan
   `[IntentService] ...` dan `[DeepLink] ...`.

---

## a) Telepon & WhatsApp

**Langkah:** Beranda → ketuk kos → tombol **Telepon**, lalu **WhatsApp**.

**Nomor yang dipakai:** kolom `telepon` kos (data Google Maps), mis.
`0812-2998-612` untuk `seed-01`. Angka itu tidak perlu diketik: tombol
memakai `tel:08122998612` dan `https://wa.me/628122998612`.

**Yang diharapkan:** aplikasi telepon terbuka dengan nomor sudah terisi
(ACTION_DIAL, belum langsung menelepon); WhatsApp/browser membuka chat ke
nomor tersebut dengan pesan pembuka berisi nama kos. Pada log tidak ada
pesan error.

**Padanan Android:** `ACTION_DIAL` + URI `tel:` dan `ACTION_VIEW` + URI
`https://wa.me/...` (keduanya terdaftar di `<queries>`).

**Cek gagal:** pilih kos `seed-02` (B20) atau `seed-06` (C30) yang tidak
mempunyai nomor publik di Google Maps. Aplikasi menampilkan SnackBar
"Nomor telepon kos ini belum tersedia." dan log
`[IntentService] Telepon gagal: ...`.

**Screenshot:** `screenshots/07a_buka_website.png` (nama file dipertahankan
dari versi sebelumnya; isinya kini layar telepon/WhatsApp).

---

## b) Open Location

**Langkah:** Detail Kos → tombol **Buka di Maps**.

**URI yang dibuat:** `geo:<lat>,<lng>?q=<nama kos>` (terlihat di bagian bawah
halaman Detail).

**Yang diharapkan:** aplikasi peta terbuka di koordinat tersebut, atau
browser membuka Google Maps bila tidak ada aplikasi peta.

**Screenshot:** `screenshots/07b_buka_maps.png`

---

## c) Share Text

**Langkah:** Detail Kos → tombol **Bagikan**.

**Yang diharapkan:** bottom sheet berbagi muncul berisi:

```
Cek kos ini di KosFinder!

🏠 Kos Melati Putri Karangmalang
💰 Rp 850.000 / bulan
📍 Jl. Karangmalang No.38B Blok A, Karang Malang, ...
📞 0812-2998-612
🗺️ Link peta: https://www.google.com/maps/search/?api=1&query=...
```

**Padanan Android:** `ShareCompat.IntentBuilder` (`ACTION_SEND`, `text/plain`).

**Screenshot:** `screenshots/07c_bagikan.png`

---

## d) Cek `canLaunchUrl()` dan `<queries>`

`IntentService` memanggil `canLaunchUrl()` sebelum setiap `launchUrl()`.
Di Android 11+, tanpa blok `<queries>` di `AndroidManifest.xml`,
`canLaunchUrl()` selalu `false`. Blok tersebut sudah ditambahkan untuk
`DIAL tel`, `VIEW tel`, `VIEW https`, `VIEW http`, `VIEW geo`, dan
`SEND text/plain`.

**Uji cepat:** hapus sementara salah satu `<intent>` di `<queries>`, build
ulang, lalu ulangi langkah a/b. Tombol akan menampilkan SnackBar gagal.
**Kembalikan manifest sebelum ZIP.**

---

## e) Menerima implicit intent (deep link)

Intent-filter kedua pada activity utama:

| Elemen | Fungsi |
|---|---|
| `action VIEW` | Intent "melihat" konten. |
| `category DEFAULT` | Boleh dipanggil implicit intent tanpa category tambahan. |
| `category BROWSABLE` | Boleh dibuka dari browser/link. |
| `scheme https` + `host kosfinder.app` + `pathPrefix /kos` | Menangkap `https://kosfinder.app/kos/<id>`. |
| `scheme kosfinder` + `host kos` | Menangkap `kosfinder://kos/<id>` untuk pengujian adb. |
| `launchMode="singleTop"` (activity) | Link baru dikirim ke activity yang sudah terbuka. |

### Perintah uji

Aplikasi **sudah berjalan** (buka Beranda dulu):

```bash
adb shell am start -a android.intent.action.VIEW -d "kosfinder://kos/seed-01"
```

Aplikasi **belum berjalan** (closed state):

```bash
adb shell am force-stop com.example.flutterapp
adb shell am start -a android.intent.action.VIEW -d "kosfinder://kos/seed-01"
```

Link HTTPS (karena `autoVerify=false`, Android menampilkan pemilih aplikasi
bila ada browser atau aplikasi lain yang juga mendaftar domain ini):

```bash
adb shell am start -a android.intent.action.VIEW -d "https://kosfinder.app/kos/seed-01"
```

ID salah (menguji kondisi kosong):

```bash
adb shell am start -a android.intent.action.VIEW -d "kosfinder://kos/tidak-ada"
```

**Yang diharapkan:** aplikasi terbuka di halaman **Detail dari Link** berisi
kos `seed-01`. Bila ID tidak ditemukan, muncul layar "Kos tidak ditemukan"
dengan tombol **Muat Ulang**.

**Screenshot:** `screenshots/07e_deeplink_detail.png`

---

## Ringkasan file tangkapan layar Job 7

| File | Kondisi |
|---|---|
| `07a_buka_website.png` | Aplikasi telepon / WhatsApp terbuka (nama file dari versi lama) |
| `07b_buka_maps.png` | Peta terbuka |
| `07c_bagikan.png` | Sheet berbagi |
| `07d_galat_intent.png` (opsional) | SnackBar gagal membuka intent |
| `07e_deeplink_detail.png` | Detail Kos dari adb |
