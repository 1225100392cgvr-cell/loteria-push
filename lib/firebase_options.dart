// ⚠️ ARCHIVO PLANTILLA. Reemplázalo ejecutando en la raíz del proyecto:
//
//     dart pub global activate flutterfire_cli
//     flutterfire configure
//
// Ese comando registra la app en TU proyecto de Firebase y escribe aquí las
// opciones reales. Mientras siga esta plantilla, la app arranca en modo
// "sin push" (degradación elegante): juega consultando al cantor cada 5 s.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform =>
      throw UnsupportedError('Firebase aún no está configurado: ejecuta "flutterfire configure".');
}
