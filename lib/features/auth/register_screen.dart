import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_spacing.dart';
import 'auth_notifier.dart';
import 'login_screen.dart';

/// Davet koduyla kayıt (15. adım): ad, soyad, kod, şifre (+ tekrarı). Kullanıcı adı ad soyaddan üretilir,
/// rol koddan gelir. Başarılı olunca kullanıcı adı bir pencerede gösterilir ve kullanıcı otomatik giriş yapar.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  static const minPasswordLength = 12; // backend kuralı

  final _formKey = GlobalKey<FormState>();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_firstName, _lastName, _code, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final auth = ref.read(authProvider.notifier);
    try {
      final username = await auth.register(
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
        inviteCode: _code.text.trim(),
        password: _password.text,
      );
      TextInput.finishAutofillContext(); // şifre yöneticisi kaydetmeyi önerebilsin
      if (!mounted) return;
      await _showUsername(username);
      if (!mounted) return;
      Navigator.of(context).pop(); // giriş ekranına dön; AuthGate oradan ana ekrana geçer
      await auth.finishSignIn();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = friendlyErrorMessage(e); // örn. "Invite code is invalid, expired or already used"
        _submitting = false;
      });
    }
  }

  /// Kullanıcı adı otomatik üretildi: bir sonraki girişte lazım, açıkça göster
  Future<void> _showUsername(String username) {
    final text = Theme.of(context).textTheme;
    return showDialog<void>(
      context: context,
      barrierDismissible: false, // yanlışlıkla kapanıp kullanıcı adı görülmeden geçilmesin
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.check_circle_outline),
        title: const Text('Account created'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Your username is', textAlign: TextAlign.center),
            const Gap(AppSpacing.sm),
            SelectableText(username, style: text.titleLarge, textAlign: TextAlign.center),
            const Gap(AppSpacing.sm),
            Text('Use it with your password to sign in next time.',
                textAlign: TextAlign.center, style: text.bodySmall),
          ],
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Continue')),
        ],
      ),
    );
  }

  static String? _nameValidator(String? v, String field) {
    final value = v?.trim() ?? '';
    if (value.isEmpty) return 'Enter your $field';
    // Backend ile aynı kural: harfle başlar; harf, boşluk, tire, kesme işareti
    if (!RegExp(r"^\p{L}[\p{L} '\-]*$", unicode: true).hasMatch(value)) return 'Use letters only';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: AutofillGroup(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Ask an administrator for an invite code. Your role comes from the code.',
                          style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
                      const Gap(AppSpacing.xl),
                      if (_error != null) ...[
                        ErrorBanner(message: _error!),
                        const Gap(AppSpacing.lg),
                      ],
                      TextFormField(
                        controller: _firstName,
                        decoration: const InputDecoration(labelText: 'First name', prefixIcon: Icon(Icons.person_outline)),
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.givenName],
                        maxLength: 50,
                        buildCounter: _noCounter,
                        validator: (v) => _nameValidator(v, 'first name'),
                      ),
                      const Gap(AppSpacing.md),
                      TextFormField(
                        controller: _lastName,
                        decoration: const InputDecoration(labelText: 'Last name', prefixIcon: Icon(Icons.badge_outlined)),
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.familyName],
                        maxLength: 50,
                        buildCounter: _noCounter,
                        validator: (v) => _nameValidator(v, 'last name'),
                      ),
                      const Gap(AppSpacing.md),
                      TextFormField(
                        controller: _code,
                        decoration: const InputDecoration(
                          labelText: 'Invite code',
                          hintText: 'XXXX-XXXX',
                          prefixIcon: Icon(Icons.vpn_key_outlined),
                        ),
                        textCapitalization: TextCapitalization.characters,
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.next,
                        // Küçük harf yazılsa da büyük görünsün (backend zaten büyük/küçük harf ayırmıyor)
                        inputFormatters: [_UpperCaseFormatter(), LengthLimitingTextInputFormatter(12)],
                        validator: (v) {
                          final code = (v ?? '').replaceAll(RegExp(r'[\s-]'), '');
                          return code.length == 8 ? null : 'The code has 8 characters, like K7QM-2XPA';
                        },
                      ),
                      const Gap(AppSpacing.md),
                      TextFormField(
                        controller: _password,
                        obscureText: _obscure,
                        decoration: InputDecoration(
                          labelText: 'Password',
                          helperText: 'At least $minPasswordLength characters',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                            tooltip: _obscure ? 'Show password' : 'Hide password',
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newPassword],
                        validator: (v) =>
                            (v ?? '').length < minPasswordLength ? 'Use at least $minPasswordLength characters' : null,
                      ),
                      const Gap(AppSpacing.md),
                      TextFormField(
                        controller: _confirm,
                        obscureText: _obscure,
                        decoration: const InputDecoration(labelText: 'Confirm password', prefixIcon: Icon(Icons.lock_outline)),
                        autocorrect: false,
                        enableSuggestions: false,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        validator: (v) => v != _password.text ? 'Passwords do not match' : null,
                      ),
                      const Gap(AppSpacing.xl),
                      FilledButton(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                        onPressed: _submitting ? null : _submit,
                        child: _submitting
                            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Create account'),
                      ),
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

  // maxLength'in "0/50" sayacını gizle (sınır yine geçerli)
  static Widget? _noCounter(BuildContext context, {required int currentLength, required bool isFocused, int? maxLength}) =>
      null;
}

/// Yazılanı büyük harfe çevirir (imleç yerinde kalır)
class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}
