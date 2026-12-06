import 'package:flutter/material.dart';

import '../config/app_theme.dart';

/// Tombol utama berbentuk pill dengan status loading.
///
/// Dipakai ulang di Login, Registrasi, Form, dan Filter agar gaya tombol
/// konsisten dan logika "tombol nonaktif saat proses" tidak ditulis
/// berulang (Job 6: custom widget yang dipakai ulang).
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.outlined = false,
  });

  final String label;

  /// Null berarti tombol nonaktif.
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;

  /// Varian tombol bergaris (mis. "Batal").
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final Widget isi = isLoading
        ? const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: AppColors.onPrimary,
            ),
          )
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          );

    if (outlined) {
      return OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        child: Text(label),
      );
    }

    return ElevatedButton(onPressed: isLoading ? null : onPressed, child: isi);
  }
}
