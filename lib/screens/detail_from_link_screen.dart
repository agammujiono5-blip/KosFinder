import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/kos.dart';
import '../providers/kos_provider.dart';
import '../utils/error_messages.dart';
import '../widgets/state_views.dart';
import 'detail_screen.dart';

/// Layar pembuka deep link `/kos/<id>` (Job 7e).
///
/// Mencari kos berdasarkan ID di [KosProvider], lalu:
/// - ditemukan        -> tampilkan [DetailScreen] langsung,
/// - tidak ditemukan  -> tawarkan "Muat ulang" / "Kembali ke Beranda".
class DetailFromLinkScreen extends StatefulWidget {
  const DetailFromLinkScreen({super.key, required this.kosId});

  final String kosId;

  @override
  State<DetailFromLinkScreen> createState() => _DetailFromLinkScreenState();
}

class _DetailFromLinkScreenState extends State<DetailFromLinkScreen> {
  bool _memuat = true;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _memuat = true;
      _pesanError = null;
    });

    final KosProvider kos = context.read<KosProvider>();
    try {
      // Cari di cache dulu, lalu sinkronkan dari Firestore bila belum ada.
      if (kos.cariBerdasarkanId(widget.kosId) == null) {
        await kos.muat();
      }
      if (!mounted) return;
      setState(() => _memuat = false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _memuat = false;
        _pesanError = ErrorMessages.from(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final Kos? kos = context.watch<KosProvider>().cariBerdasarkanId(
      widget.kosId,
    );

    if (kos != null) {
      // Tampilkan detail tanpa menumpuk AppBar.
      return DetailScreen(kos: kos, dariLink: true);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Detail dari Link')),
      body: SafeArea(
        child: _memuat
            ? const LoadingView(message: 'Mencari kos dari link...')
            : EmptyView(
                title: 'Kos tidak ditemukan',
                message:
                    _pesanError ??
                    'ID "${widget.kosId}" tidak ada di database atau cache. '
                        'Pastikan ID benar, misalnya seed-01, lalu muat ulang.',
                icon: Icons.link_off_rounded,
                actionLabel: 'Muat Ulang',
                onAction: _muat,
              ),
      ),
      bottomNavigationBar: _memuat
          ? null
          : Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context)
                          .popUntil((Route<dynamic> route) => route.isFirst),
                      child: const Text('Kembali'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _muat,
                      child: const Text('Muat Ulang'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
