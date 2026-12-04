import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../providers/auth_provider.dart';
import '../routes.dart';
import '../services/prefs_service.dart';
import '../services/social_auth_service.dart';
import '../utils/error_messages.dart';
import '../utils/validators.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/brand_logo.dart';
import '../widgets/form_message.dart';
import '../widgets/social_brand_logos.dart';
import '../widgets/social_login_buttons.dart';

/// Halaman login (/login) - tampilan elegan dengan header brand dan kartu form.
///
/// Alur: validasi form -> AuthProvider.login() -> Firebase Auth ->
/// profil dibaca dari Firestore oleh provider -> masuk ke Beranda.
///
/// Desain: header coral lembut dengan logo dan aksen dekoratif, lalu kartu
/// form putih yang ringan agar fokus utama tetap pada proses masuk.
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

  /// Login lewat Google / Facebook / X / Apple, lalu masuk ke Beranda.
  Future<void> _loginSosial(ProviderSosial provider) async {
    if (_sedangMasuk) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _sedangMasuk = true;
      _pesanError = null;
    });

    try {
      final bool berhasil = await context.read<AuthProvider>().loginSosial(
        provider,
      );
      if (!mounted) return;

      if (berhasil) {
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
    final Color warnaLatar = gelap
        ? AppColors.darkBackground
        : const Color(0xFFFFF8F8);
    final Color warnaKartu = gelap ? AppColors.darkSurface : AppColors.white;

    return AuthScaffold(
      // Tanpa panah kembali: login adalah titik awal; keluar lewat tombol
      // back sistem, daftar lewat tombol "Belum punya akun? Daftar".
      showBackButton: false,
      // Judul juga dipakai sebagai label aksesibilitas halaman.
      title: 'Selamat Datang Kembali',
      subtitle: 'Masuk untuk melihat kos di sekitar kampusmu.',
      style: AuthScaffoldStyle.minimalis,
      backgroundColor: warnaLatar,
      backgroundColorTop: gelap
          ? AppColors.darkBackground
          : const Color(0xFFFFE8E8),
      backgroundColorBottom: warnaLatar,
      foregroundColor: warnaTeks,
      // Form wajib membungkus kedua kolom isian agar tombol Masuk
      // memvalidasi email & kata sandi sekaligus.
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _HeaderLogin(gelap: gelap),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
              decoration: BoxDecoration(
                color: warnaKartu,
                borderRadius: BorderRadius.circular(28),
                boxShadow: gelap
                    ? const <BoxShadow>[]
                    : const <BoxShadow>[
                        BoxShadow(
                          color: Color(0x18000000),
                          blurRadius: 28,
                          offset: Offset(0, 12),
                        ),
                      ],
                border: gelap
                    ? Border.all(color: Colors.white.withValues(alpha: 0.06))
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FormMessage(message: _pesanError),
                  _LabelInput(
                    label: 'Email',
                    child: _BidangLogin(
                      field: TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const <String>[AutofillHints.email],
                        onFieldSubmitted: (_) => _sandiFocus.requestFocus(),
                        decoration: const InputDecoration(
                          hintText: 'nama@email.com',
                          prefixIcon: Icon(
                            Icons.alternate_email_rounded,
                            size: 20,
                          ),
                        ),
                        validator: Validators.email,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _LabelInput(
                    label: 'Kata sandi',
                    // "Lupa kata sandi?" menempel di pojok kanan.
                    action: TextButton(
                      onPressed: _sedangMasuk ? null : _lupaPassword,
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 28),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                      child: const Text(
                        'Lupa kata sandi?',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.coralDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    child: _BidangLogin(
                      field: TextFormField(
                        controller: _passwordController,
                        focusNode: _sandiFocus,
                        obscureText: _sandiTersembunyi,
                        textInputAction: TextInputAction.done,
                        autofillHints: const <String>[AutofillHints.password],
                        onFieldSubmitted: (_) => _masuk(),
                        decoration: InputDecoration(
                          hintText: 'Masukkan kata sandi',
                          prefixIcon: const Icon(
                            Icons.lock_outline_rounded,
                            size: 20,
                          ),
                          suffixIcon: IconButton(
                            tooltip: _sandiTersembunyi
                                ? 'Tampilkan kata sandi'
                                : 'Sembunyikan kata sandi',
                            onPressed: () => setState(
                              () => _sandiTersembunyi = !_sandiTersembunyi,
                            ),
                            icon: Icon(
                              _sandiTersembunyi
                                  ? Icons.visibility_off_rounded
                                  : Icons.visibility_rounded,
                              size: 20,
                            ),
                          ),
                        ),
                        validator: (String? nilai) => (nilai ?? '').isEmpty
                            ? 'Kata sandi wajib diisi'
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => setState(() => _ingatSaya = !_ingatSaya),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 22,
                              height: 22,
                              child: Transform.scale(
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
                                  onChanged: (bool? nilai) => setState(
                                    () => _ingatSaya = nilai ?? false,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Ingat saya',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: warnaTeks,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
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
                        elevation: 4,
                        shadowColor: AppColors.coral.withValues(alpha: 0.35),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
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
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Divider(color: warnaTeks.withValues(alpha: 0.1)),
                      ),
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            'atau masuk dengan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: gelap
                                  ? AppColors.darkTextMuted
                                  : AppColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Divider(color: warnaTeks.withValues(alpha: 0.1)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Login sosial (Job 9): hanya logo, tanpa teks.
                  // Lingkaran 35 px dengan kotak logo 18 px yang sama
                  // (optical sizing per merek) agar bobot visual konsisten.
                  // Jarak 10 px dipilih karena tiap tombol punya area sentuh
                  // 44 px, sehingga celah antar-lingkaran tetap ~19 px.
                  // Wajib satu baris: Row (bukan Wrap) agar tidak pernah
                  // turun ke baris kedua.
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      TombolSosialIkon(
                        tooltip: 'Masuk dengan Google',
                        onPressed: _sedangMasuk
                            ? null
                            : () => _loginSosial(ProviderSosial.google),
                        child: const SocialLogoBox(
                          brand: SocialBrand.google,
                          size: 18,
                        ),
                      ),
                      TombolSosialIkon(
                        tooltip: 'Masuk dengan Facebook',
                        onPressed: _sedangMasuk
                            ? null
                            : () => _loginSosial(ProviderSosial.facebook),
                        background: AppColors.facebook,
                        border: Colors.transparent,
                        child: const SocialLogoBox(
                          brand: SocialBrand.facebook,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                      TombolSosialIkon(
                        tooltip: 'Masuk dengan X',
                        onPressed: _sedangMasuk
                            ? null
                            : () => _loginSosial(ProviderSosial.x),
                        background: AppColors.xBlack,
                        border: Colors.transparent,
                        child: const SocialLogoBox(
                          brand: SocialBrand.x,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                      if (Theme.of(context).platform == TargetPlatform.iOS)
                        TombolSosialIkon(
                          tooltip: 'Masuk dengan Apple',
                          onPressed: _sedangMasuk
                              ? null
                              : () => _loginSosial(ProviderSosial.apple),
                          background: AppColors.xBlack,
                          border: Colors.transparent,
                          child: const SocialLogoBox(
                            brand: SocialBrand.apple,
                            size: 18,
                            color: Colors.white,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  OutlinedButton.icon(
                    onPressed: _sedangMasuk
                        ? null
                        : () =>
                              Navigator.of(context)
                                  .pushReplacementNamed(AppRoutes.register),
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                    label: const Text('Buat akun baru'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: warnaTeks,
                      minimumSize: const Size.fromHeight(50),
                      side: BorderSide(
                        color: AppColors.coral.withValues(alpha: 0.35),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'KosFinder • Temukan kos yang pas untukmu',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: gelap ? AppColors.darkTextMuted : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderLogin extends StatelessWidget {
  const _HeaderLogin({required this.gelap});

  final bool gelap;

  @override
  Widget build(BuildContext context) {
    final Color teks = gelap ? AppColors.darkText : AppColors.textDark;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          right: -18,
          top: -28,
          child: Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              color: AppColors.coral.withValues(alpha: gelap ? 0.16 : 0.12),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Positioned(
          right: 18,
          bottom: 20,
          child: Icon(
            Icons.location_on_rounded,
            size: 42,
            color: AppColors.maroon.withValues(alpha: gelap ? 0.45 : 0.18),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const BrandLogo(size: 52),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    AppConfig.appName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: teks,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Selamat datang kembali',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: teks,
                fontWeight: FontWeight.w700,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Masuk dan lanjutkan pencarian kosmu.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: gelap ? AppColors.darkTextMuted : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LabelInput extends StatelessWidget {
  const _LabelInput({required this.label, required this.child, this.action});

  final String label;
  final Widget child;

  /// Aksi opsional yang menempel di pojok kanan baris label.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final bool gelap = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 7, right: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: gelap
                        ? AppColors.darkTextMuted
                        : AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (action != null) Flexible(child: action!),
            ],
          ),
        ),
        child,
      ],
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
