import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/kos_filter.dart';
import '../providers/kos_provider.dart';
import '../widgets/facility_chip.dart';
import '../widgets/price_filter_slider.dart';
import '../widgets/primary_button.dart';

/// Filter (/filter) - Job 2 (List fasilitas), Job 8 (kirim & kembalikan
/// data), Job 10 (filter terakhir disimpan di SharedPreferences).
///
/// Menerima [KosFilter] lewat `arguments` dan mengembalikannya lewat
/// `Navigator.pop(filter)` saat tombol Terapkan ditekan.
class FilterScreen extends StatefulWidget {
  const FilterScreen({super.key, required this.filterAwal});

  final KosFilter filterAwal;

  @override
  State<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends State<FilterScreen> {
  late RangeValues _rentang;
  late Set<String> _fasilitas;
  late String _kategori;
  late int _jumlahHasil;

  @override
  void initState() {
    super.initState();
    _rentang = RangeValues(
      widget.filterAwal.minHarga,
      widget.filterAwal.maxHarga,
    );
    _fasilitas = Set<String>.from(widget.filterAwal.fasilitas);
    _kategori = widget.filterAwal.kategori;
  }

  KosFilter get _filterSaatIni => KosFilter(
    minHarga: _rentang.start,
    maxHarga: _rentang.end,
    fasilitas: _fasilitas,
    kategori: _kategori,
  );

  void _hitungHasil() {
    // Pratinjau jumlah kos yang cocok, memakai data yang sudah dimuat.
    final KosProvider kos = context.read<KosProvider>();
    _jumlahHasil = kos.terapkanUntukPratinjau(_filterSaatIni);
  }

  void _terapkan() {
    // Kembalikan data ke Beranda (Job 8: data antarhalaman).
    Navigator.of(context).pop(_filterSaatIni);
  }

  void _reset() {
    setState(() {
      _rentang = const RangeValues(
        KosFilter.hargaMinimum,
        KosFilter.hargaMaksimum,
      );
      _fasilitas = <String>{};
      _kategori = 'Semua';
    });
  }

  @override
  Widget build(BuildContext context) {
    _hitungHasil();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Filter Kos'),
        actions: [TextButton(onPressed: _reset, child: const Text('Reset'))],
      ),
      body: SafeArea(
        // SafeArea + ListView: aman di layar pendek dan saat keyboard muncul.
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            // Ringkasan hasil (Container + Padding).
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _jumlahHasil == 0
                          ? 'Tidak ada kos yang cocok dengan filter ini.'
                          : '$_jumlahHasil kos cocok dengan filter ini.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Bagian 1: rentang harga.
            _JudulBagian(
              nomor: '1',
              judul: 'Rentang Harga',
              keterangan: 'Per bulan',
            ),
            const SizedBox(height: 12),
            PriceFilterSlider(
              range: _rentang,
              onChanged: (RangeValues nilai) =>
                  setState(() => _rentang = nilai),
            ),
            const SizedBox(height: 20),

            // Bagian 2: kategori kos.
            _JudulBagian(
              nomor: '2',
              judul: 'Kategori Kos',
              keterangan: 'Pilih satu',
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: KosFilter.pilihanKategori.map((String kategori) {
                return ChoiceChip(
                  label: Text(kategori),
                  selected: _kategori == kategori,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _kategori = kategori),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Bagian 3: fasilitas (FilterChip reuse).
            _JudulBagian(
              nomor: '3',
              judul: 'Fasilitas',
              keterangan: 'Bisa pilih lebih dari satu',
            ),
            const SizedBox(height: 12),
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
            const SizedBox(height: 32),

            PrimaryButton(
              label: _jumlahHasil == 0
                  ? 'Terapkan (0 kos)'
                  : 'Terapkan ($_jumlahHasil kos)',
              icon: Icons.check_rounded,
              onPressed: _terapkan,
            ),
            const SizedBox(height: 8),
            Text(
              'Filter terakhir disimpan otomatis di perangkat.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Judul kecil per bagian filter (Row nomor + judul + keterangan).
class _JudulBagian extends StatelessWidget {
  const _JudulBagian({
    required this.nomor,
    required this.judul,
    required this.keterangan,
  });

  final String nomor;
  final String judul;
  final String keterangan;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.secondary,
            shape: BoxShape.circle,
          ),
          child: Text(
            nomor,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.onPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            judul,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 8),
        // Sisa lebar untuk keterangan; boleh menyusut di layar sempit.
        Flexible(
          child: Text(
            keterangan,
            textAlign: TextAlign.end,
            maxLines: 2,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}
