import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:bse/data/repos/auth_repo.dart';
import 'package:bse/shared/widgets/bse_logo.dart';
import 'package:bse/shared/widgets/pixel/pixel_ui.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _repo = AuthRepo();

  final _email = TextEditingController();
  final _pass = TextEditingController();

  final _formKey = GlobalKey<FormState>();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _repo.signIn(_email.text, _pass.text);
      if (mounted) context.go('/groups');
    } catch (e) {
      setState(() => _error = _humanizeAuthError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _humanizeAuthError(Object e) {
    final msg = e.toString().toLowerCase();
    if (msg.contains('invalid login credentials')) return 'Email o contraseña incorrectos';
    if (msg.contains('email not confirmed')) return 'Confirmá tu email antes de ingresar';
    if (msg.contains('network') || msg.contains('socket')) return 'Problema de conexión';
    return 'No se pudo ingresar';
  }

  @override
  Widget build(BuildContext context) {
    return PixelScaffold(
      title: 'Ingresar',
      showBack: false,
      body: AuthLayout(
        cardTitle: 'Bienvenido',
        intro: 'Ingresá para ver tus grupos y gastos.',
        children: [
          Form(
            key: _formKey,
            child: Column(
              children: [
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
                  autofillHints: const [AutofillHints.password],
                  style: PixelFonts.body(),
                  decoration: const InputDecoration(
                    labelText: 'Contraseña',
                    prefixIcon: PixelFieldIcon(PixelGlyphs.lock),
                  ),
                  validator: (v) {
                    final s = (v ?? '');
                    if (s.isEmpty) return 'Ingresá tu contraseña';
                    if (s.length < 6) return 'Mínimo 6 caracteres';
                    return null;
                  },
                  onFieldSubmitted: (_) => _login(),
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
            label: 'Entrar',
            expand: true,
            loading: _loading,
            onPressed: _loading ? null : _login,
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton(
              onPressed: _loading ? null : () => context.go('/register'),
              child: const Text('Crear cuenta'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Layout compartido de login / registro: logo + card central.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.cardTitle,
    required this.intro,
    required this.children,
  });

  final String cardTitle;
  final String intro;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, c) => Center(
                    child: BseLogo(width: c.maxWidth * 0.8),
                  ),
                ),
                const SizedBox(height: 20),
                PixelCard(
                  title: cardTitle,
                  rivets: true,
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        intro,
                        style: PixelFonts.body(size: 21, color: PixelColors.inkMuted),
                      ),
                      const SizedBox(height: 16),
                      ...children,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
