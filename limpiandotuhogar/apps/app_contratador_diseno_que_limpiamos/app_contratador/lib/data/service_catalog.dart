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

//SOLAMENTE PARA QUE SEA MAS VISUAL ES ESTO XD
  String get price => 'Desde ${money(basePrice)}';
}

class ServiceCatalog {
//CONSTRUCTOR PRIVADO DE LA CLASE
  ServiceCatalog._();

//CARGA LA IMAGEN, EN CASO DE QUE NO HAYA PONE EL PLACEHOLDER SALA
  static const String _img = 'assets/images/spaces';
  static const String _imagenPorDefecto = '$_img/sala.jpg';

//TENEMOS UN CATALOGO LOCAL EN CASO DE QUE NO SE CARGUEN DESDE LA DB (POR SI ESTA APAGADO RENDER EN LO QUE PRENDE O ASI)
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

//CUANDO NO SE CARGUE EL BACK SE LLENARA CON ESTO LA LISTA DE SERVICIOS
  static List<CleaningService> services = _locales;

//DETERMINA QUE IMAGEN UTILIZAR PARA CADA SERVICIO
//IMAGEN DE DB -> IMAGEN LOCAL -> PLACEHOLDER
  static String _imagen(String title, String? url) {
    if (url != null && url.trim().isNotEmpty) return url;
    for (final s in _locales) {
      if (_normalize(s.title) == _normalize(title)) return s.image;
    }
    return _imagenPorDefecto;
  }

//CONVIERTE LO RECIBIDO DE LA API EN UN SERVICIO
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
    //RECORRE TODOS LOS SERVICIOS QUE LLEGARON DESDE LA API
    final lista = <CleaningService>[];
    for (final s in cat.serviciosDetalle) {
      try {
        //ANALIZA DATOS SUSSY ASI COMO UNO GRATIS
        if (s.precioBase == 0) {
          debugPrint('[ServiceCatalog]  "${s.nombre}" llegó con precio 0: ');
        }
        //O QUE NO INDIQUE QUE SE HARA
        if (s.descripcion.isEmpty) {
          debugPrint('[ServiceCatalog]  "${s.nombre}" llegó sin descripción.');
        }
        //TRANSFORMA CADA SERVICIO
        lista.add(desdeApi(
          title: s.nombre,
          description: s.descripcion,
          basePrice: s.precioBase,
        ));
        //MANEJA ERRORES DE CADA UNO DE LOS SERVICIOS
      } catch (e) {
        debugPrint('[ServiceCatalog]  No se pudo convertir "${s.nombre}": $e');
      }
    }
    return lista;
  }

  static Future<List<CleaningService>> cargar() async {
    debugPrint('[ServiceCatalog] Cargando catálogo del backend…');
    try {
      //INTENTA PRIMERAMENTE UTILIZAR INFORMACION YA ALMACENADA
      final cat = await Catalogo.obtener(recargar: true);
      debugPrint('[ServiceCatalog] Backend devolvió '
          '${cat.serviciosDetalle.length} servicio(s): '
          '${cat.serviciosDetalle.map((s) => s.nombre).join(', ')}');
          //ACTUALIZA LA LISTA CON LOS DATOS OBTENIDOS DEL SERVER
      services = _mapear(cat);
      debugPrint('[ServiceCatalog] Servicios en pantalla: ${services.length}');
      return services;
    } catch (e, st) {
      debugPrint('[ServiceCatalog] Falló la carga: $e\n$st');
      rethrow;
    }
  }

//DEFINE DE MIENTRAS LOS SERVICIOS CON UN ORDEN PREDETERMINADO PERO SE CAMBIARA A FUTURO
//CONFIEN CHAT
  static List<CleaningService> get popular {
    const orden = [
      'Limpieza profunda',
      'Limpieza regular',
      'Limpieza post-obra',
    ];
    final primeros = <CleaningService>[];
    for (final t in orden) {
      for (final s in services) {
        //AGREGA LOS DE LA LISTA A PRIMEROS
        if (_normalize(s.title) == _normalize(t)) primeros.add(s);
      }
    }
    //EL RESTO LOS AGREGA DESPUES DE ESTOS MISMOS
    final resto = services.where((s) => !primeros.contains(s));
    return [...primeros, ...resto];
  }

//BUSCADOR DE SERVICIOS
  static List<CleaningService> search(String query) {
    final q = _normalize(query.trim());
    if (q.isEmpty) return const [];
    return services
        .where((s) =>
        //BUSCA SI INCLUYE LO BUSCADO DENTRO DEL TITULO O SU DESCRIPCION  
            _normalize(s.title).contains(q) ||
            _normalize(s.description).contains(q))
        .toList();
  }

//METODO DE PURA NORMALIZACION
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

//SIMPLEMENTE CONVIERTE EL NUMERO EN UN TEXTO CON FORMATO DE PRECIO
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
