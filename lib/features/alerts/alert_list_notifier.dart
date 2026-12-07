import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'alert_api.dart';
import 'alert_models.dart';

/// Listenin ekrandaki hali
class AlertListState {
  const AlertListState({
    required this.items,
    required this.hasNext,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  final List<Alert> items;
  final bool hasNext;          // "Load more" butonu görünsün mü
  final bool isLoadingMore;    // buton yerine çember
  final Object? loadMoreError; // sonraki sayfa gelmezse liste kaybolmasın, sadece altta hata görünsün

  AlertListState copyWith({
    List<Alert>? items,
    bool? hasNext,
    bool? isLoadingMore,
    Object? loadMoreError,
  }) {
    return AlertListState(
      items: items ?? this.items,
      hasNext: hasNext ?? this.hasNext,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreError: loadMoreError, // bilerek "?? this" yok: her değişiklikte eski hata temizlensin
    );
  }
}
/// Parametre: hangi durum (null = hepsi). Her filtre için ayrı bir liste örneği.
final alertListProvider = AsyncNotifierProvider.autoDispose
    .family<AlertListNotifier, AlertListState, AlertStatus?>(AlertListNotifier.new);

class AlertListNotifier extends AsyncNotifier<AlertListState> {
  AlertListNotifier(this.status); // Riverpod 3: family parametresi constructor'a gelir

  final AlertStatus? status;
  static const _pageSize = 20;
  int _nextPage = 0;

  /// İlk sayfa. Sunucu adresi değişirse (alertApiProvider watch) baştan çalışır.
  @override
  Future<AlertListState> build() async {
    // Her zaman 0. sayfa: build() yenilemede (aşağı çekme, invalidate) tekrar çalışınca da baştan başlasın
    final page = await ref.read(alertApiProvider).list(status: status, page: 0, size: _pageSize);
    _nextPage = 1;
    return AlertListState(items: page.items, hasNext: page.hasNext);
  }

  Future<void> loadMore() async {
    final current = state.value;
    // Liste yoksa, devamı yoksa ya da zaten yükleniyorsa hiçbir şey yapma (çift tıklama koruması)
    if (current == null || !current.hasNext || current.isLoadingMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      // status: ilk sayfayla aynı filtre (yoksa "New" listesine diğer durumlar karışır)
      final page = await ref.read(alertApiProvider).list(status: status, page: _nextPage, size: _pageSize);
      if (!ref.mounted) return; // beklerken ekran kapandıysa sonucu bırak

      // Sayfa kayması: yeni alarm geldiyse bir önceki sayfanın son öğesi tekrar gelebilir
      final seenIds = current.items.map((a) => a.id).toSet();
      final newItems = page.items.where((a) => !seenIds.contains(a.id));

      _nextPage++;
      state = AsyncData(current.copyWith(
        items: [...current.items, ...newItems],
        hasNext: page.hasNext,
        isLoadingMore: false,
      ));
    } catch (e) {
      if (!ref.mounted) return;
      state = AsyncData(current.copyWith(isLoadingMore: false, loadMoreError: e));
    }
  }
}
/// Ana ekrandaki seçili filtre (null = All). Detay ekranından dönünce korunur.
final alertFilterProvider = NotifierProvider<AlertFilterNotifier, AlertStatus?>(AlertFilterNotifier.new);

class AlertFilterNotifier extends Notifier<AlertStatus?> {
  @override
  AlertStatus? build() => null;

  void select(AlertStatus? status) => state = status;
}