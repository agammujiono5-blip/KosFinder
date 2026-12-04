import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../providers/auth_provider.dart';
import '../routes.dart';
import '../services/prefs_service.dart';
import '../utils/error_messages.dart';
import '../utils/validators.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/brand_logo.dart';
import '../widgets/form_message.dart';

/// Halaman login (/login) - tampilan minimalis.
///
/// Alur: validasi form -> AuthProvider.login() -> Firebase Auth ->
/// profil dibaca dari Firestore oleh provider -> masuk ke Beranda.
///
/// Desain: latar putih bersih, logo kecil di atas, judul besar, kolom isian
/// bergaris halus tanpa ikon ramai, tombol coral penuh, dan tautan "Lupa kata
/// sandi?" / "Daftar" berupa teks biasa. Tidak ada kartu, gradasi, maupun
/// teks "kampus acuan" agar fokus ke satu tujuan: masuk.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final FocusNode _sandiFocus = FocusNode();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _ingatSaya = true;
  bool _sandiTersembunyi = true;
  bool _sedangMasuk = false;
  String? _pesanError;

  /// Mode tema terakhir, untuk memilih warna latar/teks minimalis.
  bool _gelap = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Tema tersedia pertama kali di sini (bukan di initState).
    _gelap = Theme.of(context).brightness == Brightness.dark;
  }

  @override
  void initState() {
    super.initState();
    // Email tersimpan dari fitur "Ingat saya" (SharedPreferences).
    final String? emailTersimpan = PrefsService.instance.emailDiingat;
    if (emailTersimpan != null) {
      _emailController.text = emailTersimpan;
    } else {
      _ingatSaya = false;
    }
  }

  @override
  void dispose() {
    _sandiFocus.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    if (_sedangMasuk) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _sedangMasuk = true;
      _pesanError = null;
    });

    try {
      final bool berhasil = await context.read<AuthProvider>().login(
        email: _emailController.text,
        password: _passwordController.text,
        ingatSaya: _ingatSaya,
      );

      if (!mounted) return;

      if (berhasil) {
        // Ganti seluruh riwayat halaman dengan Beranda.
        Navigator.of(context).pushNamedAndRemoveUntil(
          AppRoutes.home,
          (Route<dynamic> route) => false,
        );
      } else {
        setState(() => _pesanError = context.read<AuthProvider>().pesanError);
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _pesanError = ErrorMessages.from(error));
    } finally {
      if (mounted) setState(() => _sedangMasuk = false);
    }
  }

  Future<void> _lupaPassword() async {
    final String? kesalahan = Validators.email(_emailController.text);
    if (kesalahan != null) {
      setState(
        () => _pesanError = 'Isi email valid dulu untuk reset kata sandi.',
      );
      return;
    }

    final bool berhasil = await context.read<AuthProvider>().kirimResetPassword(
      _emailController.text,
    );
    if (!mounted) return;

    setState(() {
      _pesanError = berhasil ? null : context.read<AuthProvider>().pesanError;
    });

    if (berhasil) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Tautan reset kata sandi dikirim ke ${_emailController.text.trim()}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool gelap = _gelap;
    final Color warnaTeks = gelap ? AppColors.darkText : AppColors.textDark;
    final Color warnaLatar = gelap ? AppColors.darkBackground : AppColors.white;

    return AuthScaffold(
      // Tanpa panah kembali: login adalah titik awal; keluar lewat tombol
      // back sistem, daftar lewat tombol "Belum punya akun? Daftar".
      showBackButton: false,
      // Judul juga dipakai sebagai label aksesibilitas halaman.
      title: 'Selamat Datang Kembali',
      subtitle: 'Masuk untuk melihat kos di sekitar kampusmu.',
      style: AuthScaffoldStyle.minimalis,
      backgroundColor: warnaLatar,
      backgroundColorTop: AppColors.white,
      backgroundColorBottom: const Color(0xFFFFF7F7),
      foregroundColor: warnaTeks,
      // Form wajib membungkus kedua kolom isian agar tombol Masuk
      // memvalidasi email & kata sandi sekaligus.
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Identitas singkat di atas judul.
            Row(
              children: [
                const BrandLogo(size: 40, shadow: false),
                const SizedBox(width: 10),
                // Expanded + ellipsis: aman saat teks sistem diperbesar 1.5x.
                Expanded(
                  child: Text(
                    AppConfig.appName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: warnaTeks,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            Text(
              'Selamat datang kembali',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: warnaTeks,
                fontWeight: FontWeight.w700,
                height: 1.18,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Masuk untuk melihat kos di sekitar kampusmu.',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 28),

            FormMessage(message: _pesanError),
            _BidangLogin(
              field: TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.email],
                onFieldSubmitted: (_) => _sandiFocus.requestFocus(),
                decoration: const InputDecoration(
                  hintText: 'Email',
                  prefixIcon: Icon(Icons.alternate_email_rounded, size: 20),
                ),
                validator: Validators.email,
              ),
            ),
            const SizedBox(height: 12),
            _BidangLogin(
              field: TextFormField(
                controller: _passwordController,
                focusNode: _sandiFocus,
                obscureText: _sandiTersembunyi,
                textInputAction: TextInputAction.done,
                autofillHints: const <String>[AutofillHints.password],
                onFieldSubmitted: (_) => _masuk(),
                decoration: InputDecoration(
                  hintText: 'Kata sandi',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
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
                      size: 20,
                    ),
                  ),
                ),
                validator: (String? nilai) =>
                    (nilai ?? '').isEmpty ? 'Kata sandi wajib diisi' : null,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                // "Ingat saya": simpan/hapus email di SharedPreferences.
                SizedBox(
                  width: 22,
                  height: 22,
                  child: Transform.scale(
                    // Checkbox bawaan 48x48; dikecilkan agar tetap rapi.
                    scale: 0.8,
                    child: Checkbox(
                      value: _ingatSaya,
                      activeColor: AppColors.coral,
                      side: BorderSide(
                        color: warnaTeks.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                      onChanged: (bool? nilai) =>
                          setState(() => _ingatSaya = nilai ?? false),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Flexible agar teks panjang menyusut (bukan overflow) di
                // layar sempit 320 px.
                Flexible(
                  child: GestureDetector(
                    onTap: () => setState(() => _ingatSaya = !_ingatSaya),
                    child: Text(
                      'Ingat saya',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: warnaTeks),
                    ),
                  ),
                ),
                // Expanded: tombol mengambil sisa lebar sehingga tidak
                // mendorong deretan melampaui layar saat teks diperbesar.
                Expanded(
                  child: TextButton(
                    onPressed: _sedangMasuk ? null : _lupaPassword,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text(
                      'Lupa kata sandi?',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.coralDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Tombol utama bentuk pill, tinggi nyaman untuk jempol.
            SizedBox(
              height: 54,
              child: FilledButton(
                onPressed: _sedangMasuk ? null : _masuk,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.coral,
                  foregroundColor: AppColors.white,
                  disabledBackgroundColor: AppColors.coral.withValues(
                    alpha: 0.6,
                  ),
                  disabledForegroundColor: AppColors.white,
                  elevation: 0,
                  shape: const StadiumBorder(),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: _sedangMasuk
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: AppColors.white,
                        ),
                      )
                    : const Text('Masuk'),
              ),
            ),
            const SizedBox(height: 28),

            // Pemisah tipis dengan label "atau".
            Row(
              children: [
                Expanded(
                  child: Divider(color: warnaTeks.withValues(alpha: 0.1)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'atau',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ),
                Expanded(
                  child: Divider(color: warnaTeks.withValues(alpha: 0.1)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: _sedangMasuk
                  ? null
                  : () =>
                        Navigator.of(context)
                            .pushReplacementNamed(AppRoutes.register),
              style: OutlinedButton.styleFrom(
                foregroundColor: warnaTeks,
                minimumSize: const Size.fromHeight(52),
                side: BorderSide(color: warnaTeks.withValues(alpha: 0.16)),
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              child: const Text('Belum punya akun? Daftar'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kolom isian login dengan gaya tenang: latar abu sangat muda, garis halus,
/// dan sudut membulat. Dibungkus agar warna tetap sama di tema terang/gelap.
class _BidangLogin extends StatelessWidget {
  const _BidangLogin({required this.field});

  final Widget field;

  @override
  Widget build(BuildContext context) {
    final bool gelap = Theme.of(context).brightness == Brightness.dark;
    const BorderRadius radius = BorderRadius.all(
      Radius.circular(AppTheme.radiusMedium),
    );

    return Theme(
      data: Theme.of(context).copyWith(
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: gelap ? AppColors.darkSurface : const Color(0xFFF8F5F5),
          hintStyle: const TextStyle(color: AppColors.textMuted),
          prefixIconColor: AppColors.textMuted,
          suffixIconColor: AppColors.textMuted,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 18,
          ),
          border: _garis(Colors.transparent, radius),
          enabledBorder: _garis(
            (gelap ? Colors.white : AppColors.textDark).withValues(alpha: 0.08),
            radius,
          ),
          focusedBorder: _garis(AppColors.coral, radius),
          errorBorder: _garis(AppColors.danger, radius),
          focusedErrorBorder: _garis(AppColors.danger, radius),
        ),
      ),
      child: field,
    );
  }

  static OutlineInputBorder _garis(Color warna, BorderRadius radius) {
    return OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: warna, width: 1.2),
    );
  }
}
