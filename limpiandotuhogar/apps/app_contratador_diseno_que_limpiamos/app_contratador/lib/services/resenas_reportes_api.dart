import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_client.dart';

class ResenaPublica {
  ResenaPublica.fromJson(Map<String, dynamic> j)
      : puntuacion = j['puntuacion'] as int,
        comentario = j['comentario'] as String?,
        mes = j['mes'] as int,
        anio = j['anio'] as int;

  final int puntuacion;
  final String? comentario;
  final int mes;
  final int anio;
}

//REPRESENTA EL PROMEDIO DE UN TRABAJADOR, SI NO TIENE RESENAS PUEDE SER NULO UWU
class Reputacion {
  Reputacion.fromJson(Map<String, dynamic> j)
      : promedio = (j['promedio'] as num?)?.toDouble(),
        cantidad = j['cantidad'] as int;
  final double? promedio;
  final int cantidad;
}

class ResenaPropia {
  ResenaPropia.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        solicitudId = j['solicitudId'] as int,
        puntuacion = j['puntuacion'] as int,
        comentario = j['comentario'] as String?,
        fecha = DateTime.parse(j['fecha'] as String),
        editadaPorModeracion = j['editadaPorModeracion'] as bool,
        eliminadaPorModeracion = j['eliminadaPorModeracion'] as bool;

  final int id;
  final int solicitudId;
  final int puntuacion;
  final String? comentario;
  final DateTime fecha;

//INDICA SI FUE EDITADA O ELIMINADA POR ADMIN
//PODEMOS HACER ESO PQ LUEGO LA GENTE TROLLEA Y NO SE VALE XD
  final bool editadaPorModeracion;
  final bool eliminadaPorModeracion;
}

//REPORTE REALIZADO POR CLIENTE
class ReportePropio {
  ReportePropio.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        solicitudId = j['solicitudId'] as int,
        tipo = j['tipo'] as String,
        descripcion = j['descripcion'] as String?,
        estado = j['estado'] as String,
        fecha = DateTime.parse(j['fecha'] as String),
        eliminadoPorModeracion = j['eliminadoPorModeracion'] as bool,
        evidenciaIds = [
          for (final e in (j['evidencias'] as List))
            (e as Map<String, dynamic>)['id'] as int,
        ];

  final int id;
  final int solicitudId;
  final String tipo;
  final String? descripcion;
  final String estado;
  final DateTime fecha;
  final bool eliminadoPorModeracion;
  final List<int> evidenciaIds;
}

//DEFINE COMO SE VERA UNA FOTO
typedef FotoDeReporte = ({String nombre, List<int> bytes});

class ResenasApi {
  ResenasApi._();

//MAXIMO DE CARACTERES EN EL COMENTARIO
  static const int maxComentario = 500;

//ENVIA LA CALIFICACION DEL TRABAJADOR
  static Future<ResenaPropia> calificarTrabajador(
    int solicitudId, {
    required int puntuacion,
    String? comentario,
  }) async {
    final data = await ApiClient.post(
      '/api/cliente/solicitudes/$solicitudId/resena',
      {
        'puntuacion': puntuacion,
        if (comentario != null && comentario.trim().isNotEmpty)
          'comentario': comentario.trim(),
      },
    );

    return ResenaPropia.fromJson(
      (data as Map<String, dynamic>)['resena'] as Map<String, dynamic>,
    );
  }

//OBTIENE TODAS LAS RESENAS HECHAS POR EL CLIENTE
  static Future<List<ResenaPropia>> misResenas() async {
    final data =
        await ApiClient.get('/api/cliente/resenas') as Map<String, dynamic>;

    return [
      for (final r in data['resenas'] as List)
        ResenaPropia.fromJson(r as Map<String, dynamic>)
    ];
  }

//DEVUELVE LAS RESENAS DE UN TRABAJADOR, TODAS  Y EL PROMEDIO DE LAS MISMAS
  static Future<({Reputacion reputacion, List<ResenaPublica> resenas})>
      resenasDeTrabajador(int trabajadorId) async {
    final data = await ApiClient.get(
      '/api/cliente/trabajadores/$trabajadorId/resenas',
    ) as Map<String, dynamic>;

    return (
      reputacion:
          Reputacion.fromJson(data['reputacion'] as Map<String, dynamic>),
      resenas: [
        for (final r in data['resenas'] as List)
          ResenaPublica.fromJson(r as Map<String, dynamic>)
      ],
    );
  }

//DEVUELVE LA LISTA DE VARIOS TRABAJADORES MAPEADOS CON SU CALIFICACION
  static Future<Map<int, Reputacion>> reputacionesDeTrabajadores(
      List<int> ids) async {
    if (ids.isEmpty) return {};

    //ENVIA LOS IDENTIFICADORES SEPARADOS POR COMAS
    final data = await ApiClient.get(
      '/api/cliente/trabajadores/reputacion?ids=${ids.join(',')}',
    ) as Map<String, dynamic>;

    final mapa = data['reputaciones'] as Map<String, dynamic>;

    return {
      for (final e in mapa.entries)
        int.parse(e.key): Reputacion.fromJson(e.value as Map<String, dynamic>)
    };
  }
}

class ReportesApi {
  ReportesApi._();

  // ESTABLECE LOS LIMITES DE ARCHIVOS QUE PUEDE CONTENER UN REPORTE
  static const int maxFotos = 5;
  static const int maxBytesPorFoto = 8000000;
  static const int maxBytesTotales = 16000000;

//CREA UN REPORTE DE UNA SOLICITUD Y VERIFICA QUE SIGAMOS LAS REGLAS DE ARRIBA, IMAGENES ES OPCIONAL
  static Future<ReportePropio> reportar(
    int solicitudId, {
    String? tipo,
    String? descripcion,
    List<FotoDeReporte> fotos = const [],
  }) async {
    // EVITA QUE EL REPORTE CONTENGA MAS FOTOGRAFIAS DE LAS PERMITIDAS
    if (fotos.length > maxFotos) {
      throw ApiException(
        'Un reporte admite como máximo $maxFotos fotografías.',
      );
    }

    // CALCULA EL TAMANO TOTAL DE LAS FOTOGRAFIAS SUMANDO SUS BYTES
    final total = fotos.fold<int>(0, (s, f) => s + f.bytes.length);

    // COMPRUEBA QUE NINGUNA FOTOGRAFIA SUPERE EL LIMITE INDIVIDUAL
    if (fotos.any((f) => f.bytes.length > maxBytesPorFoto)) {
      throw ApiException('Cada fotografía puede pesar como máximo 8 MB.');
    }

    // COMPRUEBA QUE LA SUMA DE TODAS LAS FOTOGRAFIAS NO SUPERE EL LIMITE TOTAL
    if (total > maxBytesTotales) {
      throw ApiException('Las fotografías pueden sumar como máximo 16 MB.');
    }

//CREA UNA PUTICION 'DIVIDIDA' PARA MANDAR SEPARADO LOS DATOS Y LAS FOTOS EN UNA MISMA SOLI
    final request = http.MultipartRequest(
      'POST',
      Uri.parse(
        '${ApiClient.baseUrl}/api/cliente/solicitudes/$solicitudId/reportes',
      ),
    );

    // AGREGA EL TOKEN DE AUTENTICACION SI EXISTE UNA SESION INICIADA
    request.headers['Authorization'] = 'Bearer ${ApiClient.token}';
    if (ApiClient.token == null) {
      request.headers.remove('Authorization');
    }

    // AGREGA EL TIPO DE REPORTE
    if (tipo != null) request.fields['tipo'] = tipo;

//AGREGA LA DESCRIPCION SI EXISTE
    if (descripcion != null && descripcion.trim().isNotEmpty) {
      request.fields['descripcion'] = descripcion.trim();
    }

//AGREGA LAS FOTOS AL ARCHIVO CON SU NOMBRE NORMAL
    for (final f in fotos) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'fotos',
          f.bytes,
          filename: f.nombre,
        ),
      );
    }

    final data = await _enviar(request);
    return ReportePropio.fromJson(
      (data as Map<String, dynamic>)['reporte'] as Map<String, dynamic>,
    );
  }

  // OBTIENE TODOS LOS REPORTES REALIZADOS POR EL CLIENTE
  static Future<List<ReportePropio>> misReportes() async {
    final data =
        await ApiClient.get('/api/cliente/reportes') as Map<String, dynamic>;

    return [
      for (final r in data['reportes'] as List)
        ReportePropio.fromJson(r as Map<String, dynamic>)
    ];
  }

// CONSULTA LOS DETALLES DE UN REPORTE ESPECIFICO
  static Future<ReportePropio> miReporte(int id) async {
    final data = await ApiClient.get('/api/cliente/reportes/$id')
        as Map<String, dynamic>;

    return ReportePropio.fromJson(
      data['reporte'] as Map<String, dynamic>,
    );
  }

//OBTIENE LA URL DE LA EVIDENCIA
  static Future<String> urlDeFoto(int reporteId, int evidenciaId) async {
    final data = await ApiClient.get(
      '/api/cliente/reportes/$reporteId/evidencias/$evidenciaId',
    ) as Map<String, dynamic>;

    return '${ApiClient.baseUrl}${data['url']}';
  }

//ENVIA LA PETICION MULTIPART
  static Future<dynamic> _enviar(http.MultipartRequest request) async {
    try {
//MAXIMO 60s PARA LA RESPUESTA
      final respuesta = await http.Response.fromStream(
        await request.send().timeout(const Duration(seconds: 60)),
      );

      final decoded =
          respuesta.body.isEmpty ? null : jsonDecode(respuesta.body);

      if (respuesta.statusCode >= 200 && respuesta.statusCode < 300) {
        return decoded;
      }

// SI LA SESION YA NO ES VALIDA, NOTIFICA AL MANEJADOR DE SESION VENCIDA
      if (respuesta.statusCode == 401 && ApiClient.token != null) {
        ApiClient.onSesionVencida?.call();
      }

//SI HUBO UN ERROR HTTP DEVUELVE EL ERROR Y EL MENSAJE
      throw ApiException(
        decoded is Map
            ? (decoded['mensaje']?.toString() ??
                'Error del servidor (${respuesta.statusCode}).')
            : 'Error del servidor (${respuesta.statusCode}).',
        statusCode: respuesta.statusCode,
        codigo: decoded is Map ? decoded['codigo']?.toString() : null,
      );
    } on TimeoutException {
      // SE EJECUTA CUANDO LA PETICION SUPERA EL TIEMPO DE ESPERA PERMITIDO
      throw ApiException('El servidor tardó demasiado en responder.');
    } on http.ClientException {
      //CUANDO OCURRE UN ERROR DURANTE LA COMUNICACION HTTP
      throw ApiException('No se pudo conectar con el servidor.');
    } on FormatException {
      //CUANDO ES UNA RESPUESTA INVALIDAD
      throw ApiException('Respuesta inválida del servidor.');
    }
  }
}
