import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'package:app_contratador/navigation/app_routes.dart';
import 'package:app_contratador/navigation/navigator_key.dart';
import 'package:app_contratador/screens/splash_screen.dart';
import 'package:app_contratador/screens/welcome_screen.dart';
import 'package:app_contratador/services/api_client.dart';
import 'package:app_contratador/services/session.dart';
import 'package:app_contratador/theme/app_theme.dart';

void main() {

//GARANTIZA QUE FLUTTER ESTE AVAILABLE
  WidgetsFlutterBinding.ensureInitialized();

//RESTRINGE LA POSICION A SOLO PARADO
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

//CONFIGURA LOS COLORES Y TRANSPARENCIAS DEL SISTEMA
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.white,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));

//DEFINE QUE HACER SI LA SESION ESTA VENCIDA -> BORRAR DATOS DE LA MISMA
  ApiClient.onSesionVencida = () {
    final estabaDentro = Session.instance.isLoggedIn;
    Session.instance.clear();

//SI EL USUARIO ESTA AUTENTICADO PERMITE EL INGRESO Y BORRA LAS PANTALLAS QUE SE HABIAN USADO PREVIAMENTE
    if (estabaDentro) {
      navigatorKey.currentState?.pushAndRemoveUntil(
          AppRoutes.fade(const WelcomeScreen()), (route) => false);
    }
  };

//INICIAS PUES EN MAIN
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
//NOMBRE DE LA APP
      title: '¿Qué limpiamos?',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,

// ESTABLECE EL ESPANOL MEXICO COMO IDIOMA PRINCIPAL
      locale: const Locale('es', 'MX'),

// DECLARA LOS IDIOMAS QUE LA APLICACION PUEDE UTILIZAR
      supportedLocales: const [Locale('es', 'MX'), Locale('es')],

//CONFIGURACIONES PARA TODO ESO DEL IDIOMA
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

//LIMITADO EL ESCALADO MAXIMO DEL TEXTO PARA QUE NO HAGA OVERFLOW
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: media.textScaler.clamp(maxScaleFactor: 1.25),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },

//HACE QUE EL SPLASH SEA LA PRIMERA PANTALLA
      home: const SplashScreen(),
    );
  }
}