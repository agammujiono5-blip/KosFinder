import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../providers/auth_provider.dart';

/// Avatar bulat berisi inisial nama pengguna.
///
/// Job 6: custom widget yang dipakai di header Beranda, Profil, dan Drawer.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    final AuthProvider auth = context.watch<AuthProvider>();
    final String inisial = auth.profil?.inisial ?? '?';

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.onPrimary, width: 2),
      ),
      alignment: Alignment.center,
      child: Text(
        inisial,
        style: TextStyle(
          color: AppColors.onPrimary,
          fontSize: size * 0.4,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
