/// Mirrors Lucid's paginator: { "meta": { total, currentPage, lastPage, ... }, "data": [...] }
class PagedResult<T> {
  const PagedResult({
    required this.items,
    required this.total,
    required this.currentPage,
    required this.lastPage,
  });

  final List<T> items;
  final int total;
  final int currentPage;
  final int lastPage;

  bool get hasMore => currentPage < lastPage;

  factory PagedResult.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    final meta = json['meta'] as Map<String, dynamic>? ?? const {};
    final data = json['data'] as List<dynamic>? ?? const [];
    return PagedResult(
      items: data.cast<Map<String, dynamic>>().map(fromJson).toList(),
      total: (meta['total'] as num?)?.toInt() ?? data.length,
      currentPage: (meta['currentPage'] as num?)?.toInt() ?? 1,
      lastPage: (meta['lastPage'] as num?)?.toInt() ?? 1,
    );
  }
}
