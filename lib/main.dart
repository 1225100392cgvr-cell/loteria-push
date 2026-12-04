import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'dominio/controlador.dart';
import 'dominio/puerto_push.dart';
import 'firebase_options.dart'; // lo genera `flutterfire configure`
import 'infra/almacen_prefs.dart';
import 'infra/api_http.dart';
import 'infra/canales_android.dart';
import 'infra/fondo.dart';
import 'infra/puerto_fcm.dart';
import 'infra/puerto_sin_firebase.dart';
import 'presentacion/vms.dart';

// 10.0.2.2 es el "localhost" de tu computadora visto desde el emulador de Android.
// En un teléfono real usa la IP de tu computadora (misma red wifi), p. ej. http://192.168.1.50:8080
const String urlServidor = String.fromEnvironment('SERVIDOR', defaultValue: 'http://10.0.2.2:8080');

/// Arranca Firebase si está configurado; si no, la app juega sin push.
Future<PuertoPush> prepararPush() async {
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    // El manejador de fondo se registra ANTES de runApp.
    FirebaseMessaging.onBackgroundMessage(manejadorSegundoPlano);
    // En iOS, con la app al frente NO queremos el banner del sistema: la app pinta la carta.
    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(alert: false, badge: false, sound: false);
    return PuertoFcm();
  } on Object catch (e) {
    debugPrint('Lotería Push sin Firebase (modo consulta cada 5 s): $e');
    return PuertoSinFirebase();
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final push = await prepararPush();
  try {
    await crearCanalesAndroid();
  } on Object {
    // Sin canales el sistema usa uno genérico: no es motivo para no arrancar.
  }
  final api = ApiHttp(urlServidor);
  final almacen = AlmacenPrefs(await SharedPreferences.getInstance());
  final controlador = ControladorPartida(api: api, push: push, almacen: almacen);
  runApp(AppLoteria(vm: JuegoVm(controlador), crearCantor: () => CantorVm(api)));
}
