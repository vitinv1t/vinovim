import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:vinovim/engines/sync_engine/backend.dart';
import 'package:vinovim/engines/sync_engine/local_store.dart';
import 'package:vinovim/core/theme/vv_colors.dart';
import 'package:vinovim/core/widgets/vv_widgets.dart';
import 'package:vinovim/core/i18n/i18n.dart';

/// Preference key: the user chose to use the app without an account.
const String authSkippedKey = 'auth.skipped';

/// Sign in / create account with email and password.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  bool _signUp = false;
  bool _busy = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final client = ref.read(supabaseProvider);
    if (client == null) return;
    final email = _email.text.trim();
    final password = _password.text;
    if (!email.contains('@')) return setState(() => _error = tr('Escreve um email válido.'));
    if (password.length < 6) return setState(() => _error = tr('A palavra-passe precisa de pelo menos 6 caracteres.'));
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
    });
    try {
      if (_signUp) {
        final res = await client.auth.signUp(
          email: email,
          password: password,
          data: {if (_name.text.trim().isNotEmpty) 'name': _name.text.trim()},
        );
        if (res.session == null) {
          setState(() => _info = tr('Conta criada. Confirma o teu email e depois entra.'));
          return;
        }
      } else {
        await client.auth.signInWithPassword(email: email, password: password);
      }
      if (mounted) context.go('/profiles');
    } on AuthException catch (e) {
      setState(() => _error = _authMessage(e));
    } on Exception catch (e) {
      setState(() => _error = describeError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _authMessage(AuthException e) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login')) return tr('Email ou palavra-passe incorretos.');
    if (m.contains('already registered')) return tr('Já existe uma conta com este email.');
    if (m.contains('email not confirmed')) return tr('Confirma primeiro o teu email.');
    return e.message;
  }

  Future<void> _skip() async {
    await ref.read(localStoreProvider).setBool(authSkippedKey, true);
    if (mounted) context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final wide = VvLayout.isWide(context);
    final form = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Image.asset(VvAssets.wordmark, height: 30, alignment: Alignment.centerLeft),
          const SizedBox(height: 28),
          Text(_signUp ? tr('Criar conta') : tr('Entrar'), style: t.headlineLarge),
          const SizedBox(height: 6),
          Text(tr('A tua lista, perfis e progresso sincronizados em todos os dispositivos.'), style: t.bodyMedium),
          const SizedBox(height: 24),
          if (_signUp) ...[
            TextField(controller: _name, decoration: InputDecoration(hintText: tr('Nome')), textInputAction: TextInputAction.next),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(hintText: tr('Email')),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _password,
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            decoration: InputDecoration(hintText: tr('Palavra-passe')),
            onSubmitted: (_) => _submit(),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: VvColors.danger)),
          ],
          if (_info != null) ...[
            const SizedBox(height: 12),
            Text(_info!, style: const TextStyle(color: VvColors.success)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(_signUp ? tr('Criar conta') : tr('Entrar')),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _busy ? null : () => setState(() {
              _signUp = !_signUp;
              _error = null;
              _info = null;
            }),
            child: Text(_signUp ? tr('Já tenho conta') : tr('Criar uma conta')),
          ),
          const Divider(height: 32),
          OutlinedButton(onPressed: _busy ? null : _skip, child: Text(tr('Continuar sem conta'))),
        ],
      ),
    );
    return Scaffold(
      body: Row(
        children: [
          if (wide)
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: VvColors.aura(opacity: 0.45)),
                child: Center(child: Image.asset(VvAssets.viniPopcorn, width: 360)),
              ),
            ),
          Expanded(
            child: SafeArea(
              child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(28), child: form)),
            ),
          ),
        ],
      ),
    );
  }
}
