import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:loteria_push/app.dart';
import 'package:loteria_push/dominio/almacen.dart';
import 'package:loteria_push/dominio/cartas.dart';
import 'package:loteria_push/dominio/controlador.dart';
import 'package:loteria_push/dominio/evento.dart';
import 'package:loteria_push/dominio/puerto_push.dart';
import 'package:loteria_push/presentacion/pantalla_cantor.dart';
import 'package:loteria_push/presentacion/vms.dart';

import '../test/falsos.dart';

const pistas = {
  1: 'Madruga más que tu mamá un domingo.',
  2: 'Pórtate bien... o no.',
  3: 'Llega tarde porque se arregla con calma.',
  4: 'Trae más sombrero que presupuesto.',
  7: 'Sube de a poquito y baja de a brinco.',
  26: 'Doblado, doradito y con salsita: nadie lo rechaza.',
  38: 'Con mayonesa, chile y limón es de la familia.',
};

CartaCantada real(int n, int id) =>
    CartaCantada(n: n, cartaId: id, nombre: nombreDeCarta(id), pista: pistas[id] ?? 'Pista de ${nombreDeCarta(id)}');

/// Así llega un push de verdad: TODO el "data" es texto.
MensajePush pushDe(CartaCantada c) => MensajePush(
      datos: {'tipo': 'carta', 'sala': 'K7M2P', 'n': '${c.n}', 'cartaId': '${c.cartaId}', 'nombre': c.nombre, 'pista': c.pista},
      titulo: '🎴 ${c.nombre}',
      cuerpo: c.pista,
    );

/// Un cantor de práctica que canta con los nombres reales de las cartas.
class ApiCantor extends ApiFalsa {
  final _orden = [46, 23, 1, 26, 38, 14, 49, 7];
  @override
  Future<CartaCantada> cantar(String sala, String claveCantor) async {
    final n = cartasServidor.length + 1;
    final c = real(n, _orden[(n - 1) % _orden.length]);
    cartasServidor.add(c);
    return c;
  }
}

/// Recorre Lotería Push en el emulador. El cantor y Firebase se simulan con dobles
/// (los mismos de las pruebas) para poder "recibir" pushes y tomar capturas.
/// Se corre con: flutter drive --driver=test_driver/integration_test.dart --target=integration_test/capturas_test.dart
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('una partida de Lotería Push con capturas', (tester) async {
    Future<void> foto(String nombre) async {
      await tester.pumpAndSettle();
      await binding.takeScreenshot(nombre);
    }

    final api = ApiFalsa();
    final push = PuertoPushFalso();
    final control = ControladorPartida(api: api, push: push, almacen: AlmacenMemoria());
    final vm = JuegoVm(control);

    Future<void> cantaYLlega(CartaCantada c) async {
      api.cartasServidor.add(c);
      push.emitirEnPrimerPlano(pushDe(c));
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(AppLoteria(vm: vm, crearCantor: () => CantorVm(api)));
    await binding.convertFlutterSurfaceToImage();
    await tester.enterText(find.byKey(const Key('nombre')), 'Cristopher');
    await tester.enterText(find.byKey(const Key('sala')), 'K7M2P');
    FocusManager.instance.primaryFocus?.unfocus();
    await foto('01_inicio_unirse_a_la_sala');

    await tester.tap(find.text('Unirme a la sala'));
    await foto('02_permiso_en_contexto');
    await tester.tap(find.text('Sí, avísame'));
    await foto('03_tabla_esperando_la_primera_carta');
    expect(push.temas, {'sala_K7M2P'});

    await cantaYLlega(real(1, 1));
    await cantaYLlega(real(2, 26));
    await cantaYLlega(real(3, 2));
    await foto('04_cartas_por_push');

    // Se pierden dos pushes (túnel): llega la 6 con hueco y la app pregunta al servidor.
    api.cartasServidor.addAll([real(4, 38), real(5, 7)]);
    await cantaYLlega(real(6, 3));
    push.emitirEnPrimerPlano(const MensajePush(datos: {'tipo': 'casi', 'sala': 'K7M2P', 'n': '6', 'cartaId': '4'}));
    await foto('05_hueco_sincronizado_y_casi');

    api.reclamoGana = true;
    await cantaYLlega(real(7, 4));
    await tester.ensureVisible(find.text('¡LOTERÍA!'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('¡LOTERÍA!'));
    await foto('06_loteria_ganada');

    // El cantor: crea la sala y canta.
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.deepOrange, useMaterial3: true),
        home: PantallaCantor(vm: CantorVm(ApiCantor()))));
    await tester.tap(find.text('Crear sala'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.text('Cantar la siguiente carta'));
      await tester.pumpAndSettle();
    }
    await foto('07_pantalla_del_cantor');

    // Sin permiso: la app juega igual, consultando cada 5 s.
    final sinPush = PuertoPushFalso()..permiso = PermisoPush.denegado;
    final api2 = ApiFalsa()..cartasServidor.addAll([real(1, 7), real(2, 9)]);
    final vm2 = JuegoVm(ControladorPartida(api: api2, push: sinPush, almacen: AlmacenMemoria()));
    await tester.pumpWidget(AppLoteria(key: UniqueKey(), vm: vm2, crearCantor: () => CantorVm(api2)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('nombre')), 'Luis');
    await tester.enterText(find.byKey(const Key('sala')), 'K7M2P');
    await tester.tap(find.text('Unirme a la sala'));
    await foto('08_sin_permiso_juega_igual');
    await vm2.salir();
    await tester.pumpAndSettle();
  });
}
