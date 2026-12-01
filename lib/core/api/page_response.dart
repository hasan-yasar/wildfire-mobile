/// Backend'deki `PageResponse<T>` record'unun karşılığı.
/// T: listedeki öğenin türü (bugün Alert, ileride başka bir şey).
class PageResponse<T> {
  const PageResponse({
    required this.items,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.hasNext,
  });

  final List<T> items;
  final int page;
  final int size;
  final int totalElements;
  final bool hasNext; // "daha fazla yükle" bunu kullanacak

  /// itemFromJson: her öğeyi nasıl çevireceğimizi dışarıdan alıyoruz (örn. Alert.fromJson)
  factory PageResponse.fromJson(
      Map<String, dynamic> json,
      T Function(Map<String, dynamic>) itemFromJson,
      ) {
    return PageResponse(
      items: (json['items'] as List)
          .map((e) => itemFromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      page: json['page'] as int,
      size: json['size'] as int,
      totalElements: json['totalElements'] as int,
      hasNext: json['hasNext'] as bool,
    );
  }
}