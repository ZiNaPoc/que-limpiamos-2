import 'api_client.dart';
import '../screens/service_request_data.dart';
import 'package:flutter/foundation.dart';

//GUARDA LA DATA DEL SERVICIO CONTANDO SU ID
class ServicioCatalogo {
  const ServicioCatalogo({
    required this.id,
    required this.nombre,
    required this.descripcion,
    required this.precioBase,
  });

  final int id;
  final String nombre;
  final String descripcion;
  final int precioBase;
}

class Catalogo {
  Catalogo._(this.serviciosDetalle, this.servicios, this.areas, this.extras);

//LISTA COMPLETA DE SERVICIOS
  final List<ServicioCatalogo> serviciosDetalle;

//MAPEA CADA COSA SU ID
  final Map<String, int> servicios;
  final Map<String, int> areas;
  final Map<String, int> extras;

//GUARDA EL CATALOGO EN CACHE PARA NO TENER QUE PEDIRLO EN CADA OCASION
  static Catalogo? _cache;

//OBTIENE EL CATALOGO, PRIMERO INTENTA OBTENERLO DE CACHE, SI NO LO TIENE RECARGA
  static Future<Catalogo> obtener({bool recargar = false}) async {
    if (_cache != null && !recargar) return _cache!;

//OBTIENE LA LISTA DE CATALOGOS DEL BACKEND
    debugPrint('[Catalogo] GET ${ApiClient.baseUrl}/api/cliente/catalogo');
    final d =
        await ApiClient.get('/api/cliente/catalogo') as Map<String, dynamic>;
//EXTRAER LOS SERVICIOS Y ASI
    final crudos = d['servicios'] as List;
    debugPrint('[Catalogo] Respuesta: ${crudos.length} servicio(s), '
        '${(d['areas'] as List).length} área(s), '
        '${(d['extras'] as List).length} extra(s)');
    if (crudos.isNotEmpty) {
      debugPrint('[Catalogo] JSON del 1er servicio: ${crudos.first}');
    }

//CONVIERTE LA DATA Y LO GUARDA EN DICCIONARIO
    Map<String, int> mapa(String clave) => {
          for (final x in d[clave] as List)
            (x as Map<String, dynamic>)['nombre'] as String: x['id'] as int
        };

//GUARDA LOS SERVICIOS YA EN DETALLE
    final detalle = <ServicioCatalogo>[];
    for (final x in crudos) {
      try {
        final m = x as Map<String, dynamic>;
        detalle.add(ServicioCatalogo(
          id: m['id'] as int,
          nombre: m['nombre'] as String,
          descripcion: (m['descripcion'] as String?) ?? '',
          precioBase: ((m['precioBase'] ?? m['precio']) as num?)?.round() ?? 0,
        ));
      } catch (e) {
        debugPrint('[Catalogo] Servicio con formato inesperado, se omite: '
            '$x -> $e');
      }
    }

//GUARDA EN CACHE LOS DETALLES PARA USARLOS SIN RECARGAR
    return _cache =
        Catalogo._(detalle, mapa('servicios'), mapa('areas'), mapa('extras'));
  }

//VERIFICA QUE CADA SERVICIO TENGA SU ID
  int servicioId(String nombre) {
    final id = servicios[nombre];
    if (id == null) {
      throw ApiException('El servicio «$nombre» no está disponible por ahora.');
    }
    return id;
  }
}

//CONSTRUIR EL JSON QUE SE UTILIZARA PARA CALCULAR Y ASI UWU
Future<Map<String, dynamic>> _pedido(ServiceRequestData req) async {
  final cat = await Catalogo.obtener();
  final fecha = req.scheduledAt;
  if (fecha == null) {
    throw ApiException('Falta elegir la fecha y la hora del servicio.');
  }
  //OBTIENE LOS DATOS DE LA PROPIEDAD
  final p = req.property;
  return {
    'servicioId': cat.servicioId(req.serviceTitle),
    'fechaProgramada': fecha.toUtc().toIso8601String(),
    'areaIds': [
      for (final a in req.areas)
        if (cat.areas[a] != null) cat.areas[a]!
    ],
    'extraIds': [
      for (final e in req.extras)
        if (cat.extras[e] != null) cat.extras[e]!
    ],
    if (req.notes.trim().isNotEmpty) 'notas': req.notes.trim(),
    //SI SE SELECCIONA UN INMUEBLE EXISTENTE SE MANDA ESE ID, SI NO SE MANDA TODA LA DATA
    if (p.inmuebleId != null)
      'inmuebleId': p.inmuebleId
    else
      'inmueble': {
        'tipo': p.apiType,
        'direccion': p.address,
        'habitaciones': p.rooms,
        'banos': p.fullBaths,
        'mediosBanos': p.halfBaths,
        'pisos': p.floors,
        if (p.guardarComo != null) 'guardarComo': p.guardarComo,
      },
  };
}

//RECIBE LOS DATOS DEL CALCULO EN BACKEND Y LO NORMALIZA A DART
class Cotizacion {
  Cotizacion.fromJson(Map<String, dynamic> j)
      : total = (j['precio'] as Map<String, dynamic>)['total'] as num,
        base = (j['precio'] as Map<String, dynamic>)['base'] as num,
        extras = (j['precio'] as Map<String, dynamic>)['extras'] as num,
        duracionMin = j['duracionMin'] as int,
        finEstimado = DateTime.parse(j['finEstimado'] as String);

  final num total;
  final num base;
  final num extras;
  final int duracionMin;
  final DateTime finEstimado;
}

//LE ANADE AL ID A LA FOTO PARA QUE SE PUEDAN OBTENER POSTERIORMENTE
class FotoTerminado {
  FotoTerminado.fromJson(Map<String, dynamic> j) : id = j['id'] as int;
  final int id;
}

//CARGA LOS DETALLES DE LA SOLICITUDES, NO LOS EDITA O ALGO, RECIBE DESDE BACK NADA MAS
class DetalleSolicitud {
  DetalleSolicitud.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        estado = j['estado'] as String,
        modo = j['modo'] as String,
        servicio = j['servicio'] as String,
        fechaProgramada = DateTime.parse(j['fechaProgramada'] as String),
        finEstimado = j['finEstimado'] == null
            ? null
            : DateTime.parse(j['finEstimado'] as String),
        direccion = j['direccion'] as String,
        inmuebleNombre =
            (j['inmueble'] as Map<String, dynamic>)['nombre'] as String?,
        precio = j['precio'] as num,
        trabajadorNombre =
            (j['trabajador'] as Map<String, dynamic>?)?['nombre'] as String?,
        invitadoNombre = [
          for (final i in j['invitaciones'] as List)
            if ((i as Map<String, dynamic>)['estado'] == 'PENDIENTE')
              (i['trabajador'] as Map<String, dynamic>)['nombre'] as String
        ].firstOrNull,
        rechazadaPor = (j['invitacionRechazada']
            as Map<String, dynamic>?)?['trabajador'] as String?,
        reporteEnRevision = j['reporteEnRevision'] as bool,
        trabajadorTerminoEn =
            ((j['marcas'] as Map<String, dynamic>)['trabajadorTerminoEn']) ==
                    null
                ? null
                : DateTime.parse((j['marcas']
                    as Map<String, dynamic>)['trabajadorTerminoEn'] as String),
        realizadoVia =
            (j['marcas'] as Map<String, dynamic>)['realizadoVia'] as String?,
        fotos = [
          for (final f in j['fotosTerminado'] as List)
            FotoTerminado.fromJson(f as Map<String, dynamic>)
        ],
        //DEVUELVE LAS ACCIONES QUE SE PUEDEN HACER CON ESTA SOLICITUD
        puedeCancelar =
            (j['acciones'] as Map<String, dynamic>)['puedeCancelar'] as bool,
        motivoNoCancelar = (j['acciones']
            as Map<String, dynamic>)['motivoNoCancelar'] as String?,
        puedeEnviarABolsa = (j['acciones']
            as Map<String, dynamic>)['puedeEnviarABolsa'] as bool,
        puedeInvitarOtro =
            (j['acciones'] as Map<String, dynamic>)['puedeInvitarOtro'] as bool,
        puedeConfirmar =
            (j['acciones'] as Map<String, dynamic>)['puedeConfirmar'] as bool;

  final int id;
  final String estado;
  final String modo;
  final String servicio;
  final DateTime fechaProgramada;
  final DateTime? finEstimado;
  final String direccion;
  final String? inmuebleNombre;
  final num precio;
  final String? trabajadorNombre;
  final String? invitadoNombre;
  final String? rechazadaPor;
  final bool reporteEnRevision;
  final DateTime? trabajadorTerminoEn;
  final String? realizadoVia;
  final List<FotoTerminado> fotos;
  final bool puedeCancelar;
  final String? motivoNoCancelar;
  final bool puedeEnviarABolsa;
  final bool puedeInvitarOtro;
  final bool puedeConfirmar;

//DETERMINA SI ESTA ACTIVA SEGUN EL ESTADO
  bool get activa =>
      const ['PENDIENTE', 'CONFIRMADO', 'EN_PROCESO'].contains(estado);
}

//RUTAS DE LAS PETICIONES
class CicloApi {
  CicloApi._();

//DEVUELVE EL PRECIO CALCULADO SEGUN LA DATA ENVIADA
  static Future<Cotizacion> cotizar(ServiceRequestData req) async {
    final d =
        await ApiClient.post('/api/cliente/cotizaciones', await _pedido(req))
            as Map<String, dynamic>;
    return Cotizacion.fromJson(d['cotizacion'] as Map<String, dynamic>);
  }

//CREA UNA SOLICITUD
  static Future<int> crear(ServiceRequestData req) async {
    final cuerpo = await _pedido(req);

    if (req.collaboratorId != null) {
      cuerpo['trabajadorId'] = req.collaboratorId;
    }

    final d = await ApiClient.postMultipart(
      '/api/cliente/solicitudes',
      cuerpo,
      req.photoPaths,
    ) as Map<String, dynamic>;

    return (d['solicitud'] as Map<String, dynamic>)['id'] as int;
  }

//DEVUELVE LA INFO DE LA SOLICITUD
  static Future<DetalleSolicitud> detalle(int id) async {
    final d = await ApiClient.get('/api/cliente/solicitudes/$id')
        as Map<String, dynamic>;
    return DetalleSolicitud.fromJson(d['solicitud'] as Map<String, dynamic>);
  }

//ENVIA UNA SOLICITUD EXISTENTE A LA BOLSA
  static Future<void> enviarABolsa(int id) =>
      ApiClient.post('/api/cliente/solicitudes/$id/bolsa');

//ENVIA LA SOLICITUD A UN TRABAJADOR DETERMINADO
  static Future<void> invitar(int id, int trabajadorId) => ApiClient.post(
      '/api/cliente/solicitudes/$id/invitaciones',
      {'trabajadorId': trabajadorId});

//CANCELA LA SOLICITUD
  static Future<void> cancelar(int id, {String? motivo}) => ApiClient.post(
      '/api/cliente/solicitudes/$id/cancelar',
      {if (motivo != null && motivo.isNotEmpty) 'motivo': motivo});

//INDICA SI SE PUEDE CONFIRMAR LA SOLICITUD
  static Future<void> confirmar(int id) =>
      ApiClient.post('/api/cliente/solicitudes/$id/confirmar');

//ES PARA LA URL DE LAS FOTOS PERO NO SE USA DE MIENTRAS
  static Future<String> urlFoto(int id, int fotoId) async {
    final d =
        await ApiClient.get('/api/cliente/solicitudes/$id/evidencias/$fotoId')
            as Map<String, dynamic>;
    return '${ApiClient.baseUrl}${d['url']}';
  }
}

class Inmueble {
  Inmueble.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        nombre = j['nombre'] as String,
        tipo = j['tipo'] as String,
        direccion = j['direccion'] as String,
        habitaciones = j['habitaciones'] as int,
        banos = j['banos'] as int,
        mediosBanos = j['mediosBanos'] as int,
        pisos = j['pisos'] as int;

  final int id;
  final String nombre;
  final String tipo;
  final String direccion;
  final int habitaciones;
  final int banos;
  final int mediosBanos;
  final int pisos;

//TRANSFORMA LOS TIPOS PARA QUE SEAN MAS AMIGABLES
  String get tipoApp => switch (tipo) {
        'OFICINA' => 'Oficina',
        'DEPARTAMENTO' => 'Departamento',
        _ => 'Casa'
      };

//GENERA EL RESUMEN DEL INMUEBLE ASI COMO ANADE EL PRURAL XD
  String get resumen =>
      '$tipoApp · $habitaciones hab. · $banos baño${banos == 1 ? '' : 's'}${mediosBanos > 0 ? ' · $mediosBanos medio${mediosBanos == 1 ? '' : 's'}' : ''} · $pisos nivel${pisos == 1 ? '' : 'es'}';
}

//API PERO DE LOS INMUEBLES XDDDDD
class InmueblesApi {
  InmueblesApi._();

//LEER TODOS
  static Future<List<Inmueble>> listar() async {
    final d =
        await ApiClient.get('/api/cliente/inmuebles') as Map<String, dynamic>;
    return [
      for (final i in d['inmuebles'] as List)
        Inmueble.fromJson(i as Map<String, dynamic>)
    ];
  }

//DEFINE EL CUERPO DEL INMUEBLE PARA LLENARLO U OBTENERLO
  static Map<String, dynamic> _cuerpo(String nombre, PropertyData p) => {
        'nombre': nombre,
        'tipo': p.apiType,
        'direccion': p.address,
        'habitaciones': p.rooms,
        'banos': p.fullBaths,
        'mediosBanos': p.halfBaths,
        'pisos': p.floors,
      };

  static Future<Inmueble> crear(String nombre, PropertyData p) async {
    final d = await ApiClient.post('/api/cliente/inmuebles', _cuerpo(nombre, p))
        as Map<String, dynamic>;
    return Inmueble.fromJson(d['inmueble'] as Map<String, dynamic>);
  }

  static Future<Inmueble> editar(int id, String nombre, PropertyData p) async {
    final d =
        await ApiClient.patch('/api/cliente/inmuebles/$id', _cuerpo(nombre, p))
            as Map<String, dynamic>;
    return Inmueble.fromJson(d['inmueble'] as Map<String, dynamic>);
  }

  static Future<void> eliminar(int id) =>
      ApiClient.delete('/api/cliente/inmuebles/$id');
}

//CONVIERTE EL JSON OBTENIDO DE UNA NOTIFICACION
class Notificacion {
  Notificacion.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        solicitudId = j['solicitudId'] as int?,
        tipo = j['tipo'] as String,
        titulo = j['titulo'] as String,
        mensaje = j['mensaje'] as String,
        leida = j['leida'] as bool,
        fecha = DateTime.parse(j['fecha'] as String);

  final int id;
  final int? solicitudId;
  final String tipo;
  final String titulo;
  final String mensaje;
  final bool leida;
  final DateTime fecha;
}

class NotificacionesApi {
  NotificacionesApi._();

  static Future<(int, List<Notificacion>)> listar() async {
    final d = await ApiClient.get('/api/cliente/notificaciones')
        as Map<String, dynamic>;
    return (
      //PARA EL CONTADOR DE NOTIFICACIONES PENDIENTES
      d['noLeidas'] as int,
      [
        for (final n in d['notificaciones'] as List)
          Notificacion.fromJson(n as Map<String, dynamic>)
      ]
    );
  }

  static Future<void> marcarLeida(int id) =>
      ApiClient.post('/api/cliente/notificaciones/$id/leida');

  static Future<void> marcarTodas() =>
      ApiClient.post('/api/cliente/notificaciones/leidas');
}

//POSIBLES ERRORES DEL CICLO DE SOLICITUDES
String mensajeDelCiclo(Object e) {
  if (e is ApiException) {
    return switch (e.codigo) {
      'IDENTIDAD_NO_VERIFICADA' =>
        'Para enviar una solicitud necesitas tener tu identidad (INE) aprobada.',
      'CANCELACION_NO_DISPONIBLE' => e.message,
      _ => e.message,
    };
  }
  return 'No se pudo completar la operación. Intenta de nuevo.';
}
