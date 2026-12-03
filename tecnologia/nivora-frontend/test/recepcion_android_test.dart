import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nivora_frontend/src/api_nivora.dart';
import 'package:nivora_frontend/src/recepcion_android.dart';
import 'package:nivora_frontend/src/controlador_consulta.dart';
import 'package:nivora_frontend/src/configuracion_notificaciones.dart';

import 'datos_prueba.dart';
import 'datos_dispositivo_prueba.dart';

const tokenFcm = 'token_fcm_de_prueba_123456789';
Map<String, Object?> respuestaReceptor({bool registrada = false}) => {
  'idDispositivo': dispositivoId,
  'servicioDisponible': true,
  'registrada': registrada,
  'registradaEn': registrada ? '2026-12-02T12:00:00.123456Z' : null,
};

class ReceptorPrueba implements RecepcionAndroid {
  bool activa = false;
  int preparados = 0;
  Future<String> Function()? alPreparar;
  @override
  Future<String> prepararToken() async {
    preparados++;
    return alPreparar == null ? tokenFcm : await alPreparar!();
  }

  @override
  Future<bool> habilitadaLocal(String suministro) async => activa;
  @override
  Future<void> guardarLocal(String suministro, bool habilitada) async {
    activa = habilitada;
  }
}

class ApiRecepcionPrueba extends ServicioPrueba
    implements ServicioRecepcionAndroid {
  int registros = 0, retiros = 0, consultasReceptor = 0, pruebas = 0;
  Future<void> Function()? alProbar;
  Future<void> Function()? alRegistrar;
  Future<EstadoRecepcionAndroid> Function()? alConsultarReceptor;
  @override
  Future<void> registrarRecepcionAndroid(
    SesionConsulta sesion,
    String id,
    String token,
  ) async {
    registros++;
    expect(id, dispositivoId);
    expect(token, tokenFcm);
    await alRegistrar?.call();
  }

  @override
  Future<void> probarRecepcionAndroid(SesionConsulta sesion, String id) async {
    expect(id, dispositivoId);
    pruebas++;
    await alProbar?.call();
  }

  @override
  Future<void> retirarRecepcionAndroid(SesionConsulta sesion, String id) async {
    retiros++;
  }

  @override
  Future<EstadoRecepcionAndroid> consultarRecepcionAndroid(
    SesionConsulta sesion,
    String id,
  ) async {
    consultasReceptor++;
    return alConsultarReceptor == null
        ? EstadoRecepcionAndroid.desdeJson(respuestaReceptor(), id)
        : await alConsultarReceptor!();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  test('estado estricto: fechas, booleanos e identidad', () {
    expect(
      EstadoRecepcionAndroid.desdeJson(
        respuestaReceptor(),
        dispositivoId,
      ).registrada,
      false,
    );
    expect(
      EstadoRecepcionAndroid.desdeJson(
        respuestaReceptor(registrada: true),
        dispositivoId,
      ).registradaEn!.isUtc,
      true,
    );
    for (final cambio in [
      {'registrada': true},
      {'servicioDisponible': 'true'},
      {'idDispositivo': 'otro'},
      {'registradaEn': '2026-02-30T12:00:00Z'},
    ]) {
      expect(
        () => EstadoRecepcionAndroid.desdeJson({
          ...respuestaReceptor(),
          ...cambio,
        }, dispositivoId),
        throwsFormatException,
      );
    }
  });
  group('HTTP real local', () {
    late HttpServer servidor;
    late ApiNivora api;
    late Future<void> Function(HttpRequest) atender;
    setUp(() async {
      servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      api = ApiNivora(
        Uri.parse('http://127.0.0.1:${servidor.port}'),
        desarrollo: true,
      );
      servidor.listen((p) async => atender(p));
    });
    tearDown(() async {
      api.cerrar();
      await servidor.close(force: true);
    });
    test('PUT solo token: alcance por sesión y UUID sin DNI ni suministro en cuerpo', () async {
      atender = (p) async {
        expect(p.method, 'PUT');
        expect(p.uri.path, endsWith('/$dispositivoId/recepcion-android'));
        expect(p.uri.hasQuery, false);
        expect(
          p.headers.value('authorization'),
          'Bearer ${sesionPrueba().token}',
        );
        expect(jsonDecode(await utf8.decoder.bind(p).join()), {
          'token': tokenFcm,
        });
        p.response.statusCode = 204;
        await p.response.close();
      };
      await api.registrarRecepcionAndroid(
        sesionPrueba(),
        dispositivoId,
        tokenFcm,
      );
    });
    test('GET interpreta registro y DELETE exige 204', () async {
      atender = (p) async {
        if (p.method == 'GET') {
          p.response.write(jsonEncode(respuestaReceptor()));
        } else {
          expect(p.method, 'DELETE');
          p.response.statusCode = 204;
        }
        await p.response.close();
      };
      expect(
        (await api.consultarRecepcionAndroid(
          sesionPrueba(),
          dispositivoId,
        )).registrada,
        false,
      );
      await api.retirarRecepcionAndroid(sesionPrueba(), dispositivoId);
    });
    for (final estado in [400, 401, 409, 413, 503]) {
      test('alta propaga estado $estado sin confirmar', () async {
        atender = (p) async {
          p.response.statusCode = estado;
          await p.response.close();
        };
        await expectLater(
          api.registrarRecepcionAndroid(
            sesionPrueba(),
            dispositivoId,
            tokenFcm,
          ),
          throwsA(isA<FalloApi>().having((e) => e.estado, 'estado', estado)),
        );
      });
    }
    test(
      'POST de prueba usa sesión y cuerpo vacío sin publicar token',
      () async {
        atender = (p) async {
          expect(p.method, 'POST');
          expect(
            p.uri.path,
            endsWith('/$dispositivoId/recepcion-android/prueba'),
          );
          expect(
            p.headers.value('authorization'),
            'Bearer ${sesionPrueba().token}',
          );
          expect(
            jsonDecode(await utf8.decoder.bind(p).join()),
            <String, dynamic>{},
          );
          p.response.statusCode = 204;
          await p.response.close();
        };
        await api.probarRecepcionAndroid(sesionPrueba(), dispositivoId);
      },
    );
    test('límite de prueba comunica segundos de Retry-After', () async {
      atender = (p) async {
        p.response.statusCode = 429;
        p.response.headers.set('Retry-After', '42');
        await p.response.close();
      };
      await expectLater(
        api.probarRecepcionAndroid(sesionPrueba(), dispositivoId),
        throwsA(
          isA<FalloApi>()
              .having((e) => e.estado, 'estado', 429)
              .having((e) => e.reintentarEn?.inSeconds, 'espera', 42)
              .having((e) => e.mensaje, 'mensaje', contains('42 segundos')),
        ),
      );
    });
    for (final estado in [409, 410, 502, 503]) {
      test('prueba no confirma envío si HTTP devuelve $estado', () async {
        atender = (p) async {
          p.response.statusCode = estado;
          await p.response.close();
        };
        await expectLater(
          api.probarRecepcionAndroid(sesionPrueba(), dispositivoId),
          throwsA(isA<FalloApi>().having((e) => e.estado, 'estado', estado)),
        );
      });
    }
    test('rechaza token inválido antes de enviar', () async {
      atender = (p) async {
        fail('No debe enviar una solicitud.');
      };
      await expectLater(
        api.registrarRecepcionAndroid(
          sesionPrueba(),
          dispositivoId,
          'secreto corto',
        ),
        throwsA(isA<FalloApi>()),
      );
    });
  });
  group('controlador', () {
    late ApiRecepcionPrueba api;
    late ReceptorPrueba receptor;
    late DispositivoPrueba dispositivo;
    late ControladorConsulta c;
    setUp(() async {
      api = ApiRecepcionPrueba();
      receptor = ReceptorPrueba();
      dispositivo = DispositivoPrueba();
      c = ControladorConsulta(
        api,
        dispositivo: dispositivo,
        recepcionAndroid: receptor,
      );
      await c.ingresar('0013100390', '01234567');
      await c.configurarNotificaciones(solicitar: true);
      await c.configurarNotificaciones(habilitar: true);
    });
    tearDown(() => c.dispose());
    Future<void> comprobarRegistro() async {
      api.alConsultarReceptor = () async => EstadoRecepcionAndroid.desdeJson(
        respuestaReceptor(registrada: true),
        dispositivoId,
      );
      await c.operarRecepcionAndroid();
    }

    test('prueba exige registro comprobado y preferencia activa', () async {
      await c.operarRecepcionAndroid(probar: true);
      expect(api.pruebas, 0);
      await comprobarRegistro();
      expect(c.puedeProbarRecepcionAndroid, true);
      await c.configurarNotificaciones(habilitar: false);
      await c.operarRecepcionAndroid(probar: true);
      expect(api.pruebas, 0);
    });
    test('prueba confirma aceptación sin afirmar entrega visual', () async {
      await comprobarRegistro();
      final espera = Completer<void>();
      api.alProbar = () => espera.future;
      final envio = c.operarRecepcionAndroid(probar: true);
      await c.operarRecepcionAndroid(probar: true);
      expect(api.pruebas, 1);
      expect(c.puedeProbarRecepcionAndroid, false);
      expect(c.mensajeRecepcionAndroid, isNull);
      espera.complete();
      await envio;
      expect(c.mensajeRecepcionAndroid, contains('Firebase aceptó'));
      expect(c.mensajeRecepcionAndroid, contains('no confirma'));
      expect(api.registros, 0);
      expect(c.estadoRecepcionAndroid!.registrada, true);
    });
    test('prueba fallida no se convierte en confirmación', () async {
      await comprobarRegistro();
      api.alProbar = () async =>
          throw const FalloApi('Firebase no disponible', estado: 503);
      await c.operarRecepcionAndroid(probar: true);
      expect(c.mensajeRecepcionAndroid, isNull);
      expect(c.errorRecepcionAndroid, 'Firebase no disponible');
    });
    test('respuesta de prueba tras salir no modifica sesión nueva', () async {
      await comprobarRegistro();
      final espera = Completer<void>();
      api.alProbar = () => espera.future;
      final envio = c.operarRecepcionAndroid(probar: true);
      await c.salir();
      espera.complete();
      await envio;
      expect(c.sesion, isNull);
      expect(c.mensajeRecepcionAndroid, isNull);
    });
    test('401 en prueba termina la sesión', () async {
      await comprobarRegistro();
      api.alProbar = () async => throw const FalloApi('Terminó', estado: 401);
      await c.operarRecepcionAndroid(probar: true);
      expect(c.sesion, isNull);
    });
    test('conceder y activar no registran una instalación nueva', () {
      expect(api.registros, 0);
      expect(receptor.preparados, 0);
    });
    test('registrar confirma servidor antes de activar localmente', () async {
      final espera = Completer<void>();
      api.alRegistrar = () => espera.future;
      final carga = c.operarRecepcionAndroid(registrar: true);
      await Future<void>.delayed(Duration.zero);
      expect(receptor.activa, false);
      espera.complete();
      await carga;
      expect(receptor.activa, true);
      expect(c.mensajeRecepcionAndroid, contains('registrada'));
    });
    test('respuesta perdida no activa presentación local', () async {
      api.alRegistrar = () async => throw const FalloApi('Sin conexión');
      await c.operarRecepcionAndroid(registrar: true);
      expect(receptor.activa, false);
      expect(c.errorRecepcionAndroid, isNotNull);
    });
    test('sin Firebase comunica falta de configuración', () async {
      receptor.alPreparar = () async =>
          throw const FalloApi('Falta configurar Firebase');
      await c.operarRecepcionAndroid(registrar: true);
      expect(api.registros, 0);
      expect(c.errorRecepcionAndroid, contains('Firebase'));
    });
    test(
      'preferencia apagada bloquea registro y desactiva receptor local',
      () async {
        await c.operarRecepcionAndroid(registrar: true);
        expect(receptor.activa, true);
        await c.configurarNotificaciones(habilitar: false);
        expect(receptor.activa, false);
        await c.operarRecepcionAndroid(registrar: true);
        expect(api.registros, 1);
      },
    );
    test('retirar detiene local y conserva acceso a bandeja', () async {
      receptor.activa = true;
      await c.operarRecepcionAndroid(retirar: true);
      expect(receptor.activa, false);
      expect(api.retiros, 1);
      expect(c.sesion, isNotNull);
    });
    test('respuesta tardía tras salir no registra token', () async {
      final espera = Completer<String>();
      receptor.alPreparar = () => espera.future;
      final carga = c.operarRecepcionAndroid(registrar: true);
      await c.salir();
      espera.complete(tokenFcm);
      await carga;
      expect(api.registros, 0);
      expect(receptor.activa, false);
    });
    test('revisa revocación pendiente al terminar el registro', () async {
      final espera = Completer<String>();
      receptor.alPreparar = () => espera.future;
      final carga = c.operarRecepcionAndroid(registrar: true);
      dispositivo.permiso = PermisoNotificaciones.denegado;
      c.revisarPermisoAlVolver();
      espera.complete(tokenFcm);
      await carga;
      await Future<void>.delayed(Duration.zero);
      expect(c.preferenciaNotificaciones!.habilitadas, false);
      expect(receptor.activa, false);
    });
    test('401 limpia sesión', () async {
      api.alConsultarReceptor = () async =>
          throw const FalloApi('Terminó', estado: 401);
      await c.operarRecepcionAndroid();
      expect(c.sesion, isNull);
    });
    test('volver de otra ventana no dispara registro ni consulta', () async {
      c.revisarPermisoAlVolver();
      await Future<void>.delayed(Duration.zero);
      expect(api.registros, 0);
      expect(api.consultasReceptor, 0);
    });
    test(
      'volver a ingresar renueva un receptor previamente activado',
      () async {
        await c.operarRecepcionAndroid(registrar: true);
        await c.salir();
        await c.ingresar('0013100390', '01234567');
        expect(api.registros, 2);
      },
    );
    for (final ancho in [320.0, 1200.0]) {
      testWidgets('panel de recepción a $ancho sin desbordar', (tester) async {
        tester.view.physicalSize = Size(ancho, 1900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: AnimatedBuilder(
                  animation: c,
                  builder: (context, child) =>
                      ConfiguracionNotificaciones(controlador: c),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Configurar notificaciones'));
        await tester.pumpAndSettle();
        expect(find.text('Registrar recepción Android'), findsOneWidget);
        expect(find.text('Comprobar recepción'), findsOneWidget);
        final prueba = find.widgetWithText(
          OutlinedButton,
          'Enviar aviso de prueba',
        );
        expect(tester.widget<OutlinedButton>(prueba).onPressed, isNull);
        await comprobarRegistro();
        await tester.pumpAndSettle();
        expect(tester.widget<OutlinedButton>(prueba).onPressed, isNotNull);
        expect(tester.takeException(), isNull);
      });
    }
  });
  group('canal Android', () {
    const canal = MethodChannel('pe.nivora/notificaciones');
    const nativo = RecepcionAndroidNativa();
    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, null),
    );
    test('prepara token y guarda únicamente suministro y activación', () async {
      final llamadas = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, (m) async {
            llamadas.add(m);
            return m.method == 'prepararRecepcionAndroid'
                ? tokenFcm
                : m.method == 'consultarRecepcionAndroidLocal'
                ? true
                : null;
          });
      expect(await nativo.prepararToken(), tokenFcm);
      await nativo.guardarLocal('13100390', true);
      expect(await nativo.habilitadaLocal('13100390'), true);
      expect(llamadas[1].arguments, {
        'suministro': '13100390',
        'habilitada': true,
      });
    });
    test('falta Firebase: mensaje útil sin detalles nativos', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            canal,
            (m) async => throw PlatformException(
              code: 'FIREBASE_SIN_CONFIGURAR',
              details: 'no imprimir',
            ),
          );
      await expectLater(
        nativo.prepararToken(),
        throwsA(
          isA<FalloApi>().having(
            (e) => e.mensaje,
            'mensaje',
            allOf(contains('Firebase'), isNot(contains('no imprimir'))),
          ),
        ),
      );
    });
    test('rechaza token y suministro inválidos', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(canal, (m) async => 'corto');
      await expectLater(nativo.prepararToken(), throwsA(isA<FalloApi>()));
      await expectLater(
        nativo.guardarLocal('ABC', true),
        throwsA(isA<FalloApi>()),
      );
    });
  });
}
