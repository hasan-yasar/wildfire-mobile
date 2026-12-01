import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/server_config.dart';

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