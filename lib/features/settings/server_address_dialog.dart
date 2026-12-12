import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../core/config/server_config.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/status_colors.dart';

/// Sunucu adresini değiştirme penceresi (giriş ekranının altındaki küçük bağlantıdan açılır).
/// Metin kutusu, hata ve test sonucu bu pencereye özel → setState ile yönetiliyor.
/// "Test connection" YAZILAN adresi dener, kaydetmeden: yanlış adres kaydedilip uygulama bozulmasın.
class ServerAddressDialog extends ConsumerStatefulWidget {
  const ServerAddressDialog({super.key});

  @override
  ConsumerState<ServerAddressDialog> createState() => _ServerAddressDialogState();
}

class _ServerAddressDialogState extends ConsumerState<ServerAddressDialog> {
  late final TextEditingController _controller;
  String? _error;
  bool _saving = false;
  bool _testing = false;
  (bool ok, String message)? _testResult; // son testin sonucu (alanın altında gösterilir)

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(serverUrlProvider)); // mevcut adresle başla
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(serverUrlProvider.notifier).save(_controller.text);
      if (mounted) Navigator.of(context).pop();
    } on FormatException catch (e) {
      setState(() {
        _error = e.message; // normalizeServerUrl'deki İngilizce mesaj
        _saving = false;
      });
    }
  }

  /// Yazılan adrese ayrı, kısa ömürlü bir istemciyle GET /api/ping (uygulamanın ApiClient'ı kayıtlı adresi kullanıyor)
  Future<void> _test() async {
    final String url;
    try {
      url = normalizeServerUrl(_controller.text);
    } on FormatException catch (e) {
      setState(() => _error = e.message);
      return;
    }
    setState(() {
      _testing = true;
      _error = null;
      _testResult = null;
    });
    final dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 3),
      receiveTimeout: const Duration(seconds: 3),
    ));
    (bool, String) result;
    try {
      await dio.get<dynamic>('$url/api/ping');
      result = (true, 'Connected to the server');
    } catch (e) {
      result = (false, friendlyErrorMessage(e));
    } finally {
      dio.close();
    }
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testResult = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final status = context.status;
    final result = _testResult;

    return AlertDialog(
      title: const Text('Server address'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: InputDecoration(
              hintText: 'http://192.168.1.111:8080',
              errorText: _error,
            ),
            onChanged: (_) => setState(() => _testResult = null), // adres değişti → eski sonuç geçersiz
            onSubmitted: (_) => _save(),
          ),
          const Gap(AppSpacing.sm),
          TextButton.icon(
            onPressed: _testing ? null : _test,
            icon: _testing
                ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.wifi_tethering),
            label: const Text('Test connection'),
          ),
          if (result != null)
            Row(
              children: [
                Icon(result.$1 ? Icons.check_circle : Icons.error_outline,
                    size: 18, color: result.$1 ? status.ok : Theme.of(context).colorScheme.error),
                const Gap(AppSpacing.sm),
                Expanded(child: Text(result.$2, style: Theme.of(context).textTheme.bodySmall)),
              ],
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save, // kaydederken buton pasif
          child: const Text('Save'),
        ),
      ],
    );
  }
}

/// Giriş ve "sunucuya ulaşılamıyor" ekranlarının altındaki küçük, sönük bağlantı: "⚙ localhost:8080".
/// Son kullanıcı normalde dokunmaz; kurulum/geliştirme sırasında adres buradan değiştirilir (13.6 kararı).
class ServerSettingsLink extends ConsumerWidget {
  const ServerSettingsLink({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = ref.watch(serverUrlProvider);
    final host = Uri.tryParse(url)?.authority ?? url; // "http://localhost:8080" → "localhost:8080"

    return TextButton.icon(
      style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant),
      onPressed: () => showDialog<void>(context: context, builder: (_) => const ServerAddressDialog()),
      icon: const Icon(Icons.settings_outlined, size: 18),
      label: Text(host),
    );
  }
}
