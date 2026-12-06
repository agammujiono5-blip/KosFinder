import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../models/user_profile.dart';
import '../providers/auth_provider.dart';
import '../utils/validators.dart';
import '../widgets/form_message.dart';
import '../widgets/primary_button.dart';

/// Profil / Kelola Akun (/profile/edit).
///
/// Menerima [UserProfile] lewat arguments dan mengembalikan `true` lewat
/// `Navigator.pop` setelah berhasil disimpan ke Firestore.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key, this.profil});

  final UserProfile? profil;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaController;
  late final TextEditingController _kampusController;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _namaController = TextEditingController(text: widget.profil?.nama ?? '');
    _kampusController = TextEditingController(
      text: widget.profil?.kampus.isNotEmpty == true
          ? widget.profil!.kampus
          : AppConfig.kampus,
    );
  }

  @override
  void dispose() {
    _namaController.dispose();
    _kampusController.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final AuthProvider auth = context.read<AuthProvider>();
    final bool berhasil = await auth.updateProfil(
      nama: _namaController.text,
      kampus: _kampusController.text,
    );

    if (!mounted) return;
    if (berhasil) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _pesanError = auth.pesanError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AuthProvider auth = context.watch<AuthProvider>();
    final String email = auth.profil?.email ?? widget.profil?.email ?? '-';

    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Akun')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 84,
                          height: 84,
                          decoration: const BoxDecoration(
                            color: AppColors.secondary,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            (widget.profil?.inisial ?? '?'),
                            style: const TextStyle(
                              color: AppColors.onPrimary,
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      FormMessage(message: _pesanError),
                      TextFormField(
                        controller: _namaController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Nama lengkap',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                        validator: Validators.nama,
                      ),
                      const SizedBox(height: 14),
                      // Email hanya-baca: penggantian email butuh verifikasi
                      // Firebase, sehingga tidak ditawarkan di sini.
                      TextFormField(
                        initialValue: email,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.mail_outline_rounded),
                          helperText: 'Email login tidak dapat diubah di sini',
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _kampusController,
                        decoration: const InputDecoration(
                          labelText: 'Kampus / kota',
                          prefixIcon: Icon(Icons.school_outlined),
                        ),
                        validator: (String? nilai) =>
                            Validators.required(nilai, label: 'Kampus'),
                      ),
                      const SizedBox(height: 22),
                      PrimaryButton(
                        label: 'Simpan Perubahan',
                        icon: Icons.save_rounded,
                        isLoading: auth.sedangProses,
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
}
