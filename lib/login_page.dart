import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'services/all_services.dart';
import 'admin_console.dart';
import 'theme/app_theme.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with SingleTickerProviderStateMixin {
  final _emailCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  final _formKey   = GlobalKey<FormState>();
  bool _obscure = true;
  bool _loading = false;
  final _auth = AuthService();

  late final AnimationController _animCtrl;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..forward();
    _fadeAnim  = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(begin: const Offset(0, 0.18), end: Offset.zero)
        .animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() { _emailCtrl.dispose(); _passCtrl.dispose(); _animCtrl.dispose(); super.dispose(); }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    HapticFeedback.lightImpact();
    setState(() => _loading = true);
    try {
      final user = await _auth.signIn(_emailCtrl.text.trim(), _passCtrl.text);
      if (user != null) {
        await _auth.reloadUser();
        if (!_auth.isEmailVerified) {
          await _auth.sendVerification();
          if (mounted) { setState(() => _loading = false); _showVerificationDialog(); }
          return;
        }
        if (!mounted) return;
        Navigator.of(context).pushReplacement(PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 450),
          pageBuilder: (_, anim, __) => FadeTransition(opacity: anim, child: const AdminConsole()),
        ));
      } else {
        if (mounted) { setState(() => _loading = false); _showError('Credenciales incorrectas. Verifica tu correo y contraseña.'); }
      }
    } catch (e) {
      if (mounted) { setState(() => _loading = false); _showError('Error al iniciar sesión: $e'); }
    }
  }

  void _showVerificationDialog() {
    showDialog(context: context, barrierDismissible: false, builder: (ctx) => AlertDialog(
      title: const Text('Verificación requerida'),
      content: const Text('Hemos enviado un enlace de verificación a tu correo electrónico. Revisa tu bandeja de entrada y spam, luego regresa aquí.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cerrar')),
        ElevatedButton(
          onPressed: () async {
            await _auth.reloadUser();
            if (_auth.isEmailVerified) {
              Navigator.pop(ctx);
              if (!mounted) return;
              Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const AdminConsole()));
            } else {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Correo aun no verificado. Revisa tu bandeja.')));
            }
          },
          child: const Text('Ya verifique'),
        ),
      ],
    ));
  }

  void _showError(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    backgroundColor: AppTheme.red.withOpacity(0.9),
    margin: const EdgeInsets.all(16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    content: Row(children: [const Icon(Icons.error_outline_rounded, color: Colors.white, size: 18), const SizedBox(width: 10), Expanded(child: Text(msg, style: const TextStyle(color: Colors.white)))]),
  ));

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF040C18), Color(0xFF071526), Color(0xFF0A1E38), Color(0xFF062010)],
              stops: [0.0, 0.4, 0.7, 1.0],
            ),
          ),
          child: Stack(children: [
            // Decorative elements
            Positioned(top: -80, right: -80, child: Container(width: 260, height: 260,
              decoration: BoxDecoration(shape: BoxShape.circle, color: AppTheme.primary.withOpacity(0.04)))),
            Positioned(bottom: -60, left: -60, child: Container(width: 200, height: 200,
              decoration: BoxDecoration(shape: BoxShape.circle, color: AppTheme.green.withOpacity(0.05)))),
            Positioned(top: MediaQuery.of(context).size.height * 0.3, left: -40, child: Container(width: 120, height: 120,
              decoration: BoxDecoration(shape: BoxShape.circle, color: AppTheme.primary.withOpacity(0.03)))),
            // Content
            SafeArea(child: Center(child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: FadeTransition(opacity: _fadeAnim, child: SlideTransition(position: _slideAnim,
                child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440), child: _card()),
              )),
            ))),
          ]),
        ),
      ),
    );
  }

  Widget _card() => Container(
    padding: const EdgeInsets.all(28),
    decoration: BoxDecoration(
      color: AppTheme.surface.withOpacity(0.95),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: AppTheme.border),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 50, offset: const Offset(0, 24))],
    ),
    child: Form(key: _formKey, child: Column(mainAxisSize: MainAxisSize.min, children: [
      // Logo mark
      Container(width: 72, height: 72,
        decoration: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: AppTheme.primary.withOpacity(0.4), blurRadius: 24, offset: const Offset(0, 10))],
        ),
        child: const Icon(Icons.agriculture_rounded, color: Colors.white, size: 36)),
      const SizedBox(height: 20),
      const Text('Ganaderia App', style: TextStyle(color: AppTheme.textPrimary, fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.8)),
      const SizedBox(height: 4),
      const Text('Administracion integral de finca ganadera', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
      const SizedBox(height: 32),

      // Email
      TextFormField(
        controller: _emailCtrl,
        style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          labelText: 'Correo electronico',
          prefixIcon: Icon(Icons.email_outlined, size: 19),
        ),
        validator: (v) => (v == null || v.isEmpty) ? 'Ingresa tu correo' : null,
      ),
      const SizedBox(height: 14),

      // Password
      TextFormField(
        controller: _passCtrl,
        obscureText: _obscure,
        style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => _login(),
        decoration: InputDecoration(
          labelText: 'Contrasena',
          prefixIcon: const Icon(Icons.lock_outline_rounded, size: 19),
          suffixIcon: IconButton(
            icon: Icon(_obscure ? Icons.visibility_off_rounded : Icons.visibility_rounded, size: 19, color: AppTheme.textMuted),
            onPressed: () => setState(() => _obscure = !_obscure),
          ),
        ),
        validator: (v) => (v == null || v.isEmpty) ? 'Ingresa tu contrasena' : null,
      ),
      const SizedBox(height: 28),

      // Submit button
      SizedBox(width: double.infinity, height: 52, child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          gradient: _loading ? null : AppTheme.primaryGradient,
          color: _loading ? AppTheme.surfaceAlt : null,
          borderRadius: BorderRadius.circular(13),
          boxShadow: _loading ? null : [BoxShadow(color: AppTheme.primary.withOpacity(0.4), blurRadius: 18, offset: const Offset(0, 7))],
        ),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent, shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
          ),
          onPressed: _loading ? null : _login,
          child: _loading
              ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
              : const Text('Iniciar sesion', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: 0.3)),
        ),
      )),
      const SizedBox(height: 28),

      // Divider + footer
      Row(children: [
        Expanded(child: Container(height: 0.8, color: AppTheme.border)),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text('v1.0.0', style: const TextStyle(color: AppTheme.textMuted, fontSize: 11))),
        Expanded(child: Container(height: 0.8, color: AppTheme.border)),
      ]),
      const SizedBox(height: 14),
      const Text('Ganaderia App © 2026', style: TextStyle(color: AppTheme.textMuted, fontSize: 11)),
    ])),
  );
}
