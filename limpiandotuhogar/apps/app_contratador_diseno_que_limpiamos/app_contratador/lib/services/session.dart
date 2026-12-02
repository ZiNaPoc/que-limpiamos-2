import 'package:flutter/foundation.dart';

import 'api_client.dart';
import 'token_store.dart';

//ADMINISTRAS LOS DATOS DE LA SESION DEL USER
class Session extends ChangeNotifier {
  Session._();

//INSTANCIA USADA EN TODA LA APP
  static final Session instance = Session._();

//ALMACENA LOS DATOS DEL USER
  ApiUser? _user;
  ApiUser? get user => _user;

//INDICA SI HAY UN LOGIN POSITIVO
  bool get isLoggedIn => _user != null;

//INICIA LA SESION DESPUES DE UN LOGIN O SIGNUP EXITOSO, ASIGNA EL TOKEN Y LO ALMACENA
  Future<void> start(SesionIniciada sesion) async {
    _user = sesion.usuario;
    ApiClient.token = sesion.token;
    await TokenStore.guardar(sesion.token);
    notifyListeners();
  }

//INTENTA REGRESAR A LA SESION CON EL TOKEN ALMACENADO
  Future<bool> restaurar() async {
    final token = await TokenStore.leer();

//SI NO HAY TOKEN NO PUEDE INTENTAR OBVIAMENTE CFF
    if (token == null) return false;

    ApiClient.token = token;

    try {
//CONSULTA LOS DATOS SEGUN EL TOKEN SI SON POSITIVOS INICIA LA SESION
      _user = await AuthApi.me();
      notifyListeners();
      return true;
    } on ApiException catch (e) {
//SI EL TOKEN NO TIENE PERMISOS RECHAZA EL LOGIN Y BORRA EL TOKEN
      if (e.statusCode == 401 || e.statusCode == 403) await clear();

//SI NO HAY CODIGO HTTP DE LA PETICION SE GUARDA EL TOKEN EN CASO DE QUE SE PUEDA INTENTAR DE NUEVO
      ApiClient.token = e.statusCode == null ? token : null;
      return false;
    } catch (_) {
//SI HAY ERROR INESPERADO SE BORRA EL TOKEN Y NO SE HACE SESION
      ApiClient.token = null;
      return false;
    }
  }

//CIERRA LA SESION Y ELIMINA LOS DATOS DE AUTENTICACION
  Future<void> clear({bool avisarServidor = false}) async {
    if (avisarServidor && ApiClient.token != null) {
      try {
        await AuthApi.logout();
      } catch (_) {}
    }

//ELIMINA LOS DATOS DEL USUARIO Y EL TOKEN DE MEMORIA
    _user = null;
    ApiClient.token = null;

//BORRA EL TOKEN DEL ALMACENAMIENTO DEL DISPOSITIVO
    await TokenStore.borrar();

    notifyListeners();
  }
}
