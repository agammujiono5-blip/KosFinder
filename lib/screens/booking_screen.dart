import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/booking.dart';
import '../models/kos.dart';
import '../providers/booking_provider.dart';
import '../providers/kos_provider.dart';
import '../routes.dart';
import '../utils/error_messages.dart';
import '../utils/formatters.dart';
import '../widgets/app_drawer.dart';
import '../widgets/state_views.dart';

/// Booking Kos (/booking) - daftar pemesanan kos milik pengguna.
///
/// Fitur CRUD:
/// - Create : tombol "Booking Baru" -> form booking.
/// - Read   : daftar booking + detail singkat di setiap kartu.
/// - Update : ikon ubah / "Ajukan selesai" (status).
/// - Delete : hapus booking dengan konfirmasi.
class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final TextEditingController _cariController = TextEditingController();
  String _kataKunci = '';
  bool _sedangProses = false;

  @override
  void dispose() {
    _cariController.dispose();
    super.dispose();
  }

  /// Buka form booking. [kos] diisi bila user memilih "Booking Kos Ini"
  /// dari halaman Detail.
  ///
  /// Form dibuka **langsung** tanpa menunggu jaringan. Kalau daftar kos
  /// masih kosong, form menampilkan loading + tombol "Coba Lagi" sendiri
  /// (lihat `BookingFormScreen`). Dulu fungsi ini menunggu `muat()` lebih
  /// dulu, sehingga di jaringan lambat/offline tombol terasa tidak
  /// bereaksi.
  Future<void> _bukaForm({Booking? booking, Kos? kos}) async {
    // Tanpa login, simpan booking pasti gagal: beri tahu sejak awal.
    if (!context.read<BookingProvider>().siap) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Masuk dulu untuk membuat booking kos.'),
          action: SnackBarAction(label: 'Masuk', onPressed: _keMasuk),
        ),
      );
      return;
    }

    final KosProvider kosProvider = context.read<KosProvider>();
    // Muat di latar belakang: tidak di-await agar navigasi tidak tertahan.
    if (kosProvider.semua.isEmpty) {
      unawaited(kosProvider.muat());
    }

    final bool? berhasil = await Navigator.of(context).pushNamed<bool>(
      AppRoutes.bookingForm,
      arguments: BookingFormArgs(booking: booking, kos: kos),
    );
    if (berhasil == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            booking == null
                ? 'Booking berhasil dibuat.'
                : 'Booking diperbarui.',
          ),
        ),
      );
    }
  }

  void _keMasuk() {
    if (!mounted) return;
    Navigator.of(context).pushNamed(AppRoutes.login);
  }

  Future<void> _hapus(Booking booking) async {
    final bool? yakin = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Hapus booking?'),
        content: Text(
          'Booking ${booking.namaKos} (kamar ${booking.kamar}) akan dihapus '
          'permanen.',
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
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;

    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final BookingProvider provider = context.read<BookingProvider>();
    setState(() => _sedangProses = true);
    try {
      await provider.hapus(booking.id);
      messenger.showSnackBar(const SnackBar(content: Text('Booking dihapus.')));
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus: ${ErrorMessages.from(error)}'),
        ),
      );
    } finally {
      if (mounted) setState(() => _sedangProses = false);
    }
  }

  Future<void> _ubahStatus(Booking booking, StatusBooking status) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final BookingProvider provider = context.read<BookingProvider>();
    setState(() => _sedangProses = true);
    try {
      await provider.ubahStatus(booking, status);
      messenger.showSnackBar(
        SnackBar(content: Text('Status booking: ${status.label}.')),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal mengubah: ${ErrorMessages.from(error)}')),
      );
    } finally {
      if (mounted) setState(() => _sedangProses = false);
    }
  }

  List<Booking> _tampil(List<Booking> daftar) {
    final String kunci = _kataKunci.trim().toLowerCase();
    if (kunci.isEmpty) return daftar;
    return daftar
        .where(
          (Booking item) =>
              item.namaKos.toLowerCase().contains(kunci) ||
              item.kamar.toLowerCase().contains(kunci),
        )
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final BookingProvider provider = context.watch<BookingProvider>();
    final List<Booking> daftar = _tampil(provider.daftar);

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('Booking Kos'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _sedangProses ? null : provider.muatUlang,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _sedangProses ? null : () => _bukaForm(),
        backgroundColor: AppColors.secondary,
        foregroundColor: AppColors.onPrimary,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Booking Baru'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_sedangProses) const LinearProgressIndicator(),
            if (provider.dariCache && provider.daftar.isNotEmpty)
              _InfoBanner(
                icon: Icons.cloud_off_rounded,
                teks: 'Menampilkan booking dari cache lokal (offline).',
              ),
            if (provider.daftar.isNotEmpty) _ringkasan(provider.daftar),
            if (provider.daftar.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: TextField(
                  controller: _cariController,
                  onChanged: (String nilai) =>
                      setState(() => _kataKunci = nilai),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Cari nama kos atau kamar',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _cariController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Hapus pencarian',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _cariController.clear();
                              setState(() => _kataKunci = '');
                            },
                          ),
                  ),
                ),
              ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: provider.muatUlang,
                child: _isi(provider, daftar),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ringkasan(List<Booking> daftar) {
    final List<Booking> aktif = daftar
        .where((Booking b) => b.status == StatusBooking.aktif)
        .toList(growable: false);
    final int total = aktif.fold<int>(
      0,
      (int jumlah, Booking b) => jumlah + b.total,
    );

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      ),
      child: Row(
        children: [
          const Icon(Icons.event_available_rounded, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${aktif.length} booking aktif',
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  'Total ${Formatters.rupiah(total)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _isi(BookingProvider provider, List<Booking> daftar) {
    if (provider.memuat && provider.daftar.isEmpty) {
      return const LoadingView(message: 'Memuat booking...');
    }

    if (provider.pesanError != null && provider.daftar.isEmpty) {
      return ErrorView(
        message: provider.pesanError!,
        onRetry: provider.muatUlang,
      );
    }

    if (provider.daftar.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 40, bottom: 96),
        children: [
          EmptyView(
            title: 'Belum ada booking',
            message:
                'Pesan kos langsung dari halaman Detail kos, atau tekan '
                '"Booking Baru" untuk memilih kos dari daftar.',
            icon: Icons.event_note_rounded,
            actionLabel: 'Booking Baru',
            onAction: () => _bukaForm(),
          ),
        ],
      );
    }

    if (daftar.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 40, bottom: 96),
        children: [
          EmptyView(
            title: 'Tidak ada booking cocok',
            message: 'Tidak ada booking yang cocok dengan "$_kataKunci".',
            icon: Icons.search_off_rounded,
            actionLabel: 'Hapus Pencarian',
            onAction: () {
              _cariController.clear();
              setState(() => _kataKunci = '');
            },
          ),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      itemCount: daftar.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (BuildContext context, int index) {
        return _KartuBooking(
          booking: daftar[index],
          aktif: !_sedangProses,
          onUbah: () => _bukaForm(booking: daftar[index]),
          onHapus: () => _hapus(daftar[index]),
          onSelesai: () => _ubahStatus(daftar[index], StatusBooking.selesai),
          onBatalkan: () =>
              _ubahStatus(daftar[index], StatusBooking.dibatalkan),
        );
      },
    );
  }
}

/// Kartu satu booking dengan aksi ubah/hapus/status.
class _KartuBooking extends StatelessWidget {
  const _KartuBooking({
    required this.booking,
    required this.aktif,
    required this.onUbah,
    required this.onHapus,
    required this.onSelesai,
    required this.onBatalkan,
  });

  final Booking booking;
  final bool aktif;
  final VoidCallback onUbah;
  final VoidCallback onHapus;
  final VoidCallback onSelesai;
  final VoidCallback onBatalkan;

  Color get _warnaStatus {
    switch (booking.status) {
      case StatusBooking.aktif:
        return AppColors.success;
      case StatusBooking.selesai:
        return AppColors.primary;
      case StatusBooking.dibatalkan:
        return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    booking.namaKos,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _warnaStatus.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    booking.status.label,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: _warnaStatus,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _baris(Icons.meeting_room_outlined, 'Kamar ${booking.kamar}'),
            _baris(
              Icons.calendar_month_outlined,
              'Masuk ${Formatters.tanggal(booking.tanggalMasuk)} • '
              '${booking.durasiBulan} bulan',
            ),
            _baris(
              Icons.payments_outlined,
              '${Formatters.rupiah(booking.hargaPerBulan)}/bln • '
              'Total ${Formatters.rupiah(booking.total)}',
            ),
            if (booking.catatan.isNotEmpty)
              _baris(Icons.sticky_note_2_outlined, booking.catatan),
            const SizedBox(height: 6),
            // Wrap (bukan Row) agar tombol aksi turun baris di layar sempit
            // dan tidak memicu overflow.
            Wrap(
              spacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: aktif ? onUbah : null,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Ubah'),
                ),
                if (booking.status == StatusBooking.aktif)
                  TextButton.icon(
                    onPressed: aktif ? onSelesai : null,
                    icon: const Icon(Icons.task_alt_rounded, size: 18),
                    label: const Text('Selesai'),
                  ),
                if (booking.status == StatusBooking.aktif)
                  TextButton.icon(
                    onPressed: aktif ? onBatalkan : null,
                    icon: const Icon(Icons.cancel_outlined, size: 18),
                    label: const Text('Batalkan'),
                  ),
                IconButton(
                  tooltip: 'Hapus booking',
                  onPressed: aktif ? onHapus : null,
                  icon: const Icon(
                    Icons.delete_rounded,
                    color: AppColors.error,
                    size: 20,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _baris(IconData icon, String teks) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(child: Text(teks, style: const TextStyle(fontSize: 13))),
        ],
      ),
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
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              teks,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}
