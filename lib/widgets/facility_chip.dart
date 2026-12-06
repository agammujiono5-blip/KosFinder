import 'package:flutter/material.dart';

import '../config/app_theme.dart';

/// Chip fasilitas yang bisa dipilih (Job 2: List fasilitas).
///
/// Dipakai di Filter (pilihan), Detail Kos (daftar fasilitas), dan
/// Kos Saya (ringkasan). Tampilannya mengikuti Material 3 tapi tetap
/// sesuai gaya coral aplikasi.
class FacilityChip extends StatelessWidget {
  const FacilityChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onSelected,
    this.compact = false,
  });

  final String label;
  final bool selected;

  /// Null berarti chip hanya informasi (tidak bisa diketuk).
  final ValueChanged<bool>? onSelected;
  final bool compact;

  IconData get _icon {
    switch (label) {
      case 'WiFi':
        return Icons.wifi_rounded;
      case 'AC':
        return Icons.ac_unit_rounded;
      case 'Kamar mandi dalam':
        return Icons.shower_rounded;
      case 'Parkir':
        return Icons.local_parking_rounded;
      case 'Dapur':
        return Icons.countertops_rounded;
      default:
        return Icons.check_circle_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color foreground = selected
        ? AppColors.onPrimary
        : AppColors.textPrimary;
    final Color background = selected
        ? AppColors.secondary
        : AppColors.accentSoft;

    final Widget isi = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(_icon, size: compact ? 15 : 17, color: foreground),
        SizedBox(width: compact ? 4 : 6),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: foreground,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );

    final EdgeInsets padding = EdgeInsets.symmetric(
      horizontal: compact ? 10 : 14,
      vertical: compact ? 6 : 10,
    );

    if (onSelected == null) {
      // Versi informasi: hanya kotak berwarna.
      return Container(
        padding: padding,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: isi,
      );
    }

    return FilterChip(
      selected: selected,
      onSelected: onSelected,
      showCheckmark: false,
      padding: padding,
      label: isi,
      backgroundColor: background,
      selectedColor: AppColors.secondary,
      shape: const StadiumBorder(side: BorderSide.none),
    );
  }
}
