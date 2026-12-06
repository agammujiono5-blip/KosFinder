import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_theme.dart';
import '../providers/auth_provider.dart';
import '../routes.dart';
import '../services/prefs_service.dart';
import '../services/social_auth_service.dart';
import '../utils/error_messages.dart';
import '../utils/validators.dart';
import '../widgets/social_brand_logos.dart';

/// Halaman Masuk (/login) - Job 12.
///
/// Desain mengadaptasi pola "Clean Minimal Sign-In": satu kartu di tengah
/// layar berisi ikon, judul, dua kolom isian, tombol utama bergradasi,
/// divider putus-putus, dan tombol sosial seragam.
///
/// Logika tidak berubah: autentikasi tetap lewat [AuthProvider] dan
/// navigasi tetap `pushNamedAndRemoveUntil(AppRoutes.home)`.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final FocusNode _sandiFocus = FocusNode();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  /// Validasi tampilan: hanya dijalankan untuk field yang sudah disentuh.
  AutovalidateMode _autovalidate = AutovalidateMode.disabled;

  bool _ingatSaya = true;
  bool _sandiTersembunyi = true;
  bool _sedangMasuk = false;
  String? _pesanError;

  late final AnimationController _animasi;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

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

    // Animasi masuk halus: memudar sambil naik sedikit (±500 ms).
    _animasi = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fade = CurvedAnimation(parent: _animasi, curve: Curves.easeOutCubic);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.045),
      end: Offset.zero,
    ).animate(_fade);
    _animasi.forward();
  }

  @override
  void dispose() {
    _animasi.dispose();
    _sandiFocus.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Validasi tambahan di lapisan tampilan (bukan mengganti [Validators]).
  String? _validasiTampilan() {
    final String email = _emailController.text.trim();
    final String sandi = _passwordController.text;

    if (email.isEmpty && sandi.isEmpty) {
      return 'Masukkan email dan kata sandi.';
    }
    if (email.isEmpty) return 'Masukkan email dan kata sandi.';
    if (sandi.isEmpty) return 'Masukkan email dan kata sandi.';
    if (Validators.email(email) != null) {
      return 'Masukkan alamat email yang valid.';
    }
    return null;
  }

  Future<void> _masuk() async {
    if (_sedangMasuk) return;

    // Tampilkan pesan ringkas lebih dulu untuk kasus kosong/format salah.
    final String? pesanTampilan = _validasiTampilan();
    if (pesanTampilan != null) {
      setState(() {
        _pesanError = pesanTampilan;
        _autovalidate = AutovalidateMode.onUserInteraction;
      });
      _formKey.currentState?.validate();
      return;
    }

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
        () => _pesanError = 'Masukkan alamat email yang valid untuk reset.',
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

  void _keDaftar() {
    Navigator.of(context).pushReplacementNamed(AppRoutes.register);
  }

  @override
  Widget build(BuildContext context) {
    final bool gelap = Theme.of(context).brightness == Brightness.dark;
    final Color latar = gelap ? AppColors.darkBackground : AppColors.background;
    final Color teksUtama = gelap ? AppColors.darkText : AppColors.textPrimary;
    final Color teksRedup = gelap
        ? AppColors.darkTextSecondary
        : AppColors.textSecondary;

    return Scaffold(
      backgroundColor: latar,
      // Aman saat keyboard muncul & layar kecil: seluruh isi dapat digulir.
      body: SafeArea(
        child: Stack(
          children: [
            // Dekorasi blob gradient lavender–indigo di pojok atas.
            const Positioned.fill(child: _DekorasiLatar()),

            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final double paddingHorizontal = constraints.maxWidth < 360
                    ? 16
                    : 24;

                return SingleChildScrollView(
                  // Padding bawah besar agar kartu tidak tertutup keyboard.
                  padding: EdgeInsets.fromLTRB(
                    paddingHorizontal,
                    24,
                    paddingHorizontal,
                    32,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 56,
                    ),
                    child: Center(
                      child: FadeTransition(
                        opacity: _fade,
                        child: SlideTransition(
                          position: _slide,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 400),
                            child: _kartu(
                              gelap: gelap,
                              teksUtama: teksUtama,
                              teksRedup: teksRedup,
                              paddingHorizontal: constraints.maxWidth < 360
                                  ? 20
                                  : 28,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _kartu({
    required bool gelap,
    required Color teksUtama,
    required Color teksRedup,
    required double paddingHorizontal,
  }) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        paddingHorizontal,
        32,
        paddingHorizontal,
        28,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            gelap ? AppColors.darkSurface : AppColors.background,
            gelap ? AppColors.darkSurfaceAlt : AppColors.surface,
          ],
        ),
        border: Border.all(
          color: gelap ? AppColors.darkBorder : AppColors.border,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.secondary.withValues(alpha: 0.14),
            blurRadius: 32,
            spreadRadius: -4,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        autovalidateMode: _autovalidate,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Kotak ikon 56x56 bergradasi navy → indigo.
            Center(
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: AppTheme.primaryGradient,
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.22),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.login_rounded,
                  size: 28,
                  color: AppColors.onPrimary,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // 2-3. Judul & subjudul.
            Text(
              'Selamat datang kembali',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                height: 1.2,
                fontWeight: FontWeight.w600,
                color: teksUtama,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Masuk untuk melihat kos di sekitar kampusmu.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, height: 1.45, color: teksRedup),
            ),
            const SizedBox(height: 24),

            // 4. Email.
            _LabelInput(
              label: 'Email',
              warnaLabel: teksUtama,
              child: TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const <String>[AutofillHints.email],
                onFieldSubmitted: (_) => _sandiFocus.requestFocus(),
                style: TextStyle(color: teksUtama, fontSize: 15),
                decoration: const InputDecoration(
                  hintText: 'nama@email.com',
                  prefixIcon: Icon(Icons.mail_outline_rounded, size: 18),
                ),
                validator: Validators.email,
              ),
            ),
            const SizedBox(height: 16),

            // 5. Kata sandi + toggle tampil/sembunyi.
            _LabelInput(
              label: 'Kata sandi',
              warnaLabel: teksUtama,
              child: TextFormField(
                controller: _passwordController,
                focusNode: _sandiFocus,
                obscureText: _sandiTersembunyi,
                textInputAction: TextInputAction.done,
                autofillHints: const <String>[AutofillHints.password],
                onFieldSubmitted: (_) => _masuk(),
                style: TextStyle(color: teksUtama, fontSize: 15),
                decoration: InputDecoration(
                  hintText: 'Masukkan kata sandi',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 18),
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

            // 6. Baris bantuan: "Ingat saya" (kiri) + "Lupa kata sandi?".
            const SizedBox(height: 6),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints c) {
                final Widget ingat = _IngatSaya(
                  nilai: _ingatSaya,
                  warnaTeks: teksRedup,
                  onChanged: (bool nilai) => setState(() => _ingatSaya = nilai),
                );
                final Widget lupa = TextButton(
                  onPressed: _sedangMasuk ? null : _lupaPassword,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'Lupa kata sandi?',
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: gelap ? AppColors.accent : AppColors.secondary,
                    ),
                  ),
                );
                // Layar sangat sempit: tumpuk agar tidak meluber.
                if (c.maxWidth < 260) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      ingat,
                      Align(alignment: Alignment.centerRight, child: lupa),
                    ],
                  );
                }
                return Row(
                  children: <Widget>[
                    Flexible(child: ingat),
                    const SizedBox(width: 8),
                    lupa,
                  ],
                );
              },
            ),

            // 6b. Pesan error inline (merah) di kiri.
            if (_pesanError != null && _pesanError!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Padding(
                      padding: EdgeInsets.only(top: 1.5),
                      child: Icon(
                        Icons.error_outline_rounded,
                        size: 15,
                        color: AppColors.error,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _pesanError!,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 18),

            // 7. Tombol utama: gradasi navy → indigo, tinggi 52.
            SizedBox(
              height: 52,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: AppTheme.primaryGradient,
                  boxShadow: _sedangMasuk
                      ? const <BoxShadow>[]
                      : <BoxShadow>[
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.24),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                ),
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _sedangMasuk ? null : _masuk,
                    child: Center(
                      child: _sedangMasuk
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.onPrimary,
                                ),
                              ),
                            )
                          : const Text(
                              'Masuk',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onPrimary,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // 8. Divider putus-putus "atau masuk dengan".
            _DividerPutusPutus(
              label: 'atau masuk dengan',
              color: gelap ? AppColors.darkTextSecondary : teksRedup,
            ),

            const SizedBox(height: 16),

            // 9. Tombol sosial seragam: putih, border lavender, Expanded.
            Row(
              children: <Widget>[
                Expanded(
                  child: _TombolSosial(
                    tooltip: 'Masuk dengan Google',
                    onPressed: _sedangMasuk
                        ? null
                        : () => _loginSosial(ProviderSosial.google),
                    child: const SocialLogoBox(
                      brand: SocialBrand.google,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TombolSosial(
                    tooltip: 'Masuk dengan Facebook',
                    onPressed: _sedangMasuk
                        ? null
                        : () => _loginSosial(ProviderSosial.facebook),
                    child: const SocialLogoBox(
                      brand: SocialBrand.facebook,
                      size: 20,
                      color: AppColors.facebook,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TombolSosial(
                    tooltip: 'Masuk dengan X',
                    onPressed: _sedangMasuk
                        ? null
                        : () => _loginSosial(ProviderSosial.x),
                    child: const SocialLogoBox(
                      brand: SocialBrand.x,
                      size: 18,
                      color: AppColors.xBlack,
                    ),
                  ),
                ),
                if (Theme.of(context).platform ==
                    TargetPlatform.iOS) ...<Widget>[
                  const SizedBox(width: 12),
                  Expanded(
                    child: _TombolSosial(
                      tooltip: 'Masuk dengan Apple',
                      onPressed: _sedangMasuk
                          ? null
                          : () => _loginSosial(ProviderSosial.apple),
                      child: const SocialLogoBox(
                        brand: SocialBrand.apple,
                        size: 20,
                        color: AppColors.xBlack,
                      ),
                    ),
                  ),
                ],
              ],
            ),

            const SizedBox(height: 20),

            // Tombol "Buat akun baru": outline indigo, teks navy.
            SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: _sedangMasuk ? null : _keDaftar,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  backgroundColor: Colors.transparent,
                  side: BorderSide(
                    color: AppColors.secondary.withValues(alpha: 0.55),
                    width: 1.2,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Buat akun baru',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: gelap ? AppColors.accent : AppColors.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Baris "Ingat saya": kotak centang indigo + label yang bisa diklik.
class _IngatSaya extends StatelessWidget {
  const _IngatSaya({
    required this.nilai,
    required this.warnaTeks,
    required this.onChanged,
  });

  final bool nilai;
  final Color warnaTeks;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => onChanged(!nilai),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: 20,
              height: 20,
              child: Transform.scale(
                scale: 0.85,
                child: Checkbox(
                  value: nilai,
                  activeColor: AppColors.secondary,
                  side: BorderSide(
                    color: warnaTeks.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                  onChanged: (bool? v) => onChanged(v ?? false),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Ingat saya',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: warnaTeks),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Label kecil di atas field isian.
class _LabelInput extends StatelessWidget {
  const _LabelInput({
    required this.label,
    required this.child,
    required this.warnaLabel,
  });

  final String label;
  final Widget child;
  final Color warnaLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 7),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: warnaLabel,
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Tombol sosial seragam: tinggi 48, radius 12, putih, border lavender.
class _TombolSosial extends StatelessWidget {
  const _TombolSosial({
    required this.tooltip,
    required this.onPressed,
    required this.child,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bool gelap = Theme.of(context).brightness == Brightness.dark;

    return Tooltip(
      message: tooltip,
      child: SizedBox(
        height: 48,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            backgroundColor: gelap
                ? AppColors.darkSurfaceAlt
                : AppColors.surface,
            side: BorderSide(
              color: gelap ? AppColors.darkBorder : AppColors.border,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            minimumSize: const Size(0, 48),
          ),
          child: Center(child: child),
        ),
      ),
    );
  }
}

/// Divider putus-putus dengan label di tengah.
///
/// Garis digambar dengan [CustomPainter] sederhana supaya tidak perlu
/// package tambahan.
class _DividerPutusPutus extends StatelessWidget {
  const _DividerPutusPutus({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final Color garis = color.withValues(alpha: 0.32);

    return Row(
      children: <Widget>[
        Expanded(child: CustomPaint(painter: _GarisPutus(garis))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: color),
          ),
        ),
        Expanded(child: CustomPaint(painter: _GarisPutus(garis))),
      ],
    );
  }
}

/// Garis horizontal putus-putus.
class _GarisPutus extends CustomPainter {
  const _GarisPutus(this.warna);

  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    const double dash = 4;
    const double gap = 4;
    final Paint cat = Paint()
      ..color = warna
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;

    final double y = size.height / 2;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, y),
        Offset((x + dash).clamp(0, size.width), y),
        cat,
      );
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_GarisPutus oldDelegate) => oldDelegate.warna != warna;
}

/// Blob gradient lavender–indigo yang sangat halus di pojok atas/latar.
class _DekorasiLatar extends StatelessWidget {
  const _DekorasiLatar();

  @override
  Widget build(BuildContext context) {
    final bool gelap = Theme.of(context).brightness == Brightness.dark;

    return IgnorePointer(
      child: Stack(
        children: <Widget>[
          Positioned(
            top: -110,
            right: -80,
            child: _Blob(
              size: 280,
              colors: <Color>[
                AppColors.accent.withValues(alpha: gelap ? 0.16 : 0.55),
                AppColors.secondary.withValues(alpha: gelap ? 0.10 : 0.14),
              ],
            ),
          ),
          Positioned(
            bottom: -120,
            left: -100,
            child: _Blob(
              size: 300,
              colors: <Color>[
                AppColors.secondary.withValues(alpha: gelap ? 0.12 : 0.12),
                AppColors.accent.withValues(alpha: gelap ? 0.10 : 0.38),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Lingkaran gradient dengan tepi lembut.
class _Blob extends StatelessWidget {
  const _Blob({required this.size, required this.colors});

  final double size;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: colors),
      ),
    );
  }
}
