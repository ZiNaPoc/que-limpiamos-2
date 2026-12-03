import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

/// Error del servidor.
class ApiException implements Exception {
  ApiException(
    this.message, {
    this.statusCode,
    this.codigo,
    this.esDeRed = false,
  });

  final String message;
  final int? statusCode;
  final String? codigo;
  final bool esDeRed;

  @override
  String toString() => message;
}

/// Cliente encargado de comunicarse con el backend.
class ApiClient {
  ApiClient._();

  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://que-limpiamos-api.onrender.com',
  );

  static const Duration _timeout = Duration(seconds: 45);

  static String? token;

  static void Function()? onSesionVencida;

  // ─────────────────────────────────────────────
  // LOGS DE DEPURACIÓN
  // ─────────────────────────────────────────────

  static void _log(String message) {
    if (kDebugMode) {
      debugPrint(message);
    }
  }

  static String _short(String value) {
    return value.length > 1500 ? '${value.substring(0, 1500)}...' : value;
  }

  /// Evita mostrar tokens de sesión en los registros.
  static String _sinToken(String value) {
    return value.replaceAll(
      RegExp(
        r'("(?:token|accessToken)"\s*:\s*")[^"]*(")',
        caseSensitive: false,
      ),
      r'$1***$2',
    );
  }

  // ─────────────────────────────────────────────
  // MÉTODOS HTTP
  // ─────────────────────────────────────────────

  static Future<dynamic> get(String path) async {
    try {
      return await _request('GET', path);
    } on ApiException catch (e) {
      if (!e.esDeRed) rethrow;
      return _request('GET', path);
    }
  }

  static Future<dynamic> post(
    String path, [
    Map<String, dynamic>? body,
  ]) =>
      _request('POST', path, body: body);

  static Future<dynamic> patch(
    String path,
    Map<String, dynamic> body,
  ) =>
      _request('PATCH', path, body: body);

  static Future<dynamic> delete(String path) => _request('DELETE', path);

  // ─────────────────────────────────────────────
  // SUBIDA MULTIPART DE FOTOGRAFÍAS
  // ─────────────────────────────────────────────

  static Future<dynamic> postMultipart(
    String path,
    Map<String, dynamic> body,
    List<String> photoPaths,
  ) async {
    if (photoPaths.isEmpty) {
      return post(path, body);
    }

    if (photoPaths.length > 5) {
      throw ApiException(
        'Puedes adjuntar máximo 5 fotografías.',
      );
    }

    try {
      final uri = Uri.parse('$baseUrl$path');

      final req = http.MultipartRequest('POST', uri);

      req.headers['Accept'] = 'application/json';

      if (token != null && token!.isNotEmpty) {
        req.headers['Authorization'] = 'Bearer $token';
      }

      // El JSON se envía dentro del campo "datos".
      req.fields['datos'] = jsonEncode(body);

      for (final archivo in photoPaths) {
        final extension = archivo.split('.').last.toLowerCase();

        final subtipo = switch (extension) {
          'jpg' => 'jpeg',
          'jpeg' => 'jpeg',
          'png' => 'png',
          'webp' => 'webp',
          _ => null,
        };

        if (subtipo == null) {
          throw ApiException(
            'Formato no compatible: .$extension',
          );
        }

        req.files.add(
          await http.MultipartFile.fromPath(
            'fotos',
            archivo,
            contentType: MediaType('image', subtipo),
          ),
        );
      }

      _log('[MULTIPART] → POST $uri');
      _log('[MULTIPART] Fotografías: ${photoPaths.length}');

      final streamed = await req.send().timeout(_timeout);

      final response =
          await http.Response.fromStream(streamed).timeout(_timeout);

      _log('[MULTIPART] STATUS: ${response.statusCode}');
      _log('[MULTIPART] BODY: ${_short(_sinToken(response.body))}');

      dynamic decoded;

      final raw = response.body.trim();

      if (raw.isNotEmpty) {
        try {
          decoded = jsonDecode(raw);
        } on FormatException {
          decoded = null;
        }
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }

      if (response.statusCode == 401 && token != null) {
        onSesionVencida?.call();
      }

      final message = decoded is Map
          ? (decoded['mensaje'] ?? decoded['error'] ?? decoded['message'])
              ?.toString()
          : null;

      final codigo = decoded is Map ? decoded['codigo']?.toString() : null;

      throw ApiException(
        message ?? 'Error del servidor (${response.statusCode}).',
        statusCode: response.statusCode,
        codigo: codigo,
      );
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
        'El servidor tardó demasiado en responder.',
        esDeRed: true,
      );
    } on http.ClientException {
      throw ApiException(
        'No se pudo conectar con el servidor.',
        esDeRed: true,
      );
    } on FileSystemException {
      throw ApiException(
        'No se pudo leer una de las fotografías seleccionadas.',
      );
    }
  }

  // ─────────────────────────────────────────────
  // PETICIONES JSON
  // ─────────────────────────────────────────────

  static Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$baseUrl$path');

    final conToken = token != null && token!.isNotEmpty;

    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (conToken) 'Authorization': 'Bearer $token',
    };

    _log('[API] → $method $uri');

    try {
      final response = await (switch (method) {
        'POST' => http.post(
            uri,
            headers: headers,
            body: jsonEncode(body ?? {}),
          ),
        'PATCH' => http.patch(
            uri,
            headers: headers,
            body: jsonEncode(body),
          ),
        'DELETE' => http.delete(
            uri,
            headers: headers,
          ),
        _ => http.get(
            uri,
            headers: headers,
          ),
      })
          .timeout(_timeout);

      // ───────────────────────────────────────
      // DIAGNÓSTICO ESPECIAL DE COTIZACIONES
      // ───────────────────────────────────────

      if (path == '/api/cliente/cotizaciones') {
        _log('════════════════════════════════');
        _log('[COTIZACION] URL: $uri');
        _log('[COTIZACION] STATUS: ${response.statusCode}');
        _log('[COTIZACION] BODY: ${_short(_sinToken(response.body))}');
        _log('════════════════════════════════');
      } else {
        _log(
          '[API] ← ${response.statusCode} $method $path '
          '${_short(_sinToken(response.body))}',
        );
      }

      // ───────────────────────────────────────
      // DECODIFICACIÓN
      // ───────────────────────────────────────

      final decoded =
          response.body.trim().isEmpty ? null : jsonDecode(response.body);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }

      final message = decoded is Map
          ? (decoded['mensaje'] ?? decoded['error'] ?? decoded['message'])
              ?.toString()
          : null;

      final codigo = decoded is Map ? decoded['codigo']?.toString() : null;

      if (response.statusCode == 401 && conToken) {
        onSesionVencida?.call();
      }

      throw ApiException(
        message ?? 'Error del servidor (${response.statusCode}).',
        statusCode: response.statusCode,
        codigo: codigo,
      );
    } on TimeoutException {
      _log('[API] TIMEOUT $method $uri');

      throw ApiException(
        'El servidor tardó demasiado en responder.',
        esDeRed: true,
      );
    } on http.ClientException catch (e) {
      _log('[API] ClientException $method $uri: $e');

      throw ApiException(
        'No se pudo conectar con el servidor.',
        esDeRed: true,
      );
    } on FormatException catch (e) {
      _log('[API] FormatException $method $uri: $e');

      throw ApiException(
        'Respuesta inválida del servidor.',
      );
    }
  }
}

// ─────────────────────────────────────────────────
// USUARIO
// ─────────────────────────────────────────────────

class ApiUser {
  const ApiUser({
    required this.id,
    required this.nombre,
    required this.correo,
    required this.rol,
    this.telefono,
    this.estadoVerificacion,
  });

  final int id;
  final String nombre;
  final String correo;
  final String rol;
  final String? telefono;
  final String? estadoVerificacion;

  factory ApiUser.fromJson(Map<String, dynamic> json) => ApiUser(
        id: json['id'] as int,
        nombre: json['nombre'] as String,
        correo: json['correo'] as String,
        rol: json['rol'] as String,
        telefono: json['telefono'] as String?,
        estadoVerificacion: json['estado_verificacion'] as String?,
      );
}

// ─────────────────────────────────────────────────
// SESIÓN
// ─────────────────────────────────────────────────

typedef SesionIniciada = ({
  String token,
  ApiUser usuario,
});

class AuthApi {
  AuthApi._();

  static const _base = '/api/cliente/auth';

  static SesionIniciada _sesion(dynamic data) => (
        token: data['token'] as String,
        usuario: ApiUser.fromJson(
          data['cliente'] as Map<String, dynamic>,
        ),
      );

  // LOGIN

  static Future<SesionIniciada> login({
    required String identificador,
    required String password,
  }) async {
    final limpio = identificador.trim();

    final soloDigitos = limpio.replaceAll(
      RegExp(r'[\s\-()]'),
      '',
    );

    final esTelefono = RegExp(
      r'^(\+52)?\d{10}$',
    ).hasMatch(soloDigitos);

    final data = await ApiClient.post(
      '$_base/login',
      {
        if (esTelefono) 'telefono': soloDigitos else 'correo': limpio,
        'password': password,
      },
    );

    return _sesion(data);
  }

  // REGISTRO

  static Future<SesionIniciada> registro({
    required String nombre,
    required String correo,
    required String telefono,
    required String password,
  }) async {
    final data = await ApiClient.post(
      '$_base/registro',
      {
        'nombre': nombre.trim(),
        'correo': correo.trim(),
        'telefono': telefono.trim(),
        'password': password,
      },
    );

    return _sesion(data);
  }

  // PERFIL

  static Future<ApiUser> me() async {
    final data = await ApiClient.get('$_base/me');

    return ApiUser.fromJson(
      data['cliente'] as Map<String, dynamic>,
    );
  }

  // LOGOUT

  static Future<void> logout() async {
    await ApiClient.post('$_base/logout');
  }
}
