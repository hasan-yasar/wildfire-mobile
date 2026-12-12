import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_logo.dart';
import '../settings/server_address_dialog.dart';
import 'auth_notifier.dart';
import 'register_screen.dart';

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
                      // Marka başlığı (13.6): logo + ad + kısa tanım
                      const Center(child: AppLogo(size: 80)),
                      const Gap(AppSpacing.lg),
                      Text('Wildfire Alerts', textAlign: TextAlign.center, style: text.headlineMedium),
                      const Gap(AppSpacing.xs),
                      Text('Early smoke and flame detection', textAlign: TextAlign.center,
                          style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
                      const Gap(AppSpacing.xxl),
                      // Hata: düz kırmızı yazı yerine ikonlu, renkli şerit → gözden kaçmaz
                      if (_error != null) ...[
                        ErrorBanner(message: _error!),
                        const Gap(AppSpacing.lg),
                      ],
                      TextFormField(
                        controller: _usernameController,
                        decoration: const InputDecoration(
                          labelText: 'Username',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.username],
                        validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your username' : null,
                      ),
                      const Gap(AppSpacing.md),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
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
                      const Gap(AppSpacing.xl),
                      FilledButton(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                        onPressed: _submitting ? null : _submit,
                        child: _submitting
                            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Sign in'),
                      ),
                      const Gap(AppSpacing.md),
                      // Davet koduyla kayıt (15. adım). Açık kayıt yok: kodu admin verir.
                      TextButton(
                        onPressed: _submitting
                            ? null
                            : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterScreen())),
                        child: const Text('Have an invite code? Create account'),
                      ),
                      const Gap(AppSpacing.xl),
                      // Sunucu ayarı: sönük küçük bağlantı (son kullanıcının işi değil)
                      const Center(child: ServerSettingsLink()),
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

/// Giriş/kayıt hatası şeridi (kayıt ekranı da kullanıyor): "Invalid username or password", "Too many failed attempts…", oturum süresi doldu…
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: colors.errorContainer, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: colors.onErrorContainer),
          const Gap(AppSpacing.md),
          Expanded(child: Text(message, style: TextStyle(color: colors.onErrorContainer))),
        ],
      ),
    );
  }
}
