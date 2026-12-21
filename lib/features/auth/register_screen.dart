import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:bse/data/repos/auth_repo.dart';
import 'package:bse/features/login_screen.dart' show AuthLayout;
import 'package:bse/shared/widgets/pixel/pixel_ui.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _repo = AuthRepo();

  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();

  final _formKey = GlobalKey<FormState>();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _repo.signUp(_name.text, _email.text, _pass.text);
      if (mounted) context.go('/groups');
    } catch (e) {
      setState(() => _error = _humanizeAuthError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _humanizeAuthError(Object e) {
    final msg = e.toString().toLowerCase();
    if (msg.contains('user already registered') || msg.contains('already registered')) {
      return 'Ese email ya tiene cuenta';
    }
    if (msg.contains('password should be at least')) return 'La contraseña es muy corta';
    if (msg.contains('invalid email')) return 'Email inválido';
    if (msg.contains('network') || msg.contains('socket')) return 'Problema de conexión';
    return 'No se pudo crear la cuenta';
  }

  @override
  Widget build(BuildContext context) {
    return PixelScaffold(
      title: 'Crear cuenta',
      showBack: false,
      body: AuthLayout(
        cardTitle: 'Empecemos',
        intro: 'Creá una cuenta para armar grupos y cargar gastos.',
        children: [
          Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                  style: PixelFonts.body(),
                  decoration: const InputDecoration(
                    labelText: 'Nombre',
                    prefixIcon: PixelFieldIcon(PixelGlyphs.person),
                  ),
                  validator: (v) {
                    final s = (v ?? '').trim();
                    if (s.isEmpty) return 'Ingresá tu nombre';
                    if (s.length < 2) return 'Nombre muy corto';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  style: PixelFonts.body(),
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: PixelFieldIcon(PixelGlyphs.mail),
                  ),
                  validator: (v) {
                    final s = (v ?? '').trim();
                    if (s.isEmpty) return 'Ingresá tu email';
                    if (!s.contains('@')) return 'Email inválido';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _pass,
                  obscureText: true,
                  autofillHints: const [AutofillHints.newPassword],
                  style: PixelFonts.body(),
                  decoration: const InputDecoration(
                    labelText: 'Contraseña',
                    prefixIcon: PixelFieldIcon(PixelGlyphs.lock),
                    helperText: 'Mínimo 6 caracteres',
                  ),
                  validator: (v) {
                    final s = (v ?? '');
                    if (s.isEmpty) return 'Ingresá una contraseña';
                    if (s.length < 6) return 'Mínimo 6 caracteres';
                    return null;
                  },
                  onFieldSubmitted: (_) => _register(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_error != null)
            PixelNotice(
              _error!,
              kind: PixelNoticeKind.error,
              margin: const EdgeInsets.only(bottom: 12),
            ),
          PixelButton(
            label: 'Crear cuenta',
            expand: true,
            loading: _loading,
            onPressed: _loading ? null : _register,
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton(
              onPressed: _loading ? null : () => context.go('/login'),
              child: const Text('Ya tengo cuenta'),
            ),
          ),
        ],
      ),
    );
  }
}
