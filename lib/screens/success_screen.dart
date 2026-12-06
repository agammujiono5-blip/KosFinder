import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../widgets/brand_logo.dart';

/// Halaman sukses generik: ikon besar di dalam lingkaran + tombol "Lanjut".
///
/// Dipakai setelah registrasi berhasil dan setelah kos berhasil disimpan
/// (Job 8: halaman opsional dan data kembali ke halaman sebelumnya).
class SuccessScreen extends StatelessWidget {
  const SuccessScreen({
    super.key,
    required this.title,
    required this.message,
    this.actionLabel = 'Lanjut',
    this.keduaLabel,
    this.keduaHasil,
    this.showLogo = true,
  });

  final String title;
  final String message;
  final String actionLabel;

  /// Tombol sekunder opsional (mis. "Tambah Kos Lagi").
  final String? keduaLabel;

  /// Hasil yang dikirim kembali saat tombol sekunder ditekan.
  final Object? keduaHasil;

  final bool showLogo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: -60,
              right: -50,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  color: AppColors.accentSoft,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showLogo) ...[
                    const BrandLogo(size: 48),
                    const SizedBox(height: 24),
                  ] else
                    const SizedBox(height: 12),
                  const Spacer(),
                  Center(
                    child: Container(
                      width: 148,
                      height: 148,
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Container(
                          width: 104,
                          height: 104,
                          decoration: BoxDecoration(
                            color: AppColors.secondary,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.secondary.withValues(
                                  alpha: 0.2,
                                ),
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            color: AppColors.onPrimary,
                            size: 60,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textSecondary, height: 1.5),
                  ),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: () => _lanjut(context, true),
                    child: Text(actionLabel),
                  ),
                  if (keduaLabel != null) ...[
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () => _lanjut(context, keduaHasil),
                      child: Text(keduaLabel!),
                    ),
                  ],
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Kembali ke halaman sebelumnya sambil membawa hasil.
  void _lanjut(BuildContext context, Object? hasil) {
    final NavigatorState navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop(hasil);
    }
  }
}
