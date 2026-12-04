import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/kos.dart';
import '../providers/favorite_provider.dart';
import '../providers/kos_provider.dart';
import '../routes.dart';
import '../screens/home_screen.dart' show HomeScreenArgs;
import '../utils/error_messages.dart';
import '../utils/formatters.dart';
import '../widgets/app_drawer.dart';
import '../widgets/kos_card.dart';
import '../widgets/state_views.dart';

/// Kos yang Saya Simpan (/my-kos) - daftar kos yang disimpan pengguna.
///
/// Kos disimpan lewat ikon hati di Beranda/Detail. Di halaman ini pengguna
/// bisa melihat kembali simpanannya, mencarinya, dan menghapusnya dari
/// daftar simpanan (dengan konfirmasi).
///
/// Fitur halaman:
/// - Sinkronisasi + pull-to-refresh.
/// - Status offline ("dari cache lokal") dan error jaringan dengan tombol
///   coba lagi.
/// - Pencarian nama/alamat dan ringkasan jumlah + total harga simpanan.
/// - Satu proses hapus pada satu waktu, dibatalkan bila pengguna keluar
///   halaman di tengah jalan.
class MyKosScreen extends StatefulWidget {
  const MyKosScreen({super.key});

  @override
  State<MyKosScreen> createState() => _MyKosScreenState();
}

class _MyKosScreenState extends State<MyKosScreen> {
  final TextEditingController _cariController = TextEditingController();

  String _kataKunci = '';
  bool _menghapus = false;

  /// `true` selama muat pertama, untuk memisahkan "belum ada data" dari
  /// "sedang memuat".
  bool _muatPertama = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final KosProvider kos = context.read<KosProvider>();
      // Pastikan daftar kos tersedia untuk dicocokkan dengan ID simpanan.
      if (kos.semua.isEmpty) {
        await kos.muat();
      }
      if (!mounted) return;
      setState(() => _muatPertama = false);
    });
  }

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  /// Daftar kos simpanan, disaring dengan kata kunci pencarian.
  List<Kos> _daftarTampil(List<Kos> simpanan) {
    final String kunci = _kataKunci.trim().toLowerCase();
    if (kunci.isEmpty) return simpanan;
    return simpanan
        .where(
          (Kos item) =>
              item.nama.toLowerCase().contains(kunci) ||
              item.alamat.toLowerCase().contains(kunci),
        )
        .toList(growable: false);
  }

  /// Buka Beranda dalam mode pencarian untuk menambah simpanan baru.
  void _cariKosBaru() {
    Navigator.of(context).pushNamed(
      AppRoutes.home,
      arguments: const HomeScreenArgs(mulaiCari: true),
    );
  }

  Future<void> _hapus(Kos kos) async {
    final bool? yakin = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Hapus dari simpanan?'),
        content: Text(
          '${kos.nama} akan dihapus dari daftar kos yang kamu simpan.',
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
    final FavoriteProvider favorit = context.read<FavoriteProvider>();

    try {
      await favorit.toggle(kos);
      if (favorit.pesanError != null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Gagal menghapus: ${ErrorMessages.from(favorit.pesanError!)}',
            ),
          ),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(content: Text('${kos.nama} dihapus dari simpanan')),
        );
      }
    } finally {
      // Halaman bisa sudah ditutup saat permintaan berjalan.
      if (mounted) setState(() => _menghapus = false);
    }
  }

  /// Muat ulang manual (ikon refresh / tarik ke bawah / coba lagi).
  Future<void> _muatUlang(KosProvider kos) async {
    await kos.muatUlang();
    if (!mounted) return;
    setState(() => _muatPertama = false);
  }

  void _hapusKataKunci() {
    _cariController.clear();
    setState(() => _kataKunci = '');
  }

  @override
  Widget build(BuildContext context) {
    final KosProvider kos = context.watch<KosProvider>();
    final FavoriteProvider favorit = context.watch<FavoriteProvider>();
    final List<Kos> simpanan = favorit.daftarKos(kos.semua);
    final List<Kos> tampil = _daftarTampil(simpanan);

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('Kos yang Saya Simpan'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _menghapus ? null : () => _muatUlang(kos),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _menghapus ? null : _cariKosBaru,
        backgroundColor: AppColors.coral,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.search_rounded),
        label: const Text('Cari Kos'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_menghapus) const LinearProgressIndicator(),
            if (kos.dariCache && simpanan.isNotEmpty)
              _InfoBanner(
                icon: Icons.cloud_off_rounded,
                teks: 'Menampilkan data dari cache lokal (offline).',
              ),
            if (simpanan.isNotEmpty) _ringkasan(simpanan),
            if (simpanan.isNotEmpty) _kolomCari(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _muatUlang(kos),
                child: _isi(kos, favorit, simpanan, tampil),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Ringkasan jumlah kos simpanan dan total sewa per bulan.
  Widget _ringkasan(List<Kos> simpanan) {
    final int total = simpanan.fold<int>(
      0,
      (int jumlah, Kos item) => jumlah + item.harga,
    );

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.maroon.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      ),
      child: Row(
        children: [
          const Icon(Icons.bookmark_rounded, color: AppColors.maroon),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${simpanan.length} kos disimpan',
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  'Total sewa ${Formatters.rupiah(total)} /bulan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Kolom cari kos simpanan (nama / alamat).
  Widget _kolomCari() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: TextField(
        controller: _cariController,
        onChanged: (String nilai) => setState(() => _kataKunci = nilai),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Cari kos yang disimpan',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: _cariController.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Hapus pencarian',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: _hapusKataKunci,
                ),
        ),
      ),
    );
  }

  /// Urutan kondisi: loading -> error -> belum ada simpanan -> hasil cari
  /// kosong.
  Widget _isi(
    KosProvider kos,
    FavoriteProvider favorit,
    List<Kos> simpanan,
    List<Kos> tampil,
  ) {
    final bool sedangMuat = kos.memuat || favorit.memuat || _muatPertama;

    if (sedangMuat && simpanan.isEmpty) {
      return const LoadingView(message: 'Memuat kos simpanan...');
    }

    // Error hanya tampil bila memang tidak ada data untuk ditunjukkan;
    // jika cache tersedia, daftar tetap dipakai (banner offline sudah muncul).
    if (kos.pesanError != null && simpanan.isEmpty) {
      return ErrorView(
        message: kos.pesanError!,
        onRetry: () => _muatUlang(kos),
      );
    }

    if (simpanan.isEmpty) {
      // ListView agar pull-to-refresh tetap bisa dilakukan di layar kosong.
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 40, bottom: 96),
        children: [
          EmptyView(
            title: 'Belum ada kos yang kamu simpan',
            message:
                'Ketuk ikon hati pada kartu kos di Beranda untuk '
                'menyimpannya di sini.',
            icon: Icons.bookmark_border_rounded,
            actionLabel: 'Cari Kos',
            onAction: _cariKosBaru,
          ),
        ],
      );
    }

    if (tampil.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 40, bottom: 96),
        children: [
          EmptyView(
            title: 'Tidak ada kos yang cocok',
            message: 'Tidak ada kos simpanan yang cocok dengan "$_kataKunci".',
            icon: Icons.search_off_rounded,
            actionLabel: 'Hapus Pencarian',
            onAction: _hapusKataKunci,
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      itemCount: tampil.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (BuildContext context, int index) {
        final Kos item = tampil[index];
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
                'Disimpan',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AppColors.maroon),
              ),
            ),
          ),
          trailing: IconButton(
            tooltip: 'Hapus dari simpanan',
            visualDensity: VisualDensity.compact,
            onPressed: _menghapus ? null : () => _hapus(item),
            icon: const Icon(
              Icons.delete_rounded,
              color: AppColors.danger,
              size: 20,
            ),
          ),
        );
      },
    );
  }
}

/// Banner informasi kecil (mis. status offline) di bawah AppBar.
class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.icon, required this.teks});

  final IconData icon;
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.pinkLighter,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.coralDark),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              teks,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.coralDark),
            ),
          ),
        ],
      ),
    );
  }
}
