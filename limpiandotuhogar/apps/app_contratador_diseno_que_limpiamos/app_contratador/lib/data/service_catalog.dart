import 'package:flutter/foundation.dart';

import '../services/ciclo_api.dart';

class CleaningService {
  const CleaningService({
    required this.title,
    required this.description,
    required this.basePrice,
    required this.image,
  });

  final String title;
  final String description;
  final int basePrice;
  final String image;

  String get price => 'Desde ${money(basePrice)}';
}

class ServiceCatalog {
  ServiceCatalog._();

  static const String _img = 'assets/images/spaces';
  static const String _imagenPorDefecto = '$_img/sala.jpg';

  static const List<CleaningService> _locales = [
    CleaningService(
      title: 'Limpieza regular',
      description:
          'Limpieza de mantenimiento que incluye barrer, trapear y aspirar.',
      basePrice: 400,
      image: '$_img/sala.jpg',
    ),
    CleaningService(
      title: 'Limpieza profunda',
      description:
          'Limpieza detallada de todas las áreas del espacio, incluyendo zonas de difícil acceso.',
      basePrice: 600,
      image: '$_img/cocina.jpg',
    ),
    CleaningService(
      title: 'Limpieza post-obra',
      description: 'Limpieza después de una remodelación o construcción.',
      basePrice: 650,
      image: '$_img/obra.jpg',
    ),
  ];

  static List<CleaningService> services = _locales;

  static String _imagen(String title, String? url) {
    if (url != null && url.trim().isNotEmpty) return url;
    for (final s in _locales) {
      if (_normalize(s.title) == _normalize(title)) return s.image;
    }
    return _imagenPorDefecto;
  }

  static CleaningService desdeApi({
    required String title,
    required String description,
    required int basePrice,
    String? imageUrl,
  }) =>
      CleaningService(
        title: title,
        description: description,
        basePrice: basePrice,
        image: _imagen(title, imageUrl),
      );

  static List<CleaningService> _mapear(Catalogo cat) {
    final lista = <CleaningService>[];
    for (final s in cat.serviciosDetalle) {
      try {
        if (s.precioBase == 0) {
          debugPrint('[ServiceCatalog]  "${s.nombre}" llegó con precio 0: ');
        }
        if (s.descripcion.isEmpty) {
          debugPrint(
              '[ServiceCatalog]  "${s.nombre}" llegó sin descripción.');
        }
        lista.add(desdeApi(
          title: s.nombre,
          description: s.descripcion,
          basePrice: s.precioBase,
        ));
      } catch (e) {
        debugPrint('[ServiceCatalog]  No se pudo convertir "${s.nombre}": $e');
      }
    }
    return lista;
  }

  static Future<List<CleaningService>> cargar() async {
    debugPrint('[ServiceCatalog] Cargando catálogo del backend…');
    try {
      final cat = await Catalogo.obtener(recargar: true);
      debugPrint('[ServiceCatalog] Backend devolvió '
          '${cat.serviciosDetalle.length} servicio(s): '
          '${cat.serviciosDetalle.map((s) => s.nombre).join(', ')}');
      services = _mapear(cat);
      debugPrint(
          '[ServiceCatalog] Servicios en pantalla: ${services.length}');
      return services;
    } catch (e, st) {
      debugPrint('[ServiceCatalog] Falló la carga: $e\n$st');
      rethrow;
    }
  }

  static List<CleaningService> get popular {
    const orden = [
      'Limpieza profunda',
      'Limpieza regular',
      'Limpieza post-obra',
    ];
    final primeros = <CleaningService>[];
    for (final t in orden) {
      for (final s in services) {
        if (_normalize(s.title) == _normalize(t)) primeros.add(s);
      }
    }
    final resto = services.where((s) => !primeros.contains(s));
    return [...primeros, ...resto];
  }

  static List<CleaningService> search(String query) {
    final q = _normalize(query.trim());
    if (q.isEmpty) return const [];
    return services
        .where((s) =>
            _normalize(s.title).contains(q) ||
            _normalize(s.description).contains(q))
        .toList();
  }

  static String _normalize(String s) {
    const from = 'áéíóúüñÁÉÍÓÚÜÑ';
    const to = 'aeiouunAEIOUUN';
    final b = StringBuffer();
    for (final ch in s.split('')) {
      final i = from.indexOf(ch);
      b.write(i == -1 ? ch : to[i]);
    }
    return b.toString().toLowerCase();
  }
}

String money(int amount) {
  final digits = amount.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final fromEnd = digits.length - i;
    b.write(digits[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) b.write(',');
  }
  return '${amount < 0 ? '-' : ''}\$$b';
}