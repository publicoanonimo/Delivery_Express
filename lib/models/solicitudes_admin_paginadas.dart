import 'solicitud_model.dart';

class SolicitudesAdminPaginadas {
  final List<SolicitudModel> solicitudes;
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;
  final bool hasNextPage;

  const SolicitudesAdminPaginadas({
    required this.solicitudes,
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
    required this.hasNextPage,
  });

  factory SolicitudesAdminPaginadas.fromJson(dynamic payload) {
    final Map<String, dynamic> root = payload is Map
        ? Map<String, dynamic>.from(payload)
        : <String, dynamic>{};
    final pagination = _findPagination(root);
    final rawItems =
        pagination['data'] ??
        pagination['items'] ??
        root['data'] ??
        root['items'] ??
        const [];
    final items = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map(
                (item) =>
                    SolicitudModel.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList()
        : <SolicitudModel>[];

    final currentPage = _intValue(
      pagination['current_page'] ?? root['page'],
      1,
    );
    final lastPage = _intValue(pagination['last_page'] ?? root['last_page'], 1);
    return SolicitudesAdminPaginadas(
      solicitudes: items,
      currentPage: currentPage,
      lastPage: lastPage,
      perPage: _intValue(
        pagination['per_page'] ?? root['per_page'],
        items.length,
      ),
      total: _intValue(pagination['total'] ?? root['total'], items.length),
      hasNextPage:
          pagination['next_page_url'] != null ||
          pagination['next'] != null ||
          currentPage < lastPage,
    );
  }

  static Map<String, dynamic> _findPagination(Map<String, dynamic> root) {
    for (final key in const ['solicitudes', 'paquetes', 'data', 'result']) {
      final value = root[key];
      if (value is Map) return Map<String, dynamic>.from(value);
    }
    return root;
  }

  static int _intValue(dynamic value, int fallback) =>
      int.tryParse(value?.toString() ?? '') ?? fallback;
}
