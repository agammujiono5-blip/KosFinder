import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/kos.dart';
import '../providers/auth_provider.dart';
import '../providers/favorite_provider.dart';
import '../providers/kos_provider.dart';
import '../routes.dart';
import '../utils/formatters.dart';
import '../widgets/app_drawer.dart';
import '../widgets/kos_card.dart';
import '../widgets/state_views.dart';

/// Favorit (/favorites) - daftar kos yang ditandai pengguna.
///
/// Struktur: ListView + kartu pink reusable (KosListItemCard) + tombol
/// hapus dari favorit. Data diambil dari FavoriteProvider lalu dicocokkan
/// dengan daftar kos.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Pastikan daftar kos tersedia untuk dicocokkan dengan ID favorit.
      final KosProvider kos = context.read<KosProvider>();
      if (kos.semua.isEmpty) {
        await kos.muat();
      }
    });
  }

  Future<void> _hapus(Kos kos) async {
    final bool? dikonfirmasi = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Hapus dari favorit?'),
        content: Text('${kos.nama} akan dihapus dari daftar favoritmu.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (dikonfirmasi != true || !mounted) return;

    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final FavoriteProvider favorit = context.read<FavoriteProvider>();
    await favorit.toggle(kos);
    messenger.showSnackBar(
      SnackBar(content: Text('${kos.nama} dihapus dari favorit')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final FavoriteProvider favorit = context.watch<FavoriteProvider>();
    final KosProvider kos = context.watch<KosProvider>();
    final List<Kos> daftar = favorit.daftarKos(kos.semua);

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('Favorit'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.pinkLighter,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${daftar.length} kos',
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: AppColors.coralDark),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(child: _isi(favorit, kos, daftar)),
    );
  }

  Widget _isi(FavoriteProvider favorit, KosProvider kos, List<Kos> daftar) {
    if (favorit.memuat && daftar.isEmpty) {
      return const LoadingView(message: 'Memuat favorit...');
    }

    if (favorit.pesanError != null && daftar.isEmpty) {
      return ErrorView(
        message: 'Favorit gagal dimuat: ${favorit.pesanError}',
        onRetry: () async {
          await kos.muatUlang();
          if (!mounted) return;
          await favorit.muat(uid: context.read<AuthProvider>().uid);
        },
      );
    }

    if (daftar.isEmpty) {
      return EmptyView(
        title: 'Belum ada kos favorit',
        message: 'Ketuk ikon hati pada kartu kos di Beranda untuk menyimpannya di sini.',
        icon: Icons.favorite_border_rounded,
        actionLabel: 'Jelajahi Beranda',
        onAction: () =>
            Navigator.of(context)
                .pushNamedAndRemoveUntil(AppRoutes.home, (_) => false),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: daftar.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (BuildContext context, int index) {
        final Kos item = daftar[index];
        return KosListItemCard(
          variant: KosCardVariant.pink,
          imageUrl: item.fotoUrl,
          nama: item.nama,
          harga: '${Formatters.rupiah(item.harga)} /bln',
          alamat: item.alamat,
          kategori: item.kategori,
          onTap: () =>
              Navigator.of(context)
                  .pushNamed(AppRoutes.detail, arguments: item),
          trailing: IconButton(
            tooltip: 'Hapus dari favorit',
            onPressed: () => _hapus(item),
            icon: const Icon(
              Icons.delete_rounded,
              color: AppColors.coral,
              size: 20,
            ),
          ),
        );
      },
    );
  }
}
