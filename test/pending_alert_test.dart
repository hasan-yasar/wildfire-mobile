import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildfire/features/notifications/notification_taps.dart';

void main() {
  // Bildirime dokunuş "posta kutusu": id bekler, bir kez alınır (aynı alarm iki kez açılmasın)
  test('pending alert id is kept until taken, then cleared', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final pending = container.read(pendingAlertIdProvider.notifier);

    expect(container.read(pendingAlertIdProvider), isNull);

    pending.open(42);
    expect(container.read(pendingAlertIdProvider), 42);

    expect(pending.take(), 42);
    expect(container.read(pendingAlertIdProvider), isNull);
    expect(pending.take(), isNull);
  });
}
