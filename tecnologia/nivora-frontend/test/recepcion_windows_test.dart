import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nivora_frontend/src/api_nivora.dart';
import 'package:nivora_frontend/src/recepcion_windows.dart';
import 'package:nivora_frontend/src/controlador_consulta.dart';
import 'package:nivora_frontend/src/configuracion_notificaciones.dart';

import 'datos_prueba.dart';
import 'datos_dispositivo_prueba.dart';

const canalWns =
    'https://equipo.notify.windows.com/?token=canal_de_prueba_123456789';
Map<String, Object?> respuestaReceptor({bool registrada = false}) => {
  'idDispositivo': dispositivoId,
  'servicioDisponible': true,
  'registrada': registrada,
  'registradaEn': registrada ? '2026-12-02T12:00:00.123456Z' : null,
};

class ReceptorPrueba implements RecepcionWindows {
  bool activa = false;
  int preparados = 0;
  Future<String> Function()? alPreparar;
  @override
  Future<String> prepararCanal() async {
    preparados++;
    return alPreparar == null ? canalWns : await alPreparar!();
  }

  @override
  Future<bool> habilitadaLocal(String suministro) async => activa;
  @override
  Future<void> guardarLocal(String suministro, bool habilitada) async {
    activa = habilitada;
  }
}

class ApiRecepcionPrueba extends ServicioPrueba
    implements ServicioRecepcionWindows {
  int registros = 0, retiros = 0, consultasReceptor = 0, pruebas = 0;
  Future<void> Function()? alProbar;
  Future<void> Function()? alRegistrar;
  Future<EstadoRecepcionWindows> Function()? alConsultarReceptor;
  @override
  Future<void> registrarRecepcionWindows(
    SesionConsulta sesion,
    String id,
    String token,
  ) async {
    registros++;
    expect(id, dispositivoId);
    expect(token, canalWns);
    await alRegistrar?.call();
  }

  @override
  Future<void> probarRecepcionWindows(SesionConsulta sesion, String id) async {
    expect(id, dispositivoId);
    pruebas++;
    await alProbar?.call();
  }

  @override
  Future<void> retirarRecepcionWindows(SesionConsulta sesion, String id) async {
    retiros++;
  }

  @override
  Future<EstadoRecepcionWindows> consultarRecepcionWindows(
    SesionConsulta sesion,
    String id,
  ) async {
    consultasReceptor++;
    return alConsultarReceptor == null
        ? EstadoRecepcionWindows.desdeJson(respuestaReceptor(), id)
        : await alConsultarReceptor!();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  test('estado estricto: fechas, booleanos e identidad', () {
    expect(
      EstadoRecepcionWindows.desdeJson(
        respuestaReceptor(),
        dispositivoId,
      ).registrada,
      false,
    );
    expect(
      EstadoRecepcionWindows.desdeJson(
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
        () => EstadoRecepcionWindows.desdeJson({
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
    test('PUT solo canal: alcance por sesión y UUID sin DNI ni suministro en cuerpo', () async {
      atender = (p) async {
        expect(p.method, 'PUT');
        expect(p.uri.path, endsWith('/$dispositivoId/recepcion-windows'));
        expect(p.uri.hasQuery, false);
        expect(
          p.headers.value('authorization'),
          'Bearer ${sesionPrueba().token}',
        );
        expect(jsonDecode(await utf8.decoder.bind(p).join()), {
          'canal': canalWns,
        });
        p.response.statusCode = 204;
        await p.response.close();
      };
      await api.registrarRecepcionWindows(
        sesionPrueba(),
        dispositivoId,
        canalWns,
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
        (await api.consultarRecepcionWindows(
          sesionPrueba(),
          dispositivoId,
        )).registrada,
        false,
      );
      await api.retirarRecepcionWindows(sesionPrueba(), dispositivoId);
    });
    for (final estado in [400, 401, 409, 413, 503]) {
      test('alta propaga estado $estado sin confirmar', () async {
        atender = (p) async {
          p.response.statusCode = estado;
          await p.response.close();
        };
        await expectLater(
          api.registrarRecepcionWindows(
            sesionPrueba(),
            dispositivoId,
            canalWns,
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
            endsWith('/$dispositivoId/recepcion-windows/prueba'),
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
        await api.probarRecepcionWindows(sesionPrueba(), dispositivoId);
      },
    );
    test('límite de prueba comunica segundos de Retry-After', () async {
      atender = (p) async {
        p.response.statusCode = 429;
        p.response.headers.set('Retry-After', '42');
        await p.response.close();
      };
      await expectLater(
        api.probarRecepcionWindows(sesionPrueba(), dispositivoId),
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
          api.probarRecepcionWindows(sesionPrueba(), dispositivoId),
          throwsA(isA<FalloApi>().having((e) => e.estado, 'estado', estado)),
        );
      });
    }
    test('rechaza canal inválido antes de enviar', () async {
      atender = (p) async {
        fail('No debe enviar una solicitud.');
      };
      await expectLater(
        api.registrarRecepcionWindows(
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
        recepcionWindows: receptor,
      );
      await c.ingresar('0013100390', '01234567');
      await c.configurarNotificaciones(solicitar: true);
      await c.configurarNotificaciones(habilitar: true);
    });
    tearDown(() => c.dispose());
    Future<void> comprobarRegistro() async {
      api.alConsultarReceptor = () async => EstadoRecepcionWindows.desdeJson(
        respuestaReceptor(registrada: true),
        dispositivoId,
      );
      await c.operarRecepcionWindows();
    }

    test('prueba exige registro comprobado y preferencia activa', () async {
      await c.operarRecepcionWindows(probar: true);
      expect(api.pruebas, 0);
      await comprobarRegistro();
      expect(c.puedeProbarRecepcionWindows, true);
      await c.configurarNotificaciones(habilitar: false);
      await c.operarRecepcionWindows(probar: true);
      expect(api.pruebas, 0);
    });
    test('prueba confirma aceptación sin afirmar entrega visual', () async {
      await comprobarRegistro();
      final espera = Completer<void>();
      api.alProbar = () => espera.future;
      final envio = c.operarRecepcionWindows(probar: true);
      await c.operarRecepcionWindows(probar: true);
      expect(api.pruebas, 1);
      expect(c.puedeProbarRecepcionWindows, false);
      expect(c.mensajeRecepcionWindows, isNull);
      espera.complete();
      await envio;
      expect(c.mensajeRecepcionWindows, contains('Microsoft WNS aceptó'));
      expect(c.mensajeRecepcionWindows, contains('no confirma'));
      expect(api.registros, 0);
      expect(c.estadoRecepcionWindows!.registrada, true);
    });
    test('prueba fallida no se convierte en confirmación', () async {
      await comprobarRegistro();
      api.alProbar = () async =>
          throw const FalloApi('Microsoft WNS no disponible', estado: 503);
      await c.operarRecepcionWindows(probar: true);
      expect(c.mensajeRecepcionWindows, isNull);
      expect(c.errorRecepcionWindows, 'Microsoft WNS no disponible');
    });
    test('respuesta de prueba tras salir no modifica sesión nueva', () async {
      await comprobarRegistro();
      final espera = Completer<void>();
      api.alProbar = () => espera.future;
      final envio = c.operarRecepcionWindows(probar: true);
      await c.salir();
      espera.complete();
      await envio;
      expect(c.sesion, isNull);
      expect(c.mensajeRecepcionWindows, isNull);
    });
    test('401 en prueba termina la sesión', () async {
      await comprobarRegistro();
      api.alProbar = () async => throw const FalloApi('Terminó', estado: 401);
      await c.operarRecepcionWindows(probar: true);
      expect(c.sesion, isNull);
    });
    test('conceder y activar no registran una instalación nueva', () {
      expect(api.registros, 0);
      expect(receptor.preparados, 0);
    });
    test('registrar confirma servidor antes de activar localmente', () async {
      final espera = Completer<void>();
      api.alRegistrar = () => espera.future;
      final carga = c.operarRecepcionWindows(registrar: true);
      await Future<void>.delayed(Duration.zero);
      expect(receptor.activa, false);
      espera.complete();
      await carga;
      expect(receptor.activa, true);
      expect(c.mensajeRecepcionWindows, contains('registrada'));
    });
    test('respuesta perdida no activa presentación local', () async {
      api.alRegistrar = () async => throw const FalloApi('Sin conexión');
      await c.operarRecepcionWindows(registrar: true);
      expect(receptor.activa, false);
      expect(c.errorRecepcionWindows, isNotNull);
    });
    test('sin Microsoft WNS comunica falta de configuración', () async {
      receptor.alPreparar = () async =>
          throw const FalloApi('Falta configurar Microsoft WNS');
      await c.operarRecepcionWindows(registrar: true);
      expect(api.registros, 0);
      expect(c.errorRecepcionWindows, contains('Microsoft WNS'));
    });
    test(
      'preferencia apagada bloquea registro y desactiva receptor local',
      () async {
        await c.operarRecepcionWindows(registrar: true);
        expect(receptor.activa, true);
        await c.configurarNotificaciones(habilitar: false);
        expect(receptor.activa, false);
        await c.operarRecepcionWindows(registrar: true);
        expect(api.registros, 1);
      },
    );
    test('retirar detiene local y conserva acceso a bandeja', () async {
      receptor.activa = true;
      await c.operarRecepcionWindows(retirar: true);
      expect(receptor.activa, false);
      expect(api.retiros, 1);
      expect(c.sesion, isNotNull);
    });
    test('respuesta tardía tras salir no registra canal', () async {
      final espera = Completer<String>();
      receptor.alPreparar = () => espera.future;
      final carga = c.operarRecepcionWindows(registrar: true);
      await c.salir();
      espera.complete(canalWns);
      await carga;
      expect(api.registros, 0);
      expect(receptor.activa, false);
    });
    test('revisa revocación pendiente al terminar el registro', () async {
      final espera = Completer<String>();
      receptor.alPreparar = () => espera.future;
      final carga = c.operarRecepcionWindows(registrar: true);
      dispositivo.permiso = PermisoNotificaciones.denegado;
      c.revisarPermisoAlVolver();
      espera.complete(canalWns);
      await carga;
      await Future<void>.delayed(Duration.zero);
      expect(c.preferenciaNotificaciones!.habilitadas, false);
      expect(receptor.activa, false);
    });
    test('401 limpia sesión', () async {
      api.alConsultarReceptor = () async =>
          throw const FalloApi('Terminó', estado: 401);
      await c.operarRecepcionWindows();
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
        await c.operarRecepcionWindows(registrar: true);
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
        expect(find.text('Registrar recepción Windows'), findsOneWidget);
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
  group('receptor Windows nativo', () {
    test('prepara solo el canal privado por el ejecutable', () async {
      final llamadas = <List<String>>[];
      final receptor = RecepcionWindowsNativa(
        invocador: (args) async {
          llamadas.add(args);
          return {'ok': true, 'canal': canalWns};
        },
      );
      expect(await receptor.prepararCanal(), canalWns);
      expect(llamadas, [
        ['--canal'],
      ]);
    });
    test('preferencia local tiene alcance por suministro sin credenciales en argumentos', () async {
      final llamadas = <List<String>>[];
      final receptor = RecepcionWindowsNativa(
        invocador: (args) async {
          llamadas.add(args);
          return {'ok': true, 'habilitada': true};
        },
      );
      expect(await receptor.habilitadaLocal('13100390'), true);
      await receptor.guardarLocal('13100390', false);
      expect(llamadas, [
        ['--estado-local', '13100390'],
        ['--desactivar', '13100390'],
      ]);
    });
    test('rechaza canal ajeno y error nativo sin publicar contenido', () async {
      for (final datos in [
        {'ok': true, 'canal': 'https://ejemplo.com/?token=privado'},
        {'ok': false, 'detalle': 'SECRETO_FICTICIO'},
      ]) {
        final receptor = RecepcionWindowsNativa(invocador: (_) async => datos);
        await expectLater(
          receptor.prepararCanal(),
          throwsA(
            isA<FalloApi>().having(
              (e) => e.toString(),
              'oculto',
              isNot(contains('SECRETO_FICTICIO')),
            ),
          ),
        );
      }
    });
    test('suministro invalido no llega al ejecutable', () async {
      var llamadas = 0;
      final receptor = RecepcionWindowsNativa(
        invocador: (_) async {
          llamadas++;
          return {'ok': true};
        },
      );
      await expectLater(
        receptor.guardarLocal('../otra', true),
        throwsA(isA<FalloApi>()),
      );
      expect(llamadas, 0);
    });
  });
}
