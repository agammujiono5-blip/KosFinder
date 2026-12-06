import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../models/booking.dart';
import '../models/kos.dart';
import '../providers/auth_provider.dart';
import '../providers/booking_provider.dart';
import '../providers/kos_provider.dart';
import '../utils/error_messages.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';
import '../widgets/form_message.dart';
import '../widgets/primary_button.dart';

/// Form tambah/ubah booking kos (/booking/form).
///
/// - Tanpa argumen booking -> mode tambah.
/// - Argumen [Booking]      -> mode ubah (kos tidak bisa diganti).
///
/// Mengembalikan `true` lewat `Navigator.pop` setelah berhasil disimpan.
class BookingFormScreen extends StatefulWidget {
  const BookingFormScreen({super.key, this.booking, this.kosAwal});

  final Booking? booking;

  /// Kos yang sudah dipilih (mis. saat booking langsung dari Detail).
  final Kos? kosAwal;

  @override
  State<BookingFormScreen> createState() => _BookingFormScreenState();
}

class _BookingFormScreenState extends State<BookingFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _kamarController = TextEditingController();
  final TextEditingController _catatanController = TextEditingController();

  Kos? _kos;
  late DateTime _tanggalMasuk;
  late int _durasiBulan;
  bool _sedangSimpan = false;
  String? _pesanError;

  bool get _modeUbah => widget.booking != null;

  @override
  void initState() {
    super.initState();
    final Booking? b = widget.booking;
    _kamarController.text = b?.kamar ?? '';
    _catatanController.text = b?.catatan ?? '';
    _tanggalMasuk = b?.tanggalMasuk ?? DateTime.now();
    _durasiBulan = b?.durasiBulan ?? 1;

    // Saat mengubah, kos tetap memakai booking lama. Saat menambah, pakai
    // kos yang dikirim atau biarkan pengguna memilih.
    _kos = widget.kosAwal;
    if (b != null) {
      _kos ??= _cariKosBerdasarkanId(b.kosId);
    }
  }

  Kos? _cariKosBerdasarkanId(String id) {
    for (final Kos kos in context.read<KosProvider>().semua) {
      if (kos.id == id) return kos;
    }
    return null;
  }

  /// Muat ulang daftar kos dari tombol "Coba Lagi" saat dropdown kosong.
  Future<void> _muatUlangKos() async {
    await context.read<KosProvider>().muatUlang();
    if (!mounted) return;
    // Setelah daftar terisi, mode ubah bisa mengisi kos-based id lagi.
    final Booking? b = widget.booking;
    if (b != null && _kos == null) {
      setState(() => _kos = _cariKosBerdasarkanId(b.kosId));
    }
  }

  @override
  void dispose() {
    _kamarController.dispose();
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final DateTime? hasil = await showDatePicker(
      context: context,
      initialDate: _tanggalMasuk,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'Pilih tanggal masuk',
    );
    if (hasil != null && mounted) {
      setState(() => _tanggalMasuk = hasil);
    }
  }

  Future<void> _simpan() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    // Saat mengubah, kos mengikuti booking lama sehingga tidak wajib
    // ditemukan di daftar kos (mis. saat offline). Saat menambah, kos
    // wajib dipilih.
    final Kos? kos = _kos;
    if (!_modeUbah && kos == null) {
      setState(() => _pesanError = 'Pilih kos yang ingin dipesan.');
      return;
    }

    setState(() {
      _sedangSimpan = true;
      _pesanError = null;
    });

    final BookingProvider booking = context.read<BookingProvider>();
    // Mode tambah dijamin `kos != null` oleh pengecekan di atas.
    final Booking lama =
        widget.booking ??
        Booking(
          id: '',
          // uid juga dipaksakan di BookingService; diisi di sini agar objek
          // yang beredar di memori sudah konsisten.
          uid: context.read<AuthProvider>().uid ?? '',
          kosId: kos?.id ?? '',
          namaKos: kos?.nama ?? '',
          kamar: '',
          tanggalMasuk: _tanggalMasuk,
          durasiBulan: _durasiBulan,
          hargaPerBulan: kos?.harga ?? 0,
          catatan: '',
          status: StatusBooking.aktif,
          createdAt: DateTime.now(),
        );

    final Booking data = lama.copyWith(
      kamar: _kamarController.text.trim(),
      tanggalMasuk: _tanggalMasuk,
      durasiBulan: _durasiBulan,
      catatan: _catatanController.text.trim(),
    );

    try {
      if (_modeUbah) {
        await booking.ubah(data);
      } else {
        await booking.tambah(data);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _pesanError = _pesanGagal(error);
        _sedangSimpan = false;
      });
    }
  }

  /// Pesan error + petunjuk apa yang bisa dilakukan pengguna.
  String _pesanGagal(Object error) {
    final String pesan = ErrorMessages.from(error);
    if (error is StateError) {
      // `BookingProvider` melempar ini bila belum login.
      return '$pesan Masuk kembali lalu coba lagi.';
    }
    return '$pesan Pastikan Anda sudah masuk dan tetap terhubung ke internet.';
  }

  @override
  Widget build(BuildContext context) {
    final KosProvider kosProvider = context.watch<KosProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(_modeUbah ? 'Ubah Booking' : 'Booking Kos')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              FormMessage(message: _pesanError),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _label('Kos yang dipesan'),
                      const SizedBox(height: 8),
                      if (_modeUbah)
                        _kosTetap(widget.booking?.namaKos ?? _kos?.nama ?? '-')
                      else if (kosProvider.semua.isEmpty)
                        _kosBelumSiap(kosProvider)
                      else
                        DropdownButtonFormField<String>(
                          // Key agar dropdown memuat ulang daftar ketika
                          // data kos baru selesai dimuat.
                          key: ValueKey<int>(kosProvider.semua.length),
                          initialValue: _kos?.id,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            prefixIcon: Icon(Icons.home_work_outlined),
                            hintText: 'Pilih kos',
                          ),
                          items: kosProvider.semua
                              .map(
                                (Kos kos) => DropdownMenuItem<String>(
                                  value: kos.id,
                                  child: Text(
                                    '${kos.nama} • ${Formatters.rupiah(kos.harga)}/bln',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(growable: false),
                          onChanged: (String? id) {
                            setState(() {
                              _kos = _cariKosBerdasarkanId(id ?? '');
                            });
                          },
                          validator: (String? nilai) =>
                              nilai == null ? 'Kos wajib dipilih' : null,
                        ),
                      const SizedBox(height: 16),
                      _label('Nomor kamar'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _kamarController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.meeting_room_outlined),
                          hintText: 'Contoh: A-03',
                        ),
                        validator: (String? nilai) =>
                            Validators.required(nilai, label: 'Nomor kamar'),
                      ),
                      const SizedBox(height: 16),
                      _label('Tanggal masuk'),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _pilihTanggal,
                        icon: const Icon(Icons.calendar_month_rounded),
                        label: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(Formatters.tanggal(_tanggalMasuk)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _label('Durasi sewa'),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<int>(
                        initialValue: _durasiBulan,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.timelapse_rounded),
                        ),
                        items: List<int>.generate(24, (int i) => i + 1)
                            .map(
                              (int bulan) => DropdownMenuItem<int>(
                                value: bulan,
                                child: Text('$bulan bulan'),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (int? nilai) {
                          if (nilai != null) {
                            setState(() => _durasiBulan = nilai);
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      _label('Catatan (opsional)'),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _catatanController,
                        maxLines: 3,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          hintText: 'Contoh: minta kamar dekat jendela',
                        ),
                      ),
                      const SizedBox(height: 18),
                      _ringkasanHarga(),
                      const SizedBox(height: 18),
                      PrimaryButton(
                        label: _modeUbah ? 'Simpan Perubahan' : 'Buat Booking',
                        icon: Icons.check_circle_outline_rounded,
                        isLoading: _sedangSimpan,
                        onPressed: _simpan,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String teks) {
    return Text(
      teks,
      style: Theme.of(context).textTheme.labelLarge
          ?.copyWith(color: AppColors.textSecondary),
    );
  }

  /// Pengganti dropdown saat daftar kos belum tersedia: loading atau
  /// pesan + tombol "Coba Lagi" (tanpa perlu kembali ke Beranda).
  Widget _kosBelumSiap(KosProvider kosProvider) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (kosProvider.memuat)
            const Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 10),
                Expanded(child: Text('Memuat daftar kos...')),
              ],
            )
          else
            Text(
              'Daftar kos belum termuat. Periksa koneksi internet lalu coba lagi.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.error),
            ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: kosProvider.memuat ? null : _muatUlangKos,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Coba Lagi'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kosTetap(String nama) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      ),
      child: Row(
        children: [
          const Icon(Icons.home_work_rounded, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              nama,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
        ],
      ),
    );
  }

  Widget _ringkasanHarga() {
    final int harga = _kos?.harga ?? widget.booking?.hargaPerBulan ?? 0;
    final int total = harga * _durasiBulan;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      ),
      child: Row(
        children: [
          const Icon(Icons.payments_outlined, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${Formatters.rupiah(harga)} /bulan × $_durasiBulan bulan',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  'Total ${Formatters.rupiah(total)}',
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
