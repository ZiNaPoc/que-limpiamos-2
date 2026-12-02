import 'package:flutter/widgets.dart';

import 'app_state.dart';

//COMPARTE EL ESTADO GLOBAL DE LA APLICACION PARA SABER CUANDO SE ACTUALIZAN LOS WIDGETS
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

//OBTIENE EL APPSTATE DEL WIDGET QUE SOLICITA EL CAMBIO PARA PODERLO ACTUALIZAR
  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope no encontrado en el árbol.');
    return scope!.notifier!;
  }

//OBTIENE EL APPSTATE SIN REGISTRAR EL WIDGET COMO INDEPENDIENTE
  static AppState read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope no encontrado en el árbol.');
    return scope!.notifier!;
  }
}