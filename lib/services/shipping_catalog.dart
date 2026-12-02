class ShippingCatalog {
  static const avisoPesoExtra =
      'Importante: Si el peso del paquete supera los 3 kg, se le cobrarán 10 Bs por cada kilo extra o fracción.';

  static const recargoPagoDestino = 2.50;

  static num totalCotizado(num tarifaBase, {required bool pagoDestinatario}) {
    if (!pagoDestinatario) return tarifaBase;
    final centavosBase = (tarifaBase * 100).round();
    final centavosRecargo = (recargoPagoDestino * 100).round();
    return (centavosBase + centavosRecargo) / 100;
  }

  static String nombreVisible(String departamento) =>
      switch (_normalizeDepartment(departamento)) {
        'chuquisaca' => 'Sucre',
        'beni' => 'Trinidad',
        'pando' => 'Cobija',
        _ => departamento,
      };

  static String formatearImporte(num monto) =>
      monto.toStringAsFixed(monto % 1 == 0 ? 0 : 2);

  // TrackingBO usa catálogos independientes para origen y destino.
  static const Map<String, int> _originIds = {
    'la paz': 4,
    'santa cruz': 5,
    'pando': 6,
    'beni': 7,
    'tarija': 8,
    'chuquisaca': 9,
    'oruro': 10,
    'cochabamba': 11,
    'potosi': 12,
  };

  static int? originIdFor(String? department) =>
      _originIds[_normalizeDepartment(department)];

  static const Map<String, int> destinationIds = {
    'la paz': 1,
    'santa cruz': 2,
    'pando': 3,
    'beni': 4,
    'tarija': 5,
    'chuquisaca': 6,
    'oruro': 7,
    'cochabamba': 8,
    'potosi': 9,
  };

  static const int puertaAVentanilla = 1;
  static const int puertaAPuerta = 2;
  static const int ventanillaAVentanilla = 10;

  static int? destinationIdFor(String? department) {
    final normalized = _normalizeDepartment(department);
    return destinationIds[normalized];
  }

  static String _normalizeDepartment(String? department) {
    return (department ?? '')
        .trim()
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('ñ', 'n');
  }
}
