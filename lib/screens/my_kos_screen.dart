import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/kos.dart';
import '../providers/auth_provider.dart';
import '../providers/kos_provider.dart';
import '../routes.dart';
import '../utils/error_messages.dart';
import '../utils/formatters.dart';
import '../widgets/app_drawer.dart';
import '../widgets/kos_card.dart';
import '../widgets/state_views.dart';

/// Kos Saya (/my-kos) - daftar kos milik pengguna dengan aksi ubah/hapus.
///
/// CRUD lengkap: tambah lewat drawer/form, lihat (ketuk kartu), ubah lewat
/// ikon pensil, hapus lewat ikon tempat sampah + konfirmasi.
class MyKosScreen extends StatefulWidget {
  const MyKosScreen({super.key});

  @override
  State<MyKosScreen> createState() => _MyKosScreenState();
}

class _MyKosScreenState extends State<MyKosScreen> {
  bool _menghapus = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final KosProvider kos = context.read<KosProvider>();
      if (kos.semua.isEmpty) await kos.muat();
    });
  }

  Future<void> _bukaForm([Kos? kos]) async {
    // Mengembalikan true bila data tersimpan (Job 8: kembali ke halaman).
    final bool? tersimpan = await Navigator.of(context)
        .pushNamed<bool>(AppRoutes.form, arguments: kos);

    if (tersimpan == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            kos == null ? 'Kos baru ditambahkan' : 'Kos diperbarui',
          ),
        ),
      );
    }
  }

  Future<void> _hapus(Kos kos) async {
    final bool? yakin = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Hapus kos ini?'),
        content: Text(
          '${kos.nama} akan dihapus permanen dari Firestore dan cache lokal.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );

    if (yakin != true || !mounted) return;

    setState(() => _menghapus = true);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final KosProvider provider = context.read<KosProvider>();

    try {
      await provider.hapus(kos.id);
      messenger.showSnackBar(
        SnackBar(content: Text('${kos.nama} berhasil dihapus')),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus: ${ErrorMessages.from(error)}'),
        ),
      );
    } finally {
      if (mounted) setState(() => _menghapus = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AuthProvider auth = context.watch<AuthProvider>();
    final KosProvider kos = context.watch<KosProvider>();
    final List<Kos> milik = kos.milik(auth.uid ?? '');

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('Kos Saya'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _menghapus ? null : kos.muatUlang,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _menghapus ? null : () => _bukaForm(),
        backgroundColor: AppColors.coral,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah Kos'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_menghapus) const LinearProgressIndicator(),
            if (kos.dariCache)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.pinkLighter,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                ),
                child: Text(
                  'Menampilkan data dari cache lokal.',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.coralDark),
                ),
              ),
            Expanded(child: _isi(kos, milik)),
          ],
        ),
      ),
    );
  }

  Widget _isi(KosProvider kos, List<Kos> milik) {
    if (kos.memuat && kos.semua.isEmpty) {
      return const LoadingView(message: 'Memuat kos saya...');
    }

    if (milik.isEmpty) {
      return EmptyView(
        title: 'Belum ada kos yang kamu pasang',
        message: 'Tambahkan kos pertamamu. Data akan tersimpan di Firestore dan cache lokal.',
        icon: Icons.add_home_work_rounded,
        actionLabel: 'Tambah Kos',
        onAction: () => _bukaForm(),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      itemCount: milik.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (BuildContext context, int index) {
        final Kos item = milik[index];
        return KosListItemCard(
          imageUrl: item.fotoUrl,
          nama: item.nama,
          harga: '${Formatters.rupiah(item.harga)} /bln',
          alamat: item.alamat,
          kategori: item.kategori,
          onTap: () =>
              Navigator.of(context)
                  .pushNamed(AppRoutes.detail, arguments: item),
          badge: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.maroon.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Diunggah ${Formatters.tanggalRelatif(item.createdAt)}',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AppColors.maroon),
              ),
            ),
          ),
          // Dua aksi: ubah dan hapus.
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Ubah kos',
                visualDensity: VisualDensity.compact,
                onPressed: _menghapus ? null : () => _bukaForm(item),
                icon: const Icon(
                  Icons.edit_rounded,
                  color: AppColors.coral,
                  size: 20,
                ),
              ),
              IconButton(
                tooltip: 'Hapus kos',
                visualDensity: VisualDensity.compact,
                onPressed: _menghapus ? null : () => _hapus(item),
                icon: const Icon(
                  Icons.delete_rounded,
                  color: AppColors.danger,
                  size: 20,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
