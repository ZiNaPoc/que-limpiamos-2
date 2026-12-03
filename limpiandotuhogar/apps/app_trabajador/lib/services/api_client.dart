import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../models/worker_profile.dart';

//PARA PODER MANDAR MENSAJES DE ERROR
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.codigo});

  final String message;
  final int? statusCode;
  final String? codigo;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();

  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://que-limpiamos-api.onrender.com',
  );

  static const Duration _timeout = Duration(seconds: 12);

//SOLO SIRVE PARA EL MODO DEPURACION
  static const bool _debug = kDebugMode;

//TOKEN DE LA SESION
  static String? token;

//RESPUESTA 401 O SE CAMBIO LA PASSWORD DE LA CUENTA
  static void Function()? onSesionVencida;

//DEFINE LOS METODOS DE USER
  static Future<dynamic> get(String path) => _request('GET', path);
  static Future<dynamic> post(String path, [Map<String, dynamic>? body]) =>
      _request('POST', path, body: body);
  static Future<dynamic> patch(String path, Map<String, dynamic> body) =>
      _request('PATCH', path, body: body);
  static Future<dynamic> put(String path, Map<String, dynamic> body) =>
      _request('PUT', path, body: body);

//SUBE UNA FOTO COMO MULTIPART

  static Future<dynamic> subirFoto(String path, String archivo) async {
    try {
      final ext = archivo.split('.').last.toLowerCase();

      final subtipo = switch (ext) {
        'jpg' || 'jpeg' => 'jpeg',
        'png' => 'png',
        'webp' => 'webp',
        _ => null,
      };

      if (subtipo == null) {
        throw ApiException(
          'Formato de imagen no compatible: .$ext',
        );
      }

      final uri = Uri.parse('$baseUrl$path');

      final req = http.MultipartRequest('POST', uri);

      req.headers['Accept'] = 'application/json';

      if (token != null && token!.isNotEmpty) {
        req.headers['Authorization'] = 'Bearer $token';
      }

      // IMPORTANTE: "fotos" debe coincidir con el middleware del backend.
      req.files.add(
        await http.MultipartFile.fromPath(
          'fotos',
          archivo,
          contentType: MediaType('image', subtipo),
        ),
      );

      _log('[api] → POST $uri');
      _log('[api] Archivo: $archivo');

      final streamed = await req.send().timeout(
            const Duration(seconds: 60),
          );

      final res = await http.Response.fromStream(streamed).timeout(
        const Duration(seconds: 60),
      );

      // AHORA TAMBIÉN MOSTRAMOS EL CUERPO DEL ERROR.
      _log(
        '[api] ← ${res.statusCode} POST $path '
        '${_short(_sinToken(res.body))}',
      );

      dynamic data;

      if (res.body.trim().isNotEmpty) {
        try {
          data = jsonDecode(res.body);
        } on FormatException {
          data = null;
        }
      }

      if (res.statusCode >= 200 && res.statusCode < 300) {
        return data;
      }

      if (res.statusCode == 401 && token != null) {
        onSesionVencida?.call();
      }

      final message = data is Map
          ? (data['mensaje'] ?? data['error'] ?? data['message'])?.toString()
          : null;

      final codigo = data is Map ? data['codigo']?.toString() : null;

      throw ApiException(
        message ?? 'Error del servidor (${res.statusCode}).',
        statusCode: res.statusCode,
        codigo: codigo,
      );
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('El servidor tardó demasiado en responder.');
    } on http.ClientException {
      throw ApiException('No se pudo conectar con el servidor.');
    }
  }

  static void _log(String msg) {
    if (_debug) debugPrint(msg);
  }

//CREADOR DE LAS RUTAS NECESARIAS PARA EL USUARIO
  static Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
//COMBINA EL LINK DE RENDER CON EL PATH CUSTOM
    final uri = Uri.parse('$baseUrl$path');
    final conToken = token != null;
    final headers = {
      'Content-Type': 'application/json',
      if (conToken) 'Authorization': 'Bearer $token',
    };

//CACHAR ERRORES
    _log('[api] → $method $uri ${body == null ? '' : _redact(body)}');

    try {
//INTENTA UTILIZAR LA RUTA DEL USER
      final response = await (switch (method) {
        'POST' =>
          http.post(uri, headers: headers, body: jsonEncode(body ?? {})),
        'PATCH' => http.patch(uri, headers: headers, body: jsonEncode(body)),
        'PUT' => http.put(uri, headers: headers, body: jsonEncode(body)),
        _ => http.get(uri, headers: headers),
      })
          .timeout(_timeout);
      _log(
          '[api] ← ${response.statusCode} $method $path ${_short(_sinToken(response.body))}');

//VERIFICA QUE NO VAYA A LLEGAR VACIO
      final decoded = response.body.isEmpty ? null : jsonDecode(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }

//RESPONDE EL MENSAJE MAS EL CODIGO
      final message = decoded is Map
          ? (decoded['mensaje'] ?? decoded['error'] ?? decoded['message'])
              ?.toString()
          : null;
      final codigo = decoded is Map ? decoded['codigo']?.toString() : null;

//VERIFICA SI LA SESION ES VALIDA
      if (response.statusCode == 401 && conToken) {
        onSesionVencida?.call();
      }

//MENSAJE LEGIBLE DE ERROR
      throw ApiException(
        message ?? 'Error del servidor (${response.statusCode}).',
        statusCode: response.statusCode,
        codigo: codigo,
      );
    } on TimeoutException {
//ERROR DE TIMEOUT
      _log('[api] TIMEOUT $method $uri');
      throw ApiException('El servidor tardó demasiado en responder.');
    } on http.ClientException catch (e) {
      _log('[api] ClientException $method $uri: $e');
//ERROR DE CONEXION
      throw ApiException('No se pudo conectar con el servidor.');
    } on FormatException catch (e) {
      _log('[api] FormatException $method $uri: $e');
//RESPUESTA INVALIDA DEL SERVIDOR
      throw ApiException('Respuesta inválida del servidor.');
    }
  }

//OCULTA LA PASSWORD DE LOS LOGS
  static Map<String, dynamic> _redact(Map<String, dynamic> body) => {
        for (final e in body.entries)
          e.key: e.key.toLowerCase().contains('password') ? '***' : e.value,
      };

//OCULTA EL TOKEN TOO
  static String _sinToken(String s) =>
      s.replaceAll(RegExp(r'"token"\s*:\s*"[^"]*"'), '"token":"***"');

//RECORTA LAS RESPUESTAS PARA NO SATURAR LA CONSOLA
  static String _short(String s) =>
      s.length > 400 ? '${s.substring(0, 400)}…' : s;
}

class ApiUser {
  const ApiUser({
    required this.id,
    required this.nombre,
    required this.correo,
    required this.rol,
    this.telefono,
    this.direccion,
    this.fotoUrl,
  });

  final int id;
  final String nombre;
  final String correo;
  final String rol;
  final String? telefono;
  final String? direccion;
  final String? fotoUrl;

//URL COMPLETA DE LA FOTO, NULL SI NO TIENE
  String? get fotoCompleta {
    final f = fotoUrl;
    if (f == null || f.isEmpty) return null;
    return f.startsWith('http') ? f : '${ApiClient.baseUrl}$f';
  }

  factory ApiUser.fromJson(Map<String, dynamic> json) => ApiUser(
        id: json['id'] as int,
        nombre: json['nombre'] as String,
        correo: json['correo'] as String,
        rol: json['rol'] as String,
        telefono: json['telefono'] as String?,
        direccion: json['direccion'] as String?,
        fotoUrl: json['foto_url'] as String?,
      );
}

//CREA LOS IDENTIFICADORES DE SESION
typedef SesionIniciada = ({String token, ApiUser usuario});

class AuthApi {
  AuthApi._();

//OPERACIONES DE AUTENTICACION DEL CLIENTE
  static const _base = '/api/trabajador/auth';

  static SesionIniciada _sesion(dynamic data) => (
        token: data['token'] as String,
        usuario: ApiUser.fromJson(data['trabajador'] as Map<String, dynamic>),
      );

  static Future<SesionIniciada> login({
    required String identificador,
    required String password,
  }) async {
//DETERMINA SI ES CORREO O NUMERO EL METODO DE INICIO, ESTO VERIFICANDO SI ES NUMEROS O TEXTO
//NORMALIZA EL NUMERO BTW
    final limpio = identificador.trim();
    final soloDigitos = limpio.replaceAll(RegExp(r'[\s\-()]'), '');
    final esTelefono = RegExp(r'^(\+52)?\d{10}$').hasMatch(soloDigitos);
//SI ES TELEFONO MANDA ESO AL SERVER, SI ES CORREO SE MANDA CORREO
//ESPECIFICA QUE SE ESTA MANDANDO PUES
    final data = await ApiClient.post('$_base/login', {
      if (esTelefono) 'telefono': soloDigitos else 'correo': limpio,
      'password': password,
    });
    return _sesion(data);
  }

  static Future<SesionIniciada> registro({
    required String nombre,
    required String correo,
    required String telefono,
    required String direccion,
    required String password,
    required List<String> especialidades,
  }) async {
    final data = await ApiClient.post('$_base/registro', {
      'nombre': nombre.trim(),
      'correo': correo.trim(),
      'telefono': telefono.trim(),
      'direccion': direccion.trim(),
      'password': password,
      'especialidades': especialidades,
    });

    return _sesion(data);
  }

//CREA EL ENDPOINT DEL CLIENTE DONDE ESTA TODA SU DATA PARA RAPIDO ACCESO A LA MISMA
  static Future<ApiUser> me() async {
    final data = await ApiClient.get('$_base/me');
    return ApiUser.fromJson(data['trabajador'] as Map<String, dynamic>);
  }

//SUBE LA FOTO DE PERFIL
  static Future<ApiUser> subirFoto(String archivo) async {
    final data = await ApiClient.subirFoto('$_base/foto', archivo);
    return ApiUser.fromJson(data['trabajador'] as Map<String, dynamic>);
  }

  static Future<void> logout() async {
    await ApiClient.post('$_base/logout');
  }

  static Future<Map<String, dynamic>> preferencias() async {
    final data = await ApiClient.get('$_base/preferencias');
    return Map<String, dynamic>.from(data as Map);
  }

  static Future<void> guardarPreferencias({
    required List<String> specialties,
    required List<DaySchedule> schedule,
  }) async {
    await ApiClient.put('$_base/preferencias', {
      'specialties': specialties,
      'schedule': schedule
          .map((d) => {
                'weekday': d.weekday,
                'enabled': d.enabled,
                'startMinutes': d.startMinutes,
                'endMinutes': d.endMinutes,
              })
          .toList(),
    });
  }

  static Future<List<Map<String, dynamic>>> listarEspecialidades() async {
    final data = await ApiClient.get('$_base/especialidades');

    return (data['especialidades'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }
}
