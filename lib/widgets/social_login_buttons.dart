import 'package:flutter/material.dart';

import '../config/app_theme.dart';

/// Tombol login sosial berbentuk lingkaran: hanya logo, tanpa teks.
///
/// [tooltip] tetap dipasang untuk aksesibilitas (pembaca layar / long press).
class TombolSosialIkon extends StatelessWidget {
  const TombolSosialIkon({
    super.key,
    required this.tooltip,
    required this.onPressed,
    required this.child,
    this.background,
    this.border,
    this.size = 35,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final Widget child;
  final Color? background;
  final Color? border;
  final double size;

  @override
  Widget build(BuildContext context) {
    final bool gelap = Theme.of(context).brightness == Brightness.dark;
    final Color bg =
        background ?? (gelap ? AppColors.darkSurfaceAlt : Colors.white);

    return Tooltip(
      message: tooltip,
      // Area sentuh minimal 44 px (Apple HIG) tanpa memperbesar lingkaran
      // yang terlihat.
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        child: Center(
          child: SizedBox(
            width: size,
            height: size,
            child: Material(
              color: bg,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onPressed,
                customBorder: const CircleBorder(),
                child: Ink(
                  decoration: ShapeDecoration(
                    shape: CircleBorder(
                      side: BorderSide(
                        color:
                            border ??
                            Colors.black.withValues(alpha: gelap ? 0.25 : 0.09),
                      ),
                    ),
                  ),
                  child: Center(child: child),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
