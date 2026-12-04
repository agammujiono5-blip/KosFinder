import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../config/firebase_config.dart';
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
/// CRUD lengkap: tambah lewat tombol + (FAB) atau empty state, lihat (ketuk
/// kartu), ubah lewat ikon pensil, hapus lewat ikon tempat sampah + konfirmasi.
///
/// Fitur halaman:
/// - Sinkronisasi realtime + pull-to-refresh.
/// - Status offline ("dari cache lokal") dan error jaringan dengan tombol
///   coba lagi (sebelumnya error hanya diam-diam menampilkan empty state).
/// - Pencarian nama/alamat milik sendiri dan ringkasan jumlah + total harga.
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
      // Realtime agar kos yang ditambah dari perangkat lain langsung muncul.
      if (kos.semua.isEmpty || !FirebaseSetup.siap) {
        await kos.muat(realtime: FirebaseSetup.siap);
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

  /// Daftar milik pengguna, disaring dengan kata kunci pencarian.
  List<Kos> _daftarTampil(KosProvider kos, String uid) {
    final List<Kos> milik = kos.milik(uid);
    final String kunci = _kataKunci.trim().toLowerCase();
    if (kunci.isEmpty) return milik;
    return milik
        .where(
          (Kos item) =>
              item.nama.toLowerCase().contains(kunci) ||
              item.alamat.toLowerCase().contains(kunci),
        )
        .toList(growable: false);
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
    final AuthProvider auth = context.watch<AuthProvider>();
    final KosProvider kos = context.watch<KosProvider>();
    final String uid = auth.uid ?? '';
    final List<Kos> semuaMilik = kos.milik(uid);
    final List<Kos> tampil = _daftarTampil(kos, uid);

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('Kos Saya'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _menghapus ? null : () => _muatUlang(kos),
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
            if (kos.dariCache && semuaMilik.isNotEmpty)
              _InfoBanner(
                icon: Icons.cloud_off_rounded,
                teks: 'Menampilkan data dari cache lokal (offline).',
              ),
            if (semuaMilik.isNotEmpty) _ringkasan(semuaMilik),
            if (semuaMilik.isNotEmpty) _kolomCari(),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => _muatUlang(kos),
                child: _isi(kos, semuaMilik, tampil),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Ringkasan jumlah kos dan total pendapatan sewa per bulan.
  Widget _ringkasan(List<Kos> milik) {
    final int total = milik.fold<int>(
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
          const Icon(Icons.holiday_village_rounded, color: AppColors.maroon),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${milik.length} kos terpasang',
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  'Potensi sewa ${Formatters.rupiah(total)} /bulan',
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

  /// Kolom cari milik sendiri (nama / alamat).
  Widget _kolomCari() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: TextField(
        controller: _cariController,
        onChanged: (String nilai) => setState(() => _kataKunci = nilai),
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Cari kos saya',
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

  /// Urutan kondisi: loading -> error -> belum ada kos -> hasil cari kosong.
  Widget _isi(KosProvider kos, List<Kos> semuaMilik, List<Kos> tampil) {
    final bool sedangMuat = kos.memuat || _muatPertama;

    if (sedangMuat && semuaMilik.isEmpty) {
      return const LoadingView(message: 'Memuat kos saya...');
    }

    // Error hanya tampil bila memang tidak ada data untuk ditunjukkan;
    // jika cache tersedia, daftar tetap dipakai (banner offline sudah muncul).
    if (kos.pesanError != null && semuaMilik.isEmpty) {
      return ErrorView(
        message: kos.pesanError!,
        onRetry: () => _muatUlang(kos),
      );
    }

    if (semuaMilik.isEmpty) {
      // ListView agar pull-to-refresh tetap bisa dilakukan di layar kosong.
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 40, bottom: 96),
        children: [
          EmptyView(
            title: 'Belum ada kos yang kamu pasang',
            message:
                'Tambahkan kos pertamamu. Data akan tersimpan di Firestore '
                'dan cache lokal.',
            icon: Icons.add_home_work_rounded,
            actionLabel: 'Tambah Kos',
            onAction: () => _bukaForm(),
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
            message: 'Tidak ada kos saya yang cocok dengan "$_kataKunci".',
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
