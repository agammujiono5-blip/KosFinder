import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/geo_result.dart';
import '../services/geocoding_service.dart';
import '../widgets/primary_button.dart';
import '../widgets/state_views.dart';

/// Cari Lokasi (/search-location) - Job 11c.
///
/// Alur:
/// 1. Pengguna mengetik alamat.
/// 2. Future disimpan di variabel state [_futureHasil]; pencarian HANYA
///    dipicu tombol "Cari" (bukan di build, bukan autocomplete).
/// 3. FutureBuilder menampilkan urutan loading -> error -> kosong -> data.
/// 4. Ketuk hasil -> Navigator.pop(GeoResult) kembali ke pemanggil.
class SearchLocationScreen extends StatefulWidget {
  const SearchLocationScreen({super.key, this.alamatAwal, this.service});

  /// Alamat awal, dipakai sebagai saran awal kolom pencarian.
  final String? alamatAwal;

  final GeocodingService? service;

  @override
  State<SearchLocationScreen> createState() => _SearchLocationScreenState();
}

class _SearchLocationScreenState extends State<SearchLocationScreen> {
  late final GeocodingService _service;
  late final TextEditingController _controller;

  /// Job 11c: Future disimpan di state, BUKAN dibuat di dalam build().
  Future<List<GeoResult>>? _futureHasil;

  /// Alamat terakhir yang dicari (dipakai tombol "Coba Lagi" & muat ulang).
  String _queryTerakhir = '';

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? GeocodingService();
    _controller = TextEditingController(text: widget.alamatAwal?.trim() ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    _service.dispose();
    super.dispose();
  }

  /// Memicu pencarian: satu-satunya tempat `Future` dibuat.
  void _cari({String? alamat}) {
    final String query = (alamat ?? _controller.text).trim();
    if (query.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tulis alamat minimal 3 karakter.')),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _queryTerakhir = query;
      _futureHasil = _service.cariAlamat(query);
    });
  }

  /// Tombol muat ulang (Job 11d). Aman dipanggil sebelum pencarian pertama.
  void _muatUlang() {
    if (_queryTerakhir.isEmpty) {
      _cari();
    } else {
      _cari(alamat: _queryTerakhir);
    }
  }

  /// Mengembalikan pilihan ke pemanggil (Job 8: data antarhalaman).
  void _pilih(GeoResult hasil) {
    Navigator.of(context).pop(hasil);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cari Lokasi'),
        actions: [
          IconButton(
            tooltip: _futureHasil == null
                ? 'Cari alamat dari form'
                : 'Muat ulang pencarian',
            onPressed: _muatUlang,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Cari alamat, lalu ketuk hasil untuk memakai koordinatnya.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _controller,
                textInputAction: TextInputAction.search,
                // Dipicu pengguna (tombol keyboard), bukan autocomplete.
                onSubmitted: (_) => _cari(),
                decoration: const InputDecoration(
                  hintText: 'Contoh: Karangmalang, Yogyakarta',
                  prefixIcon: Icon(Icons.search_rounded),
                  suffixIcon: Icon(Icons.location_searching_rounded),
                ),
              ),
              const SizedBox(height: 12),
              PrimaryButton(
                label: 'Cari',
                icon: Icons.travel_explore_rounded,
                onPressed: _cari,
              ),
              const SizedBox(height: 8),
              Text(
                'Data © OpenStreetMap contributors • maksimal 1 pencarian/detik',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              const Divider(height: 24),
              // Expanded + FutureBuilder memenuhi sisa tinggi layar.
              Expanded(child: _hasil()),
            ],
          ),
        ),
      ),
    );
  }

  /// Urutan kondisi wajib: loading -> error -> empty -> data.
  Widget _hasil() {
    final Future<List<GeoResult>>? future = _futureHasil;
    if (future == null) {
      return const EmptyView(
        title: 'Belum ada pencarian',
        message: 'Tulis alamat lalu tekan tombol Cari.',
        icon: Icons.location_searching_rounded,
      );
    }

    return FutureBuilder<List<GeoResult>>(
      future: future,
      builder: (BuildContext context, AsyncSnapshot<List<GeoResult>> snapshot) {
        // 1. Loading
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Mencari alamat...');
        }

        // 2. Error
        if (snapshot.hasError) {
          return ErrorView(
            title: 'Pencarian gagal',
            message: snapshot.error is GeocodingException
                ? (snapshot.error! as GeocodingException).pesan
                : snapshot.error.toString(),
            onRetry: _muatUlang,
          );
        }

        // 3. Kosong
        final List<GeoResult> hasil = snapshot.data ?? const <GeoResult>[];
        if (hasil.isEmpty) {
          return EmptyView(
            title: 'Alamat tidak ditemukan',
            message:
                'Periksa ejaan atau tambahkan nama daerah/kota, '
                'misalnya "Karangmalang, Yogyakarta".',
            actionLabel: 'Coba Lagi',
            onAction: _muatUlang,
          );
        }

        // 4. Data
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${hasil.length} hasil ditemukan',
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.only(bottom: 16),
                itemCount: hasil.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (BuildContext context, int index) {
                  final GeoResult item = hasil[index];
                  return Material(
                    color: AppColors.accentSoft,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(
                        AppTheme.radiusMedium,
                      ),
                      onTap: () => _pilih(item),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.place_rounded,
                              color: AppColors.secondary,
                            ),
                            const SizedBox(width: 10),
                            // Expanded: nama lokasi panjang tidak overflow.
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.displayName,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.koordinat,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
