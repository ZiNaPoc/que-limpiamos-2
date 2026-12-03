import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http_parser/http_parser.dart';

import 'package:http/http.dart' as http;

//DEFINE LA EXCEPCION DEL SERVIDOR PARA PODER DEVOLVER EL CODIGO DE ERROR Y ASI
class ApiException implements Exception {
  ApiException(this.message,
      {this.statusCode, this.codigo, this.esDeRed = false});
  final String message;
  final int? statusCode;
  final String? codigo;
  final bool esDeRed;
  @override
  String toString() => message;
}

//CLASE ENCARGADA DE COMUNICARSE CON EL BACKEND
class ApiClient {
  ApiClient._();
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://que-limpiamos-api.onrender.com',
  );

//TIEMPO DE ESPERA MAXIMA PARA UNA PETICION, SI DURA MAS YA CONSIDERA ERROR UNU
  static const Duration _timeout = Duration(seconds: 45);

//DEFINE EL TOKEN DEL CLIENTE PARA LAS AUTORIZACIONES
  static String? token;
  //LO QUE [PASARA] CUANDO SE CADUQUE EL TOKEN
  static void Function()? onSesionVencida;

//SE DEFINEN LOS METODOS UTILIZABLES POR EL USER
  static Future<dynamic> get(String path) async {
    try {
      return await _request('GET', path);
    } on ApiException catch (e) {
      if (!e.esDeRed) rethrow;
      return _request('GET', path);
    }
  }

  static Future<dynamic> post(String path, [Map<String, dynamic>? body]) =>
      _request('POST', path, body: body);

  /// Envía una solicitud con datos JSON y fotografías multipart.
  /// El campo de archivos del backend es "fotos".
  static Future<dynamic> postMultipart(
    String path,
    Map<String, dynamic> body,
    List<String> photoPaths,
  ) async {
    if (photoPaths.isEmpty) {
      return post(path, body);
    }

    if (photoPaths.length > 5) {
      throw ApiException('Puedes adjuntar máximo 5 fotografías.');
    }

    try {
      final uri = Uri.parse('$baseUrl$path');
      final req = http.MultipartRequest('POST', uri);

      req.headers['Accept'] = 'application/json';

      if (token != null && token!.isNotEmpty) {
        req.headers['Authorization'] = 'Bearer $token';
      }

      // El backend recibirá este campo y lo convertirá nuevamente a JSON.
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
            'Formato no compatible en una fotografía: .$extension',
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

      final streamed = await req.send().timeout(_timeout);

      final response =
          await http.Response.fromStream(streamed).timeout(_timeout);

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

  static Future<dynamic> patch(String path, Map<String, dynamic> body) =>
      _request('PATCH', path, body: body);
  static Future<dynamic> delete(String path) => _request('DELETE', path);

//CREADOR DE LAS RUTAS, NECESITA EL METODO, LA RUTA Y EL BODY DE LA REQ
  static Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    //FUSIONA LA URL DEL SERVER CON EL PATH DE LA PETICION
    final uri = Uri.parse('$baseUrl$path');
    //HACE QUE SEA NECESARIO UN TOKEN PARA PODERLO HACER
    final conToken = token != null;
    final headers = {
      'Content-Type': 'application/json',
      if (conToken) 'Authorization': 'Bearer $token',
    };

    try {
      //REALIZA LA PETICION
      final response = await (switch (method) {
        'POST' =>
          http.post(uri, headers: headers, body: jsonEncode(body ?? {})),
        'PATCH' => http.patch(uri, headers: headers, body: jsonEncode(body)),
        'DELETE' => http.delete(uri, headers: headers),
        _ => http.get(uri, headers: headers),
      })
          .timeout(_timeout);

//REVISA QUE NO VAYA A LLEGAR VACIA LA RESPUESTA
      final decoded = response.body.isEmpty ? null : jsonDecode(response.body);

//COMPRUEBA SI FUE EXISTOSA Y LA DECODIFICA
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded;
      }

      final message = decoded is Map
          //INTENTA RECUPERAR EL MENSAJE DE ERROR
          ? (decoded['mensaje'] ?? decoded['error'] ?? decoded['message'])
              ?.toString()
          : null;
      final codigo = decoded is Map ? decoded['codigo']?.toString() : null;

//VERIFICA SI LA SESION ESTA VENCIDA
      if (response.statusCode == 401 && conToken) {
        onSesionVencida?.call();
      }
      //MENSAJE LEGIBLE DE ERROR
      throw ApiException(
        message ?? 'Error del servidor (${response.statusCode}).',
        statusCode: response.statusCode,
        codigo: codigo,
      );
      //TIPOS DE ERRORES
    } on TimeoutException {
      //TIMEOUT
      throw ApiException('El servidor tardó demasiado en responder.',
          esDeRed: true);
    } on http.ClientException {
      //ERROR DE COMUNICACION
      throw ApiException('No se pudo conectar con el servidor.', esDeRed: true);
    } on FormatException {
      //ERRORES DE FORMATO
      throw ApiException('Respuesta inválida del servidor.');
    }
  }
}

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

//CREA LOS IDENTIFICADORES DE SESION
typedef SesionIniciada = ({String token, ApiUser usuario});

class AuthApi {
  AuthApi._();

//OPERACIONES DE AUTENTICACION DEL CLIENTE
  static const _base = '/api/cliente/auth';

//PARA NO REPETIR LO MISMO EN LOGIN Y SIGNUP
  static SesionIniciada _sesion(dynamic data) => (
        token: data['token'] as String,
        usuario: ApiUser.fromJson(data['cliente'] as Map<String, dynamic>),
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
    required String password,
  }) async {
    final data = await ApiClient.post('$_base/registro', {
      'nombre': nombre.trim(),
      'correo': correo.trim(),
      'telefono': telefono.trim(),
      'password': password,
    });
    return _sesion(data);
  }

//CREA EL ENDPOINT DEL CLIENTE DONDE ESTA TODA SU DATA PARA RAPIDO ACCESO A LA MISMA
  static Future<ApiUser> me() async {
    final data = await ApiClient.get('$_base/me');
    return ApiUser.fromJson(data['cliente'] as Map<String, dynamic>);
  }

//PUES QUE MAS XD
  static Future<void> logout() async {
    await ApiClient.post('$_base/logout');
  }
}
