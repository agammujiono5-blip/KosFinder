import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../models/kos_filter.dart';
import '../utils/formatters.dart';

/// Slider rentang harga untuk halaman Filter (Job 2: data filter berupa List/Map).
///
/// Memakai `RangeSlider` yang nilainya ditampilkan di atas slider agar
/// pengguna tahu batas harga sebelum menerapkan filter.
class PriceFilterSlider extends StatelessWidget {
  const PriceFilterSlider({
    super.key,
    required this.range,
    required this.onChanged,
  });

  /// Nilai terpilih, selalu dua angka (min, max).
  final RangeValues range;
  final ValueChanged<RangeValues> onChanged;

  @override
  Widget build(BuildContext context) {
    final String min = Formatters.rupiah(range.start);
    final String max = Formatters.rupiah(range.end);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Row: dua kotak harga kiri-kanan.
        Row(
          children: [
            Expanded(
              child: _KotakHarga(label: 'Minimum', value: min),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _KotakHarga(label: 'Maksimum', value: max),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Labels hanya di ujung agar tidak padat di layar sempit.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                Formatters.rupiahSingkat(KosFilter.hargaMinimum),
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              Text(
                Formatters.rupiahSingkat(KosFilter.hargaMaksimum),
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        RangeSlider(
          values: range,
          min: KosFilter.hargaMinimum,
          max: KosFilter.hargaMaksimum,
          // Langkah Rp 50.000 agar angka mudah dibaca/diingat.
          divisions: 100,
          labels: RangeLabels(min, max),
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// Kotak kecil yang menampilkan nilai batas harga.
class _KotakHarga extends StatelessWidget {
  const _KotakHarga({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
