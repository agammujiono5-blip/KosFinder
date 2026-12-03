import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_theme.dart';
import '../models/geo_result.dart';
import '../models/kos.dart';
import '../models/kos_filter.dart';
import '../models/lokasi_kampus.dart';
import '../providers/auth_provider.dart';
import '../providers/kos_provider.dart';
import '../routes.dart';
import '../utils/error_messages.dart';
import '../utils/formatters.dart';
import '../utils/lokasi_maps.dart';
import '../utils/validators.dart';
import '../widgets/facility_chip.dart';
import '../widgets/kos_card.dart';
import '../widgets/primary_button.dart';

/// Form Tambah/Ubah Kos (/form).
///
/// - Tanpa argumen  -> mode tambah
/// - Argumen [Kos]  -> mode ubah
///
/// Tombol "Cari Koordinat" membuka /search-location dan menerima
/// [GeoResult] kembali (Job 8 + Job 11). Setelah Simpan berhasil,
/// layar Sukses ditampilkan, lalu data kembali ke halaman sebelumnya.
class KosFormScreen extends StatefulWidget {
  const KosFormScreen({super.key, this.kos});

  final Kos? kos;

  @override
  State<KosFormScreen> createState() => _KosFormScreenState();
}

class _KosFormScreenState extends State<KosFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _nama;
  late final TextEditingController _harga;
  late final TextEditingController _alamat;
  late final TextEditingController _fotoUrl;
  late final TextEditingController _telepon;
  late final TextEditingController _mapsUrl;

  /// Kolom tempel tautan/pin Google Maps untuk "Pilih di Maps".
  late final TextEditingController _pinMaps;

  late Set<String> _fasilitas;
  late String _kategori;

  /// Koordinat hasil geocoding atau data lama saat ubah.
  double? _lat;
  double? _lng;

  bool _menyimpan = false;
  String? _pesanError;

  bool get _modeUbah => widget.kos != null;

  @override
  void initState() {
    super.initState();
    final Kos? kos = widget.kos;
    _nama = TextEditingController(text: kos?.nama ?? '');
    _harga = TextEditingController(
      text: kos == null ? '' : kos.harga.toString(),
    );
    _alamat = TextEditingController(text: kos?.alamat ?? '');
    _fotoUrl = TextEditingController(text: kos?.fotoUrl ?? '');
    _telepon = TextEditingController(text: kos?.telepon ?? '');
    _mapsUrl = TextEditingController(text: kos?.mapsUrl ?? '');
    _pinMaps = TextEditingController();
    _fasilitas = Set<String>.from(kos?.fasilitas ?? const <String>[]);
    _kategori = kos?.kategori ?? 'Campur';

    // Kos lama sudah punya koordinat; hanya dianggap valid bila tidak nol.
    if (kos != null && (kos.lat != 0 || kos.lng != 0)) {
      _lat = kos.lat;
      _lng = kos.lng;
    }
  }

  @override
  void dispose() {
    _nama.dispose();
    _harga.dispose();
    _alamat.dispose();
    _fotoUrl.dispose();
    _telepon.dispose();
    _mapsUrl.dispose();
    _pinMaps.dispose();
    super.dispose();
  }

  /// Buka Google Maps di titik pin saat ini, lalu terapkan koordinat dari
  /// tautan yang ditempel balik ke form.
  ///
  /// Alur "ganti lokasi di Maps": pengguna membuka Maps, memilih/menggeser
  /// pin, menekan Bagikan, lalu menempel tautannya di kolom bawah. Kalau
  /// hanya ditempel "lat,lng" pun diterima oleh [LokasiMaps.dariTeks].
  Future<void> _bukaMaps() async {
    final double lat = _lat ?? LokasiKampus.uny.lat;
    final double lng = _lng ?? LokasiKampus.uny.lng;
    final Uri uri = Uri.parse(
      LokasiMaps.tautanPin(lat, lng, nama: _nama.text.trim()),
    );

    // canLaunchUrl() = padanan resolveActivity() != null.
    if (!await canLaunchUrl(uri)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Google Maps atau browser tidak bisa dibuka.'),
        ),
      );
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Membaca [TitikLokasi] dari kolom tempel lalu menyimpannya ke state.
  void _terapkanPinMaps() {
    final TitikLokasi? titik = LokasiMaps.dariTeks(_pinMaps.text);
    if (titik == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Koordinat tidak ditemukan. Tempel tautan Google Maps atau '
            'tulis lat,lng, misalnya -7.7712,110.3893.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _lat = titik.lat;
      _lng = titik.lng;
      if (_mapsUrl.text.trim().isEmpty) {
        _mapsUrl.text = LokasiMaps.tautanPin(
          titik.lat,
          titik.lng,
          nama: _nama.text.trim(),
        );
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Lokasi diterapkan: ${titik.koordinat}')),
    );
  }

  /// Mengisi [TitikLokasi] dari tautan Maps yang ditempel di kolom
  /// "Tautan Maps kos" (opsional, tanpa harus mengubah koordinat).
  void _sinkronTautanMaps() {
    final TitikLokasi? titik = LokasiMaps.dariTeks(_mapsUrl.text);
    if (titik == null) return;
    setState(() {
      _lat = titik.lat;
      _lng = titik.lng;
    });
  }

  /// Buka halaman Cari Lokasi dan terima [GeoResult] kembali.
  Future<void> _cariKoordinat() async {
    final String alamat = _alamat.text.trim();

    final GeoResult? hasil = await Navigator.of(context)
        .pushNamed<GeoResult>(AppRoutes.searchLocation, arguments: alamat);

    if (hasil == null || !mounted) return;

    setState(() {
      _lat = hasil.lat;
      _lng = hasil.lon;
      // Pakai alamat terpilih bila kolom alamat masih kosong.
      if (alamat.isEmpty) _alamat.text = hasil.displayName;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Koordinat diterapkan: ${hasil.koordinat}')),
    );
  }

  Future<void> _simpan() async {
    if (_menyimpan) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_lat == null || _lng == null) {
      setState(
        () =>
            _pesanError = 'Cari koordinat dulu lewat tombol "Cari Koordinat".',
      );
      return;
    }

    if (_fasilitas.isEmpty) {
      setState(() => _pesanError = 'Pilih minimal satu fasilitas.');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _menyimpan = true;
      _pesanError = null;
    });

    final AuthProvider auth = context.read<AuthProvider>();
    final KosProvider kosProvider = context.read<KosProvider>();

    final Kos data = Kos(
      id: widget.kos?.id ?? '',
      nama: _nama.text.trim(),
      harga: Formatters.parseHarga(_harga.text) ?? 0,
      alamat: _alamat.text.trim(),
      lat: _lat!,
      lng: _lng!,
      fasilitas: _fasilitas.toList(growable: false),
      kategori: _kategori,
      fotoUrl: _fotoUrl.text.trim(),
      telepon: _telepon.text.trim(),
      mapsUrl: _mapsUrl.text.trim(),
      ownerId: widget.kos?.ownerId ?? auth.uid ?? '',
      createdAt: widget.kos?.createdAt ?? DateTime.now(),
    );

    try {
      if (_modeUbah) {
        await kosProvider.ubah(data);
      } else {
        await kosProvider.tambah(data);
      }
      if (!mounted) return;

      // Layar sukses; tombol Lanjut mengembalikan true ke halaman asal.
      await Navigator.of(context).pushNamed(
        AppRoutes.success,
        arguments: <String, dynamic>{
          'judul': _modeUbah ? 'Kos Diperbarui!' : 'Kos Berhasil Ditambahkan!',
          'pesan':
              '${data.nama} sudah tersimpan di KosFinder.\n'
              'Data juga disalin ke penyimpanan lokal.',
          'labelTombol': 'Selesai',
        },
      );

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _pesanError = ErrorMessages.from(error));
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_modeUbah ? 'Ubah Kos' : 'Tambah Kos')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              // Pratinjau kecil kartu kos (data berubah selama mengetik).
              KosListItemCard(
                imageUrl: _fotoUrl.text,
                nama: _nama.text.trim().isEmpty
                    ? 'Nama kos belum diisi'
                    : _nama.text.trim(),
                harga: _harga.text.trim().isEmpty
                    ? 'Harga belum diisi'
                    : '${Formatters.rupiahSingkat(Formatters.parseHarga(_harga.text) ?? 0)} /bln',
                alamat: _alamat.text.trim().isEmpty
                    ? 'Alamat belum diisi'
                    : _alamat.text.trim(),
                kategori: _kategori,
              ),
              const SizedBox(height: 20),

              // Pesan error ringkas.
              if (_pesanError != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.danger.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.danger,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _pesanError!,
                          style: const TextStyle(color: AppColors.danger),
                        ),
                      ),
                    ],
                  ),
                ),

              TextFormField(
                controller: _nama,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Nama kos',
                  prefixIcon: Icon(Icons.home_work_outlined),
                ),
                validator: Validators.nama,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _harga,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Harga per bulan (Rp)',
                  hintText: '850000',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                validator: Validators.harga,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _alamat,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
                minLines: 1,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Alamat',
                  hintText: 'Jl. Karangmalang No. 12, Sleman',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: Validators.alamat,
              ),

              // Tombol + status koordinat hasil geocoding.
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _cariKoordinat,
                icon: const Icon(Icons.travel_explore_rounded),
                label: Text(
                  _lat == null ? 'Cari Koordinat' : 'Cari Ulang Koordinat',
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _lat == null
                      ? AppColors.pinkLighter
                      : AppColors.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                ),
                child: Row(
                  children: [
                    Icon(
                      _lat == null
                          ? Icons.location_off_outlined
                          : Icons.my_location_rounded,
                      size: 18,
                      color: _lat == null
                          ? AppColors.coralDark
                          : AppColors.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _lat == null
                            ? 'Koordinat belum diisi. Ketuk "Cari Koordinat".'
                            : 'Koordinat: ${_lat!.toStringAsFixed(6)}, '
                                  '${_lng!.toStringAsFixed(6)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
              // "Ganti lokasi" lewat Google Maps: buka pin, tempel tautan.
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _bukaMaps,
                icon: const Icon(Icons.map_outlined),
                label: const Text('Pilih di Maps'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _pinMaps,
                minLines: 1,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Tempel tautan/pin Google Maps (opsional)',
                  hintText: '-7.7712,110.3893 atau https://maps.app.goo.gl/...',
                  prefixIcon: const Icon(Icons.pin_drop_outlined),
                  suffixIcon: IconButton(
                    tooltip: 'Terapkan koordinat',
                    onPressed: _terapkanPinMaps,
                    icon: const Icon(Icons.check_rounded),
                  ),
                ),
                onSubmitted: (_) => _terapkanPinMaps(),
              ),
              const SizedBox(height: 20),

              // Kategori.
              Text(
                'Kategori',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: KosFilter.pilihanKategori
                    .where((String k) => k != 'Semua')
                    .map((String kategori) {
                      return ChoiceChip(
                        label: Text(kategori),
                        selected: _kategori == kategori,
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _kategori = kategori),
                      );
                    })
                    .toList(),
              ),
              const SizedBox(height: 20),

              // Fasilitas (FilterChip memakai widget fasilitas reusable).
              Text(
                'Fasilitas',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: KosFilter.pilihanFasilitas.map((String fasilitas) {
                  final bool dipilih = _fasilitas.contains(fasilitas);
                  return FacilityChip(
                    label: fasilitas,
                    selected: dipilih,
                    onSelected: (bool nilai) {
                      setState(() {
                        if (nilai) {
                          _fasilitas.add(fasilitas);
                        } else {
                          _fasilitas.remove(fasilitas);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              TextFormField(
                controller: _fotoUrl,
                keyboardType: TextInputType.url,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'URL foto (opsional)',
                  hintText: 'https://...',
                  prefixIcon: Icon(Icons.image_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _telepon,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Nomor HP pemilik (opsional)',
                  hintText: '0812-3456-7890',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: Validators.telepon,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _mapsUrl,
                keyboardType: TextInputType.url,
                onEditingComplete: _sinkronTautanMaps,
                decoration: const InputDecoration(
                  labelText: 'Tautan Google Maps kos (opsional)',
                  hintText: 'https://maps.google.com/?q=...',
                  prefixIcon: Icon(Icons.map_outlined),
                ),
              ),
              const SizedBox(height: 28),

              PrimaryButton(
                label: _modeUbah ? 'Simpan Perubahan' : 'Simpan Kos',
                icon: Icons.save_rounded,
                isLoading: _menyimpan,
                onPressed: _simpan,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
