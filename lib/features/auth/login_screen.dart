import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/config/server_config.dart';
import '../settings/server_address_dialog.dart';
import 'auth_notifier.dart';

/// Giriş ekranı. Form alanları, "giriş yapılıyor" ve hata mesajı bu ekrana özel → setState.
/// Oturumun kendisi (giriş yapıldı mı) uygulama geneli → authProvider (Riverpod).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Oturum kendiliğinden kapandıysa (refresh token reddedildi) sebebini göster
    final auth = ref.read(authProvider).value;
    if (auth is SignedOut) {
      _error = auth.message;
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).login(_usernameController.text.trim(), _passwordController.text);
      // Başarılı: AuthGate ana ekrana geçer. Şifre yöneticisine "bu bilgileri kaydet" sinyali:
      TextInput.finishAutofillContext();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = friendlyErrorMessage(e); // örn. "Invalid username or password"
        _submitting = false;
      });
      _passwordController.clear(); // yanlış şifre ekranda kalmasın
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: AutofillGroup( // şifre yöneticisi iki alanı birlikte doldurabilsin
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(Icons.local_fire_department, size: 64, color: colors.primary),
                      const Gap(AppSpacing.sm),
                      Text('Wildfire Alerts', textAlign: TextAlign.center, style: text.headlineMedium),
                      const Gap(AppSpacing.xs),
                      Text('Sign in to continue', textAlign: TextAlign.center,
                          style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
                      const Gap(AppSpacing.xxl),
                      TextFormField(
                        controller: _usernameController,
                        decoration: const InputDecoration(
                          labelText: 'Username',
                          prefixIcon: Icon(Icons.person),
                          border: OutlineInputBorder(),
                        ),
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.username],
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your username' : null,
                      ),
                      const Gap(AppSpacing.lg),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                            tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          ),
                        ),
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        onFieldSubmitted: (_) => _submit(),
                        validator: (v) => (v == null || v.isEmpty) ? 'Enter your password' : null,
                      ),
                      if (_error != null) ...[
                        const Gap(AppSpacing.lg),
                        Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: colors.error)),
                      ],
                      const Gap(AppSpacing.xl),
                      FilledButton(
                        onPressed: _submitting ? null : _submit,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                          child: _submitting
                              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Text('Sign in'),
                        ),
                      ),
                      const Gap(AppSpacing.xl),
                      const ServerAddressTile(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Server: http://…:8080" + düzenle + bağlantıyı test et. Giriş ve hata ekranında kullanılıyor.
class ServerAddressTile extends ConsumerStatefulWidget {
  const ServerAddressTile({super.key});

  @override
  ConsumerState<ServerAddressTile> createState() => _ServerAddressTileState();
}

class _ServerAddressTileState extends ConsumerState<ServerAddressTile> {
  bool _testing = false;

  Future<void> _testConnection() async {
    setState(() => _testing = true);
    final messenger = ScaffoldMessenger.of(context);
    String message;
    try {
      await ref.read(apiClientProvider).ping();
      message = 'Connected to the server';
    } catch (e) {
      message = friendlyErrorMessage(e);
    }
    if (!mounted) return;
    setState(() => _testing = false);
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final serverUrl = ref.watch(serverUrlProvider);
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.dns),
            title: const Text('Server'),
            subtitle: Text(serverUrl),
            trailing: IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Change server address',
              onPressed: () => showDialog<void>(context: context, builder: (_) => const ServerAddressDialog()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md),
            child: Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _testing ? null : _testConnection,
                icon: _testing
                    ? SizedBox(height: 16, width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: colors.primary))
                    : const Icon(Icons.wifi_tethering),
                label: const Text('Test connection'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
