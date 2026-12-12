import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/server_config.dart';

/// Kullanıcının seçtiği tema (System / Light / Dark). Telefona kaydedilir; ilk açılışta koyu (13.1 kararı).
/// MaterialApp bunu watch ediyor → Account'ta değiştirince bütün uygulama anında yeniden çizilir.
final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const _prefsKey = 'theme_mode';
  static const _default = ThemeMode.dark;

  @override
  ThemeMode build() {
    final saved = ref.read(sharedPreferencesProvider).getString(_prefsKey);
    // Kayıtlı değer bozuksa/bilinmiyorsa varsayılana dön (uygulama çökmesin)
    return ThemeMode.values.asNameMap()[saved] ?? _default;
  }

  Future<void> select(ThemeMode mode) async {
    state = mode; // önce ekran değişsin, kayıt arkadan
    await ref.read(sharedPreferencesProvider).setString(_prefsKey, mode.name);
  }
}
