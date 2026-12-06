import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_theme.dart';
import '../models/lokasi_kampus.dart';
import '../providers/settings_provider.dart';
import '../services/prefs_service.dart';
import '../utils/lokasi_maps.dart';
import '../widgets/primary_button.dart';

/// Ganti Lokasi (/ganti-lokasi) - "Lokasi kamu" di Beranda.
///
/// Tiga cara memilih patokan lokasi:
/// 1. Pilihan cepat kampus (UNY, UGM, UII, UAD, USD).
/// 2. "Pilih di Maps": buka Google Maps, geser pin, lalu tempel tautan
///    "Bagikan" (atau tulis `lat,lng`) ke kolom di bawah.
/// 3. Tulisan koordinat manual.
///
/// Hasil disimpan di [SettingsProvider] (SharedPreferences) sehingga tetap
/// ada setelah aplikasi ditutup. Mengembalikan `true` lewat `Navigator.pop`
/// bila lokasi berubah.
class GantiLokasiScreen extends StatefulWidget {
  const GantiLokasiScreen({super.key});

  @override
  State<GantiLokasiScreen> createState() => _GantiLokasiScreenState();
}

class _GantiLokasiScreenState extends State<GantiLokasiScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late TextEditingController _nama;
  late final TextEditingController _pin;

  /// Titik yang sedang dipilih (null = ikut lokasi tersimpan).
  TitikLokasi? _titik;

  @override
  void initState() {
    super.initState();
    // Dibaca dari SharedPreferences (bukan context) agar initState tetap
    // aman, termasuk saat dibuka lewat deep link.
    final LokasiKampus kini = PrefsService.instance.lokasiKampus;
    _nama = TextEditingController(text: kini.nama);
    _pin = TextEditingController();
    _titik = TitikLokasi(lat: kini.lat, lng: kini.lng);
  }

  @override
  void dispose() {
    _nama.dispose();
    _pin.dispose();
    super.dispose();
  }

  /// Membuka Google Maps di sekitar titik pilihan agar pengguna memilih
  /// titik baru dengan mudah.
  Future<void> _bukaMaps() async {
    final TitikLokasi? titik = _titik;
    final Uri uri = Uri.parse(
      LokasiMaps.tautanPin(
        titik?.lat ?? LokasiKampus.uny.lat,
        titik?.lng ?? LokasiKampus.uny.lng,
      ),
    );

    if (!await canLaunchUrl(uri)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Google Maps atau browser tidak bisa dibuka.'),
        ),
      );
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _pilihCepat(LokasiKampus lokasi) {
    setState(() {
      _nama.text = lokasi.nama;
      _titik = TitikLokasi(lat: lokasi.lat, lng: lokasi.lng);
      _pin.clear();
    });
  }

  void _terapkanTeks() {
    final TitikLokasi? titik = LokasiMaps.dariTeks(_pin.text);
    if (titik == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Koordinat tidak ditemukan. Tempel tautan Google Maps atau '
            'tulis lat,lng, misalnya -7.7712,110.3893.',
          ),
        ),
      );
      return;
    }
    setState(() => _titik = titik);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Titik dipilih: ${titik.koordinat}')),
    );
  }

  Future<void> _simpan() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final TitikLokasi? titik = _titik;
    if (titik == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Pilih titik lokasi dulu.')));
      return;
    }

    final SettingsProvider settings = context.read<SettingsProvider>();
    await settings.ubahLokasi(
      LokasiKampus(nama: _nama.text.trim(), lat: titik.lat, lng: titik.lng),
    );

    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  Future<void> _reset() async {
    await context.read<SettingsProvider>().resetLokasi();
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final SettingsProvider settings = context.watch<SettingsProvider>();
    final TitikLokasi? titik = _titik;

    return Scaffold(
      appBar: AppBar(title: const Text('Ganti Lokasi')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Text(
                'Lokasi ini dipakai sebagai patokan "Kos Terdekat dari '
                'Kampus" dan pencarian di Beranda.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nama,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Nama lokasi',
                  hintText: 'Contoh: Universitas Gadjah Mada',
                  prefixIcon: Icon(Icons.school_outlined),
                ),
                validator: (String? nilai) {
                  final String teks = (nilai ?? '').trim();
                  if (teks.isEmpty) return 'Nama lokasi wajib diisi';
                  if (teks.length < 3) return 'Nama lokasi terlalu pendek';
                  return null;
                },
              ),
              const SizedBox(height: 20),

              Text(
                'Pilihan kampus',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: LokasiKampus.pilihanCepat.map((LokasiKampus l) {
                  final bool aktif =
                      titik != null &&
                      (titik.lat - l.lat).abs() < 0.0001 &&
                      (titik.lng - l.lng).abs() < 0.0001;
                  return ChoiceChip(
                    label: Text(
                      l.nama.replaceFirst('Universitas ', ''),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    selected: aktif,
                    showCheckmark: false,
                    onSelected: (_) => _pilihCepat(l),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              Text(
                'Pilih titik di Google Maps',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _bukaMaps,
                icon: const Icon(Icons.map_outlined),
                label: const Text('Buka Google Maps'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _pin,
                minLines: 1,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Tempel tautan atau koordinat',
                  hintText: '-7.7711,110.3778 atau https://maps.app.goo.gl/...',
                  prefixIcon: const Icon(Icons.pin_drop_outlined),
                  suffixIcon: IconButton(
                    tooltip: 'Terapkan',
                    onPressed: _terapkanTeks,
                    icon: const Icon(Icons.check_rounded),
                  ),
                ),
                onSubmitted: (_) => _terapkanTeks(),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: titik == null
                      ? AppColors.accentSoft
                      : AppColors.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                ),
                child: Row(
                  children: [
                    Icon(
                      titik == null
                          ? Icons.location_off_outlined
                          : Icons.my_location_rounded,
                      size: 18,
                      color: titik == null
                          ? AppColors.primary
                          : AppColors.success,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        titik == null
                            ? 'Titik belum dipilih.'
                            : 'Titik: ${titik.koordinat}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Simpan Lokasi',
                icon: Icons.save_rounded,
                onPressed: _simpan,
              ),
              if (settings.lokasiDiganti) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _reset,
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: const Text('Kembalikan ke lokasi bawaan (UNY)'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
