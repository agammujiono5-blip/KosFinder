import 'package:flutter/material.dart';

import '../config/app_theme.dart';

/// Pesan error/sukses di dalam form (lebih terlihat dari SnackBar).
class FormMessage extends StatelessWidget {
  const FormMessage({super.key, required this.message, this.isError = true});

  /// Null/empty berarti tidak menampilkan apa pun.
  final String? message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    if (message == null || message!.isEmpty) return const SizedBox.shrink();

    final Color warna = isError ? AppColors.danger : AppColors.success;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        border: Border.all(color: warna.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_rounded,
            color: warna,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message!,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: warna),
            ),
          ),
        ],
      ),
    );
  }
}
