import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../config/firebase_config.dart';
import '../config/app_theme.dart';
import '../models/kos.dart';
import '../models/kos_filter.dart';
import '../models/lokasi_kampus.dart';
import '../providers/auth_provider.dart';
import '../providers/favorite_provider.dart';
import '../providers/kos_provider.dart';
import '../providers/settings_provider.dart';
import '../routes.dart';
import '../utils/formatters.dart';
import '../widgets/app_drawer.dart';
import '../widgets/kos_cards.dart';
import '../widgets/state_views.dart';
import '../widgets/user_avatar.dart';

/// Beranda (/home) - layar utama daftar kos.
///
/// 1. Header: lokasi kampus + avatar profil
/// 2. Kolom cari (memfilter nama/alamat)
/// 3. Chip kategori (Semua, Putra, Putri, Campur)
/// 4. Banner maroon "Kos Terdekat dari Kampus" (tombol muat ulang)
/// 5. Daftar kos (Job 6: ListView + KosCard)
/// 6. Tombol filter -> halaman Filter
///
/// Mode "Cari Kos" (dibuka dari drawer): argumen [HomeScreenArgs] membuat
/// kolom cari langsung fokus dan kategori awal langsung terpilih.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.args});

  /// Argumen opsional dari route (mis. dari menu "Cari Kos" di drawer).
  final HomeScreenArgs? args;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

/// Argumen route Beranda.
class HomeScreenArgs {
  const HomeScreenArgs({this.mulaiCari = false, this.kategori});

  /// `true` bila dibuka dari menu "Cari Kos": kolom cari langsung fokus.
  final bool mulaiCari;

  /// Kategori awal yang langsung diterapkan (mis. `Putra`). `null` atau
  /// `Semua` berarti tidak mengubah filter kategori.
  final String? kategori;
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _cariController = TextEditingController();
  final FocusNode _cariFocus = FocusNode();
  String _kataKunci = '';

  /// Penanda agar SnackBar mode lokal tidak muncul berulang.
  bool _modeLokalDitampilkan = false;

  /// Firebase belum siap (offline saat aplikasi dibuka) -> hanya cache.
  void _peringatanModeLokal() {
    if (FirebaseSetup.siap || _modeLokalDitampilkan) return;
    _modeLokalDitampilkan = true;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Data contoh dibaca dari cache offline. CRUD dan login butuh Firebase '
          'aktif (periksa koneksi lalu buka ulang aplikasi).',
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    // Muat saat pertama kali: cache dulu, lalu Firestore realtime.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await _terapkanArgumen();
      if (!mounted) return;
      await context.read<KosProvider>().muat(realtime: true);
      if (!mounted) return;
      _peringatanModeLokal();
    });
  }

  /// Menerapkan argumen dari menu "Cari Kos" (kategori awal + fokus kolom).
  Future<void> _terapkanArgumen() async {
    final HomeScreenArgs? args = widget.args;
    if (args == null) return;

    final String? kategori = args.kategori;
    if (kategori != null && kategori != 'Semua') {
      final KosProvider kos = context.read<KosProvider>();
      await kos.terapkanFilter(kos.filter.copyWith(kategori: kategori));
    }

    if (args.mulaiCari && mounted) {
      _cariFocus.requestFocus();
    }
  }

  @override
  void dispose() {
    _cariController.dispose();
    _cariFocus.dispose();
    super.dispose();
  }

  /// Gabungkan filter halaman Filter dengan kotak cari (List.where).
  List<Kos> _daftarTampil(KosProvider kos) {
    final List<Kos> dasar = kos.terfilter;
    final String kunci = _kataKunci.trim().toLowerCase();
    if (kunci.isEmpty) return dasar;

    return dasar
        .where(
          (Kos item) =>
              item.nama.toLowerCase().contains(kunci) ||
              item.alamat.toLowerCase().contains(kunci),
        )
        .toList(growable: false);
  }

  Future<void> _tambahFavorit(Kos kos) async {
    final FavoriteProvider favorit = context.read<FavoriteProvider>();
    final bool kini = await favorit.toggle(kos);

    if (!mounted) return;
    if (favorit.pesanError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Favorit gagal diperbarui. Coba lagi.')),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          kini
              ? '${kos.nama} ditambahkan ke favorit'
              : '${kos.nama} dihapus dari favorit',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _ubahKategori(String kategori) async {
    final KosProvider kos = context.read<KosProvider>();
    await kos.terapkanFilter(kos.filter.copyWith(kategori: kategori));
  }

  /// "Ganti lokasi": pilih kampus/titik di Maps sebagai patokan Beranda.
  Future<void> _gantiLokasi() async {
    final bool? berubah = await Navigator.of(context)
        .pushNamed<bool>(AppRoutes.gantiLokasi);
    if (berubah == true && mounted) {
      final String nama = context.read<SettingsProvider>().lokasiKampus.nama;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Lokasi diubah ke $nama')));
    }
  }

  Future<void> _bukaFilter() async {
    // Filter mengembalikan KosFilter melalui Navigator.pop (Job 8).
    final KosFilter? hasil = await Navigator.of(context).pushNamed<KosFilter>(
      AppRoutes.filter,
      arguments: context.read<KosProvider>().filter,
    );
    if (hasil == null || !mounted) return;
    await context.read<KosProvider>().terapkanFilter(hasil);
  }

  @override
  Widget build(BuildContext context) {
    final KosProvider kos = context.watch<KosProvider>();
    final FavoriteProvider favorit = context.watch<FavoriteProvider>();
    final LokasiKampus lokasi = context.watch<SettingsProvider>().lokasiKampus;
    final List<Kos> daftar = _daftarTampil(kos);

    return Scaffold(
      drawer: const AppDrawer(),
      // Akses cepat tambah kos (tombol melayang di tengah bottom nav
      // ditambahkan pada tahap berikutnya; ini pintasan yang sama).
      floatingActionButton: FloatingActionButton(
        heroTag: 'tambah-kos-beranda',
        tooltip: 'Tambah kos',
        onPressed: () async {
          final bool? berhasil = await Navigator.of(context)
              .pushNamed<bool>(AppRoutes.form);
          if (berhasil == true && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Kos baru berhasil ditambahkan')),
            );
          }
        },
        backgroundColor: AppColors.coral,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add_home_rounded),
      ),
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            const Icon(
              Icons.location_on_rounded,
              color: AppColors.coral,
              size: 20,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Lokasi kamu',
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: AppColors.textMuted),
                  ),
                  InkWell(
                    onTap: _gantiLokasi,
                    borderRadius: BorderRadius.circular(6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            lokasi.nama,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.edit_location_alt_outlined,
                          size: 16,
                          color: AppColors.coral,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Buka profil',
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.profile),
            icon: const UserAvatar(size: 36),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: kos.muatUlang,
        child: ListView(
          // Selalu bisa di-scroll agar pull-to-refresh tetap jalan.
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            _KolomCari(
              controller: _cariController,
              focusNode: _cariFocus,
              onChanged: (String nilai) => setState(() => _kataKunci = nilai),
              onClear: () {
                _cariController.clear();
                setState(() => _kataKunci = '');
              },
              onFilter: _bukaFilter,
              jumlahFilter: kos.filter.jumlahAktif,
            ),
            const SizedBox(height: 16),
            _ChipKategori(
              terpilih: kos.filter.kategori,
              onPilih: _ubahKategori,
            ),
            const SizedBox(height: 16),
            _BannerTerdekat(
              jumlah: daftar.length,
              namaLokasi: lokasi.nama,
              onRefresh: kos.muatUlang,
              onGantiLokasi: _gantiLokasi,
              sedangMemuat: kos.memuat,
            ),
            if (kos.dariCache) ...[
              const SizedBox(height: 12),
              const _InfoBanner(
                icon: Icons.cloud_off_rounded,
                teks: 'Menampilkan data dari penyimpanan lokal (offline).',
              ),
            ],
            if (kos.filter.aktif) ...[
              const SizedBox(height: 12),
              _RingkasanFilter(filter: kos.filter, onReset: kos.resetFilter),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Kos di sekitar kampus',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  '${daftar.length} kos',
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _isiDaftar(kos, favorit, daftar),
          ],
        ),
      ),
    );
  }

  /// Urutan kondisi: loading -> error -> kosong -> data.
  Widget _isiDaftar(
    KosProvider kos,
    FavoriteProvider favorit,
    List<Kos> daftar,
  ) {
    if (kos.memuat && kos.semua.isEmpty) {
      return const SizedBox(
        height: 320,
        child: LoadingView(message: 'Memuat kos sekitar kampus...'),
      );
    }

    if (kos.pesanError != null && kos.semua.isEmpty) {
      return SizedBox(
        height: 340,
        child: ErrorView(message: kos.pesanError!, onRetry: kos.muatUlang),
      );
    }

    if (kos.semua.isEmpty) {
      return SizedBox(
        height: 340,
        child: EmptyView(
          title: 'Belum ada kos',
          message:
              'Database masih kosong. Muat data contoh lewat tombol di '
              'bawah ini, atau tambahkan kos pertama.',
          icon: Icons.holiday_village_rounded,
          actionLabel: 'Muat Data Contoh',
          onAction: _seedContoh,
        ),
      );
    }

    if (daftar.isEmpty) {
      return SizedBox(
        height: 320,
        child: EmptyView(
          title: 'Tidak ada kos yang cocok',
          message: 'Coba ubah kata kunci, kategori, atau filter harga.',
          actionLabel: 'Hapus Filter',
          onAction: () async {
            await kos.resetFilter();
            if (!mounted) return;
            setState(() {
              _cariController.clear();
              _kataKunci = '';
            });
          },
        ),
      );
    }

    // ListView.builder dengan shrinkWrap karena berada di dalam ListView
    // induk. Jumlah item sedikit (8-20) sehingga aman.
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: daftar.length,
      separatorBuilder: (_, _) => const SizedBox(height: 16),
      itemBuilder: (BuildContext context, int index) {
        final Kos item = daftar[index];
        return KosCard(
          kos: item,
          isFavorit: favorit.isFavorit(item.id),
          onToggleFavorit: () => _tambahFavorit(item),
        );
      },
    );
  }

  /// Seed 8 data contoh ke Firestore (untuk demo/pengujian).
  Future<void> _seedContoh() async {
    final AuthProvider auth = context.read<AuthProvider>();
    final String owner = auth.uid ?? AppConfig.demoOwnerId;

    try {
      final int jumlah = await context.read<KosProvider>().seedDataContoh(
        owner,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            jumlah > 0
                ? '$jumlah data contoh berhasil ditambahkan.'
                : 'Data sudah ada, seed dilewati.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat data contoh: $error')),
      );
    }
  }
}

/// Kolom cari + tombol filter dengan badge jumlah filter aktif.
class _KolomCari extends StatelessWidget {
  const _KolomCari({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onClear,
    required this.onFilter,
    required this.jumlahFilter,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final VoidCallback onFilter;
  final int jumlahFilter;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            onChanged: onChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Cari kos atau alamat',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: controller.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Hapus pencarian',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: onClear,
                    ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        // Badge kecil menunjukkan filter aktif.
        Badge(
          isLabelVisible: jumlahFilter > 0,
          label: Text('$jumlahFilter'),
          backgroundColor: AppColors.coral,
          child: Material(
            color: AppColors.coral,
            borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
              onTap: onFilter,
              child: const SizedBox(
                width: 56,
                height: 56,
                child: Icon(Icons.tune_rounded, color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Chip kategori dari [KosFilter.pilihanKategori].
class _ChipKategori extends StatelessWidget {
  const _ChipKategori({required this.terpilih, required this.onPilih});

  final String terpilih;
  final ValueChanged<String> onPilih;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: KosFilter.pilihanKategori.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (BuildContext context, int index) {
          final String kategori = KosFilter.pilihanKategori[index];
          final bool aktif = kategori == terpilih;
          return ChoiceChip(
            label: Text(kategori),
            selected: aktif,
            showCheckmark: false,
            onSelected: (_) => onPilih(kategori),
          );
        },
      ),
    );
  }
}

/// Banner merah tua (maroon) berisi ringkasan kos terdekat.
class _BannerTerdekat extends StatelessWidget {
  const _BannerTerdekat({
    required this.jumlah,
    required this.namaLokasi,
    required this.onRefresh,
    required this.onGantiLokasi,
    required this.sedangMemuat,
  });

  final int jumlah;
  final String namaLokasi;
  final VoidCallback onRefresh;
  final VoidCallback onGantiLokasi;
  final bool sedangMemuat;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        // Warna maroon spesifik dari desain (disimpan lokal agar warna
        // banner tetap sama di tema gelap).
        color: AppColors.maroon,
        borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        boxShadow: AppTheme.softShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kos Terdekat dari Kampus',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$jumlah kos siap dilihat di sekitar $namaLokasi',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: onGantiLokasi,
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                  ),
                  icon: const Icon(Icons.edit_location_alt_rounded, size: 16),
                  label: const Text('Ganti lokasi'),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Material(
            color: Colors.white.withValues(alpha: 0.14),
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: 'Muat ulang',
              onPressed: sedangMemuat ? null : onRefresh,
              icon: sedangMemuat
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.refresh_rounded, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pemberitahuan kecil (mis. sedang offline).
class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.icon, required this.teks});

  final IconData icon;
  final String teks;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.pinkLighter,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.coralDark),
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

/// Ringkasan filter aktif + tombol reset.
class _RingkasanFilter extends StatelessWidget {
  const _RingkasanFilter({required this.filter, required this.onReset});

  final KosFilter filter;
  final Future<void> Function() onReset;

  @override
  Widget build(BuildContext context) {
    final String harga =
        '${Formatters.rupiahSingkat(filter.minHarga)} - ${Formatters.rupiahSingkat(filter.maxHarga)}';
    final String fasilitas = filter.fasilitas.isEmpty
        ? ''
        : ' • ${filter.fasilitas.join(', ')}';

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.pinkSoft),
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.filter_alt_rounded,
            size: 18,
            color: AppColors.coral,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$harga$fasilitas',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          TextButton(onPressed: onReset, child: const Text('Reset')),
        ],
      ),
    );
  }
}
