import '../dominio/api_juego.dart';
import '../dominio/puerto_push.dart';

/// Degradación elegante: si Firebase todavía no está configurado (falta correr
/// `flutterfire configure`) o no está disponible, la app juega SIN push,
/// consultando al cantor cada 5 s. El push es una mejora, no un requisito.
class PuertoSinFirebase implements PuertoPush {
  @override
  Future<PermisoPush> estadoPermiso() async => PermisoPush.denegado;
  @override
  Future<PermisoPush> pedirPermiso() async => PermisoPush.denegado;
  @override
  Future<DestinoPush?> obtenerDestino() async => null;
  @override
  Stream<DestinoPush> get destinoCambiado => const Stream.empty();
  @override
  Stream<MensajePush> get enPrimerPlano => const Stream.empty();
  @override
  Stream<MensajePush> get alAbrirDesdeNotificacion => const Stream.empty();
  @override
  Future<MensajePush?> mensajeInicial() async => null;
  @override
  Future<void> suscribirTema(String tema) async {}
  @override
  Future<void> desuscribirTema(String tema) async {}
}
