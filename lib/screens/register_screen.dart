import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../providers/auth_provider.dart';
import '../routes.dart';
import '../utils/validators.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/form_message.dart';
import '../widgets/primary_button.dart';

/// Halaman registrasi (/register), Job 12 bagian pendaftaran.
///
/// Membuat akun Firebase Auth lalu menyimpan profil ke `users/{uid}`.
/// Setelah berhasil, pengguna diarahkan ke layar sukses lalu Beranda.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _namaController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _kampusController = TextEditingController(
    text: AppConfig.kampus,
  );
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _konfirmasiController = TextEditingController();

  bool _sandiTersembunyi = true;
  bool _sedangDaftar = false;
  String? _pesanError;

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _kampusController.dispose();
    _passwordController.dispose();
    _konfirmasiController.dispose();
    super.dispose();
  }

  Future<void> _daftar() async {
    if (_sedangDaftar) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _sedangDaftar = true;
      _pesanError = null;
    });

    final AuthProvider auth = context.read<AuthProvider>();
    final bool berhasil = await auth.register(
      email: _emailController.text,
      password: _passwordController.text,
      nama: _namaController.text,
      kampus: _kampusController.text,
    );

    if (!mounted) return;
    setState(() {
      _sedangDaftar = false;
      _pesanError = berhasil ? null : auth.pesanError;
    });

    if (!berhasil) return;

    // Halaman sukses; tombol "Lanjut ke Beranda" langsung menuju Beranda
    // (true = pengguna menekan "Lanjut ke Beranda").
    final bool? keBeranda = await Navigator.of(context).pushNamed<bool>(
      AppRoutes.success,
      arguments: <String, dynamic>{
        'tipe': 'registrasi',
        'nama': _namaController.text.trim(),
      },
    );

    if (keBeranda == true && mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        AppRoutes.home,
        (Route<dynamic> route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      showBackButton: true,
      title: 'Buat Akun Baru',
      subtitle:
          'Daftar sekali untuk menyimpan kos favorit dan mengelola kosmu.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FormMessage(message: _pesanError),
            TextFormField(
              controller: _namaController,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                hintText: 'Nama lengkap',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: Validators.nama,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Email',
                prefixIcon: Icon(Icons.mail_outline_rounded),
              ),
              validator: Validators.email,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _kampusController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'Kampus / kota',
                prefixIcon: Icon(Icons.school_outlined),
              ),
              validator: (String? nilai) =>
                  Validators.required(nilai, label: 'Kampus'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _passwordController,
              obscureText: _sandiTersembunyi,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                hintText: 'Kata sandi (min. 6 karakter)',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: _sandiTersembunyi
                      ? 'Tampilkan kata sandi'
                      : 'Sembunyikan kata sandi',
                  onPressed: () =>
                      setState(() => _sandiTersembunyi = !_sandiTersembunyi),
                  icon: Icon(
                    _sandiTersembunyi
                        ? Icons.visibility_off_rounded
                        : Icons.visibility_rounded,
                  ),
                ),
              ),
              validator: Validators.password,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _konfirmasiController,
              obscureText: _sandiTersembunyi,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _daftar(),
              decoration: const InputDecoration(
                hintText: 'Ulangi kata sandi',
                prefixIcon: Icon(Icons.lock_reset_rounded),
              ),
              validator: (String? nilai) => Validators.konfirmasiPassword(
                nilai,
                _passwordController.text,
              ),
            ),
            const SizedBox(height: 18),
            PrimaryButton(
              label: 'Daftar',
              icon: Icons.person_add_alt_1_rounded,
              isLoading: _sedangDaftar,
              onPressed: _daftar,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Sudah punya akun?',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                TextButton(
                  onPressed: _sedangDaftar
                      ? null
                      : () =>
                            Navigator.of(context)
                                .pushReplacementNamed(AppRoutes.login),
                  child: const Text('Masuk'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
