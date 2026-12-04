# 🎴 Lotería Push: notificaciones push (FCM) con TDD

**Actividad 15. Notificaciones Push** · Desarrollo de Aplicaciones Móviles · UTNG
Prof. Anastacio Rodríguez García · Alumno: Cristopher Gerardo Villanueva Ramírez

Una Lotería mexicana donde **el cantor vive en un servidor**: cada carta llega como **notificación push** (Firebase Cloud Messaging) al teléfono de todos los jugadores de la sala; quien está a una carta de ganar recibe un aviso personal **"¡Casi!"**, y cuando alguien grita **"¡Lotería!"** el servidor lo valida y avisa a todos. Todo con el ciclo **🔴 Rojo → 🟢 Verde → 🔵 Refactor**, en Node (servidor) y en Dart (app).

> **La regla de oro:** el push es un **AVISO**; el servidor es la **VERDAD**. Un push puede no llegar, llegar repetido o desordenado: la app lo detecta y le pregunta al servidor.

## Cómo viaja un push

```
Servidor (server/) ──(1)──> FCM (Google) ──(2)──> Android: Google Play services ──> la app
                                  └──────(3)──> iOS: APNs ─────────────────────────> la app
```

| Concepto | En este proyecto |
|---|---|
| **Tema** (difusión) | `sala_XXXXX`: un envío del cantor llega a todos los de la sala |
| **Token / FID** (personal) | El aviso "¡Casi!" va solo a quien está a una carta |
| **Mensaje de datos** | Todo el `data` es texto (`"5"`, no `5`); la app lo parsea con desconfianza |
| **TTL** | Carta 60 s · ¡Casi! 5 min · ¡Lotería! 1 h |
| **Colapso** | `collapseKey`/`tag`/`apns-collapse-id`: si hay varias cartas pendientes, solo llega la última |
| **Canales Android** | `cartas` (discreto) y `momentos` (suena) |

## Cómo ejecutar

```bash
# 1) El servidor (cantor): Node 20+, sin dependencias para las pruebas
cd server
npm test            # 61 pruebas con node:test
npm start           # http://localhost:8080 con push SIMULADO en consola

# 2) La app
flutter pub get
flutter test -r expanded
flutter run --dart-define=SERVIDOR=http://10.0.2.2:8080
```

**Firebase.** Para recibir pushes reales: crea un proyecto en la consola de Firebase, ejecuta `flutterfire configure` (reemplaza `lib/firebase_options.dart`) y arranca el servidor con `FCM_REAL=1` y la cuenta de servicio en `GOOGLE_APPLICATION_CREDENTIALS` (**nunca** en la app ni en el repositorio). Mientras `firebase_options.dart` siga siendo la plantilla, la app arranca en **modo sin push** (degradación elegante): juega consultando al cantor cada 5 s.

## Estructura

```
server/                       el cantor (Node, sin dependencias para correr las pruebas)
  baraja · lineas · mensajes · sala · enviador · servidor
  test/  baraja · lineas · mensajes · sala · servidor   (61 pruebas)
lib/
  dominio/       evento · lineas · cartas · partida · api_juego · puerto_push · almacen · sesion · controlador
  infra/         puerto_fcm (ÚNICO archivo con firebase_messaging) · puerto_sin_firebase · fondo
                 canales_android · api_http · almacen_prefs
  presentacion/  vms · pantalla_inicio · pantalla_juego · pantalla_cantor
  app.dart · main.dart · firebase_options.dart (plantilla)
test/            falsos · evento_lineas_test · partida_test · controlador_test · pantalla_test
integration_test/capturas_test.dart   una partida en el emulador con pushes simulados
```

---

## Pruebas por fase (ejecutadas en el cmd)

Cada fase se ejecutó en la terminal de Windows con `flutter test -r expanded`. En la fase **roja** la prueba se corre con el archivo de producción vacío (`// TODO: falta implementar`) y falla; en la **verde** se corre con el código implementado y pasa. Las 61 pruebas del servidor se corren con `npm test` dentro de `server/`.

### Fase 1. Parsear lo que llega por push y los patrones (`test/evento_lineas_test.dart`)

Números que llegan como texto, eventos incompletos o fuera de rango descartados, tipos desconocidos ignorados, sala normalizada; y los **mismos casos** de patrones ganadores que el servidor.

**🔴 Fase roja**

![Fase 1 roja](capturas/fases/fase_01_roja.png)

**🟢 Fase verde**

![Fase 1 verde](capturas/fases/fase_01_verde.png)

### Fase 2. La partida idempotente y consciente de huecos (`test/partida_test.dart`)

Cartas en orden, push repetido (duplicado), hueco detectado sin saltarse cartas, lote desordenado, casillas marcadas, botón de Lotería, ganador ajeno y "¡Casi!".

**🔴 Fase roja**

![Fase 2 roja](capturas/fases/fase_02_roja.png)

**🟢 Fase verde**

![Fase 2 verde](capturas/fases/fase_02_verde.png)

### Fase 3. El controlador: el push es un aviso, el servidor la verdad (`test/controlador_test.dart`)

Permiso en contexto (unirse NO pide permiso), suscripción al tema, pushes en orden, duplicados, hueco → sincronizar, basura y otras salas, notificación tocada, cambio de token, ponerse al día, error de red, una sola consulta simultánea, restaurar desde app cerrada, reclamar Lotería y salir.

**🔴 Fase roja**

![Fase 3 roja](capturas/fases/fase_03_roja.png)

**🟢 Fase verde**

![Fase 3 verde](capturas/fases/fase_03_verde.png)

### Fase 4. Pantalla y ViewModel (`test/pantalla_test.dart`)

Sala y aviso de "sin push", botón ¡LOTERÍA! apagado hasta completar un patrón, y mensaje cuando gana otro jugador.

**🔴 Fase roja**

![Fase 4 roja](capturas/fases/fase_04_roja.png)

**🟢 Fase verde**

![Fase 4 verde](capturas/fases/fase_04_verde.png)

### Fase 5. Todas las pruebas juntas

![Todas las pruebas](capturas/fases/fase_05_verde.png)

---

## App corriendo en el emulador

En la prueba de integración el cantor y Firebase se simulan con los mismos dobles de las pruebas (`ApiFalsa` y `PuertoPushFalso`) para poder "recibir" pushes en el emulador: cartas en orden, un hueco que se sincroniza con el servidor, el aviso "¡Casi!" y la Lotería validada.

<!-- APP_INICIO -->
Capturas tomadas en el emulador de Android con `flutter drive` (prueba de integraci&oacute;n `integration_test/capturas_test.dart`, que recorre la app y toma una foto de cada pantalla).

**La app abierta en el emulador**

<img src="capturas/app/00_emulador.png" width="380">

| | | |
|:-:|:-:|:-:|
| <img src="capturas/app/01_inicio_unirse_a_la_sala.png" width="230"><br>Inicio unirse a la sala | <img src="capturas/app/02_permiso_en_contexto.png" width="230"><br>Permiso en contexto | <img src="capturas/app/03_tabla_esperando_la_primera_carta.png" width="230"><br>Tabla esperando la primera carta |
| <img src="capturas/app/04_cartas_por_push.png" width="230"><br>Cartas por push | <img src="capturas/app/05_hueco_sincronizado_y_casi.png" width="230"><br>Hueco sincronizado y casi | <img src="capturas/app/06_loteria_ganada.png" width="230"><br>Loteria ganada |
| <img src="capturas/app/07_pantalla_del_cantor.png" width="230"><br>Pantalla del cantor | <img src="capturas/app/08_sin_permiso_juega_igual.png" width="230"><br>Sin permiso juega igual |   |

**La prueba de integraci&oacute;n ejecutada desde el cmd**

![Prueba de integraci&oacute;n en el cmd](capturas/app/prueba_integracion_cmd.png)

<!-- APP_FIN -->

---

## Lista de verificación

- [x] `npm test` pasa (61 pruebas) y `flutter test` pasa en verde
- [x] Todos los valores de `data` son cadenas; ningún mensaje supera los 4 KB
- [x] Cada tipo de mensaje tiene TTL, colapso y canal adecuados
- [x] La app descarta mensajes de otra sala, incompletos o desconocidos sin tronar
- [x] Un push repetido no se aplica dos veces y un push con hueco dispara la consulta al servidor
- [x] Al abrir la app (cerrada, en segundo plano o al volver al frente) se sincroniza con el servidor
- [x] El permiso se pide tras una explicación propia y la app funciona sin él
- [x] El servidor decide quién gana y exige claves; la cuenta de servicio no está en la app ni en el repositorio
- [x] Los tokens muertos se borran; `invalid-argument` no borra a nadie
- [x] Los canales de Android existen antes de la primera notificación
