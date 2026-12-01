import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../core/config/server_config.dart';

/// Backend'e ping. autoDispose: ekran kapanınca sonuç bellekte tutulmaz.
final pingProvider = FutureProvider.autoDispose((ref) {
  return ref.watch(apiClientProvider).ping();
});

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final serverUrl = ref.watch(serverUrlProvider);
    final ping = ref.watch(pingProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Wildfire Alerts'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Server address',
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => const ServerAddressDialog(),
            ),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(serverUrl, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 24),
              // AsyncValue'nun üç hali: veri geldi / bekleniyor / hata
              ping.when(
                data: (result) => _StatusView(
                  icon: Icons.check_circle,
                  color: Colors.green,
                  title: 'Connected',
                  subtitle: 'Server time: ${_formatTime(result.serverTime)}',
                ),
                loading: () => const CircularProgressIndicator(),
                error: (error, _) => _StatusView(
                  icon: Icons.error,
                  color: Colors.red,
                  title: 'Not connected',
                  subtitle: friendlyErrorMessage(error),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => ref.invalidate(pingProvider), // sonucu at, yeniden iste
                icon: const Icon(Icons.refresh),
                label: const Text('Test again'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatTime(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
  }
}

class _StatusView extends StatelessWidget {
  const _StatusView({required this.icon, required this.color, required this.title, required this.subtitle});

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 56),
        const SizedBox(height: 8),
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(subtitle, textAlign: TextAlign.center),
      ],
    );
  }
}

/// Sunucu adresini değiştirme penceresi.
/// Metin kutusu ve hata mesajı bu pencereye özel → setState ile yönetiliyor.
class ServerAddressDialog extends ConsumerStatefulWidget {
  const ServerAddressDialog({super.key});

  @override
  ConsumerState<ServerAddressDialog> createState() => _ServerAddressDialogState();
}

class _ServerAddressDialogState extends ConsumerState<ServerAddressDialog> {
  late final TextEditingController _controller;
  String? _error;
  bool _saving = false;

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

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Server address'),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.url,
        autocorrect: false,
        decoration: InputDecoration(
          hintText: 'http://192.168.1.111:8080',
          errorText: _error,
        ),
        onSubmitted: (_) => _save(),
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