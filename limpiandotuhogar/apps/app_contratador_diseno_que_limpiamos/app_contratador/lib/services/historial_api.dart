import 'api_client.dart';
import 'resenas_reportes_api.dart';

// REPRESENTA LA RESEÑA QUE EL CLIENTE REALIZÓ SOBRE UN SERVICIO.
class MiResena {
  // CONVIERTE LA INFORMACIÓN JSON RECIBIDA DEL BACKEND EN UN OBJETO
  MiResena.fromJson(Map<String, dynamic> j)
      : puntuacion = j['puntuacion'] as int,
        comentario = j['comentario'] as String?,
        fecha = DateTime.parse(j['fecha'] as String),
        eliminadaPorModeracion = j['eliminadaPorModeracion'] as bool;

  final int puntuacion;
  final String? comentario;
  final DateTime fecha;
  final bool eliminadaPorModeracion;
}

// REPRESENTA UNA SOLICITUD DE SERVICIO PERTENECIENTE AL CLIENTE ASI COMO LAS ACCIONES QUE PUEDE HACER CLIENTE
class SolicitudCliente {
  // CONSTRUYE UNA SOLICITUD A PARTIR DE LA RESPUESTA JSON DEL BACKEND, SE COMPRUEBA EXISTENCIA DE LOS DATOS OPCIONALES
  SolicitudCliente.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        estado = j['estado'] as String,
        fechaProgramada = DateTime.parse(j['fechaProgramada'] as String),
        realizadoEn = j['realizadoEn'] == null
            ? null
            : DateTime.parse(j['realizadoEn'] as String),
        servicio = j['servicio'] as String,
        direccion = j['direccion'] as String,
        trabajadorId =
            (j['trabajador'] as Map<String, dynamic>?)?['id'] as int?,
        trabajadorNombre =
            (j['trabajador'] as Map<String, dynamic>?)?['nombre'] as String?,
        miResena = j['miResena'] == null
            ? null
            : MiResena.fromJson(j['miResena'] as Map<String, dynamic>),
        calificarHasta = j['calificarHasta'] == null
            ? null
            : DateTime.parse(j['calificarHasta'] as String),
        puedeCalificar = j['puedeCalificar'] as bool,
        puedeReportar = j['puedeReportar'] as bool;

  final int id;
  final String estado;
  final DateTime fechaProgramada;
  final DateTime? realizadoEn;
  final String servicio;
  final String direccion;
  final int? trabajadorId;
  final String? trabajadorNombre;
  final MiResena? miResena;
  final DateTime? calificarHasta;

//INDICA SI USER PUEDE CALIFICAR/REPORTAR O NO
  final bool puedeCalificar;
  final bool puedeReportar;

//COMPRUEBA FINALIZACION DE LA SOLICITUD
  bool get finalizada => estado == 'REALIZADO';

//IDENTIFICA COMO SIGUE SI NO SE HA TERMINADO
  bool get activa =>
      const ['PENDIENTE', 'CONFIRMADO', 'EN_PROCESO'].contains(estado);
}

//REPRESENTA A UN TRABAJADOR SELECCIONABLE Y DEVUELVE SU DATA
class TrabajadorSeleccionable {
  TrabajadorSeleccionable.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        nombre = j['nombre'] as String,
        fotoUrl = j['fotoUrl'] as String?,
        especialidades = [
          for (final e in j['especialidades'] as List) e as String
        ],
        reputacion =
            Reputacion.fromJson(j['reputacion'] as Map<String, dynamic>);

  final int id;
  final String nombre;
  final String? fotoUrl;
  final List<String> especialidades;
  final Reputacion reputacion;

//URL COMPLETA DE LA FOTO, NULL SI NO TIENE
  String? get fotoCompleta {
    final f = fotoUrl;
    if (f == null || f.trim().isEmpty) return null;
    return f.startsWith('http') ? f : '${ApiClient.baseUrl}$f';
  }
}

//RUTAS DEL HISTORIAL TRABAJADORES Y NO RECUERDO QUE MAS
class HistorialApi {
  HistorialApi._();

//OBTIENE TODAS LAS SOLICITUDES DEL CLIENTE
  static Future<List<SolicitudCliente>> misSolicitudes() async {
    final data =
        await ApiClient.get('/api/cliente/solicitudes') as Map<String, dynamic>;

    return [
      for (final s in data['solicitudes'] as List)
        SolicitudCliente.fromJson(s as Map<String, dynamic>)
    ];
  }

//PERMITE VER LOS TRABAJADORES SELECCIONABLES SEGUN LA FECHA Y SUS TIPOS DE SERVICIOS
  static Future<List<TrabajadorSeleccionable>> trabajadores({
    int? servicioId,
    DateTime? fecha,
  }) async {
    final q = [
      if (servicioId != null) 'servicioId=$servicioId',
      if (fecha != null)
        'fecha=${Uri.encodeQueryComponent(fecha.toUtc().toIso8601String())}'
    ];

//AGREGA LOS FILTROS A LA RUTA EN CASO DE NO HABER USA LA DEFAULT
    final ruta = q.isEmpty
        ? '/api/cliente/trabajadores'
        : '/api/cliente/trabajadores?${q.join('&')}';

    final data = await ApiClient.get(ruta) as Map<String, dynamic>;

//CONVIERTE LOS TRABAJADORES EN OBJETOS
//SUENA BIEN CULERO ESO SI O NO?
    return [
      for (final t in data['trabajadores'] as List)
        TrabajadorSeleccionable.fromJson(t as Map<String, dynamic>)
    ];
  }
}

//HACE BONITO PARA INTERFAZ
String etiquetaDeEstado(String estado) => switch (estado) {
      'PENDIENTE' => 'Pendiente',
      'CONFIRMADO' => 'Confirmada',
      'EN_PROCESO' => 'En proceso',
      'REALIZADO' => 'Finalizada',
      'CANCELADO' => 'Cancelada',
      'RECHAZADO' => 'Rechazada',
      //EN CASO DE SER NO ESPECIFICADO
      _ => estado,
    };

const Map<String, String> kTiposDeReporte = {
  'NO_SE_PUDO_COMPLETAR': 'No se pudo completar',
  'INASISTENCIA': 'Inasistencia',
  'PROBLEMA_UBICACION': 'Problema con la ubicación',
  'UBICACION_FALSA': 'Ubicación falsa',
  'OTRO': 'Otro',
};

const Map<String, String> kEstadosDeReporte = {
  'ABIERTO': 'Abierto',
  'EN_REVISION': 'En revisión',
  'RESUELTO': 'Resuelto',
};

//CONVIERTE LA FECHA Y TOdO ESO AL LOCAL DE LA PERSONA
String fechaCorta(DateTime d) {
  final l = d.toLocal();

  // AGREGA UN CERO A LA IZQUIERDA CUANDO EL NÚMERO TIENE UN SOLO DÍGITO.
  String dos(int n) => n.toString().padLeft(2, '0');

  return '${dos(l.day)}/${dos(l.month)}/${l.year} ${dos(l.hour)}:${dos(l.minute)}';
}

// CONTIENE LOS NOMBRES DE LOS MESES EN ESPAÑOL.
const List<String> kMeses = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre'
];
