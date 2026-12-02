import 'package:flutter_secure_storage/flutter_secure_storage.dart';

//GUARDA EL TOKEN EN EL ALMACENAMIENTO SEGURO DEL DISPOSITIVO
class TokenStore {
  TokenStore._();

//CLAVE CON LA QUE SE ALMACENA EL TOKEN
  static const _clave = 'ql_token_cliente';

//INSTANCIA DEL ALMACENAMIENTO 
  static const FlutterSecureStorage _almacen = FlutterSecureStorage();

//OBTENER EL TOKEN 
  static Future<String?> leer() => _almacen.read(key: _clave);

//GUARDA O ACTUALIZA EL TOKEN 
  static Future<void> guardar(String token) =>
      _almacen.write(key: _clave, value: token);

//ELIMINA EL TOKEN DEL DISPOSITIVO
  static Future<void> borrar() => _almacen.delete(key: _clave);
}