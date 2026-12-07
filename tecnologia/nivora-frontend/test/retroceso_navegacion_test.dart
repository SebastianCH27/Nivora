import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nivora_frontend/src/api_nivora.dart';
import 'package:nivora_frontend/src/aplicacion.dart';
import 'package:nivora_frontend/src/controlador_administracion.dart';
import 'package:nivora_frontend/src/formulario_administrativo.dart';
import 'package:nivora_frontend/src/pantalla_administracion.dart';

import 'datos_administracion_prueba.dart';
import 'datos_dispositivo_prueba.dart';
import 'datos_prueba.dart';

class _AdministracionPendiente extends AdministracionFalsa {
  final respuesta = Completer<DocumentoAdministrativo>();
  int cambios = 0;

  @override
  Future<DocumentoAdministrativo> ejecutarAdministracion(
    SesionAdministrativa s,
    SolicitudAdministrativa q, {
    Map<String, Object?>? datos,
  }) async {
    if (q.operacion == 'configurarControlAlertas') {
      cambios++;
      return respuesta.future;
    }
    return super.ejecutarAdministracion(s, q, datos: datos);
  }
}

Future<ControladorAdministracion> prepararAdmin(
  WidgetTester t,
  AdministracionFalsa api, {
  double ancho = 320,
}) async {
  t.view.physicalSize = Size(ancho, 1000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final c = ControladorAdministracion(api, reloj: () => ahoraAdminPrueba);
  await c.ingresar('admin.ejemplo', 'CLAVE_FICTICIA');
  await t.pumpWidget(
    MaterialApp(
      home: ListenableBuilder(
        listenable: c,
        builder: (context, _) => c.sesion == null
            ? const Text('Sesión terminada')
            : PanelAdministracion(controlador: c),
      ),
    ),
  );
  addTearDown(() async {
    await t.pumpWidget(const SizedBox.shrink());
    c.dispose();
  });
  return c;
}

Future<void> elegirModulo(WidgetTester t, String titulo) async {
  if (find.byType(DropdownButtonFormField<String>).evaluate().isNotEmpty) {
    await t.tap(find.byType(DropdownButtonFormField<String>));
    await t.pumpAndSettle();
    await t.tap(find.text(titulo).last);
  } else {
    await t.tap(find.text(titulo).first);
  }
  await t.pumpAndSettle();
}

Future<void> atras(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await t.pumpAndSettle();
}

Future<ServicioPrueba> ingresarConsulta(WidgetTester t) async {
  final api = ServicioPrueba();
  await t.pumpWidget(NivoraApp(api: api, dispositivo: DispositivoPrueba()));
  addTearDown(() => t.pumpWidget(const SizedBox.shrink()));
  await t.enterText(find.byType(TextFormField).at(0), '0013100390');
  await t.enterText(find.byType(TextFormField).at(1), '01234567');
  await t.ensureVisible(find.text('Consultar mi suministro'));
  await t.tap(find.text('Consultar mi suministro'));
  await t.pumpAndSettle();
  return api;
}

void pruebaRetroceso(String descripcion, WidgetTesterCallback prueba) {
  testWidgets(
    descripcion,
    prueba,
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );
}

void main() {
  var salidasSistema = 0;
  setUp(() {
    salidasSistema = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (llamada) async {
          if (llamada.method == 'SystemNavigator.pop') salidasSistema++;
          return null;
        });
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  for (final ancho in [320.0, 1200.0]) {
    pruebaRetroceso(
      'Atras vuelve de supervision al inicio a $ancho sin salir',
      (t) async {
        final api = AdministracionFalsa();
        final c = await prepararAdmin(t, api, ancho: ancho);
        await elegirModulo(t, 'Supervisión');
        await t.enterText(
          find.widgetWithText(TextField, 'Código de suministro'),
          '13100390',
        );
        await t.ensureVisible(find.text('Consultar incidencias'));
        await t.tap(find.text('Consultar incidencias'));
        await t.pumpAndSettle();
        expect(find.text('Incidencias: sin registros.'), findsOneWidget);
        final sesion = c.sesion;
        await atras(t);
        expect(find.text('Hola, Persona de prueba'), findsOneWidget);
        expect(salidasSistema, 0);
        expect(c.sesion, same(sesion));
        expect(api.cierres, 0);
        if (ancho < 850) {
          final campo = t.state<FormFieldState<String>>(
            find.byType(DropdownButtonFormField<String>),
          );
          expect(campo.value, 'inicio');
        }
        await elegirModulo(t, 'Supervisión');
        expect(
          t
              .widget<TextField>(
                find.widgetWithText(TextField, 'Código de suministro'),
              )
              .controller!
              .text,
          '13100390',
        );
      },
    );
  }

  pruebaRetroceso('Atras descarta formulario y secretos sin enviar cambios', (
    t,
  ) async {
    final api = AdministracionFalsa();
    final c = await prepararAdmin(t, api);
    await elegirModulo(t, 'Administradores');
    await t.tap(find.text('Crear cuenta'));
    await t.pumpAndSettle();
    final campo = find.widgetWithText(TextFormField, 'Tu clave actual');
    await t.ensureVisible(campo);
    await t.enterText(campo, 'CLAVE_FICTICIA_SIN_ENVIAR');
    final consultas = api.llamadas;
    await atras(t);
    expect(find.byType(FormularioAdministrativo), findsNothing);
    expect(find.text('Crear cuenta'), findsOneWidget);
    expect(find.text('Hola, Persona de prueba'), findsNothing);
    expect(api.llamadas, consultas);
    expect(api.cierres, 0);
    expect(salidasSistema, 0);
    expect(c.sesion, isNotNull);
    await t.ensureVisible(find.text('Crear cuenta'));
    await t.tap(find.text('Crear cuenta'));
    await t.pumpAndSettle();
    expect(t.widget<TextFormField>(campo).controller!.text, isEmpty);
  });

  pruebaRetroceso('Atras desde revision cancela la propuesta sin guardarla', (
    t,
  ) async {
    final api = AdministracionFalsa();
    await prepararAdmin(t, api);
    await elegirModulo(t, 'Alertas de consumo');
    await t.tap(find.text('Cambiar evaluación de alertas'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Revisar cambio'));
    await t.tap(find.text('Revisar cambio'));
    await t.pumpAndSettle();
    final consultas = api.llamadas;
    expect(find.text('Confirmar cambio'), findsOneWidget);
    await atras(t);
    expect(find.byType(FormularioAdministrativo), findsNothing);
    expect(find.text('Actualizar consulta'), findsOneWidget);
    expect(api.llamadas, consultas);
    expect(salidasSistema, 0);
  });

  pruebaRetroceso(
    'Atras en inicio pide confirmacion y cancelar conserva sesion',
    (t) async {
      final api = AdministracionFalsa();
      final c = await prepararAdmin(t, api);
      final sesion = c.sesion;
      await atras(t);
      expect(find.text('¿Salir de Nivora?'), findsOneWidget);
      expect(salidasSistema, 0);
      await t.tap(find.text('Seguir en Nivora'));
      await t.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(c.sesion, same(sesion));
      expect(api.cierres, 0);
      expect(salidasSistema, 0);
      await atras(t);
      await atras(t);
      expect(find.byType(AlertDialog), findsNothing);
      expect(c.sesion, same(sesion));
      expect(salidasSistema, 0);
    },
  );

  pruebaRetroceso('salir del sistema solo ocurre al confirmar expresamente', (
    t,
  ) async {
    await prepararAdmin(t, AdministracionFalsa());
    await atras(t);
    expect(salidasSistema, 0);
    await t.tap(find.widgetWithText(FilledButton, 'Salir'));
    await t.pumpAndSettle();
    expect(salidasSistema, 1);
  });

  pruebaRetroceso(
    'Atras durante un cambio confirmado no lo descarta ni duplica',
    (t) async {
      final api = _AdministracionPendiente();
      final c = await prepararAdmin(t, api);
      await elegirModulo(t, 'Alertas de consumo');
      await t.tap(find.text('Cambiar evaluación de alertas'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Revisar cambio'));
      await t.tap(find.text('Revisar cambio'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byType(CheckboxListTile));
      await t.tap(find.byType(CheckboxListTile));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Confirmar cambio'));
      await t.tap(find.text('Confirmar cambio'));
      await t.pump();
      expect(api.cambios, 1);
      await t.binding.handlePopRoute();
      await t.pump();
      expect(find.byType(FormularioAdministrativo), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(salidasSistema, 0);
      api.respuesta.complete(
        DocumentoAdministrativo.desdeJson(
          respuestaAdmin(SolicitudAdministrativa('configurarControlAlertas')),
          SolicitudAdministrativa('configurarControlAlertas'),
        ),
      );
      await t.pumpAndSettle();
      expect(api.cambios, 1);
      expect(find.byType(FormularioAdministrativo), findsNothing);
      expect(c.sesion, isNotNull);
    },
  );

  pruebaRetroceso('Atras no permite eludir el cambio obligatorio de clave', (
    t,
  ) async {
    final api = AdministracionFalsa()..cambio = true;
    final c = await prepararAdmin(t, api);
    await atras(t);
    expect(find.text('¿Salir de Nivora?'), findsOneWidget);
    await t.tap(find.text('Seguir en Nivora'));
    await t.pumpAndSettle();
    expect(find.text('Cambia tu clave para continuar'), findsOneWidget);
    expect(find.text('Hola, Persona de prueba'), findsNothing);
    expect(c.sesion!.cambioClaveRequerido, isTrue);
    expect(salidasSistema, 0);
    expect(api.cierres, 0);
  });

  pruebaRetroceso(
    'Atras en acceso administrativo vuelve al acceso de suministro',
    (t) async {
      await t.pumpWidget(
        NivoraApp(
          api: ApiNivora(Uri.parse('http://127.0.0.1:8082'), desarrollo: true),
          dispositivo: DispositivoPrueba(),
        ),
      );
      addTearDown(() => t.pumpWidget(const SizedBox.shrink()));
      await t.ensureVisible(find.text('Soy administrador'));
      await t.tap(find.text('Soy administrador'));
      await t.pumpAndSettle();
      await atras(t);
      expect(find.text('Consulta tu suministro'), findsOneWidget);
      expect(salidasSistema, 0);
    },
  );

  pruebaRetroceso(
    'Atrás pasa por Análisis y vuelve a Consumo sin cerrar sesión',
    (t) async {
      final api = await ingresarConsulta(t);
      await t.tap(find.text('Análisis'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Historial mensual'));
      await t.tap(find.text('Historial mensual'));
      await t.pumpAndSettle();
      expect(find.text('Tus meses anteriores'), findsOneWidget);
      await atras(t);
      expect(find.text('Análisis de consumo'), findsOneWidget);
      await atras(t);
      expect(find.text('Tu consumo actual'), findsOneWidget);
      expect(api.ingresos, 1);
      expect(api.salidas, 0);
      expect(salidasSistema, 0);
      await t.tap(find.text('Análisis'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Historial mensual'));
      await t.tap(find.text('Historial mensual'));
      await t.pumpAndSettle();
      expect(api.consultasHistorial, 1);
    },
  );

  pruebaRetroceso(
    'Atras en consumo actual permite seguir sin cerrar la sesion',
    (t) async {
      final api = await ingresarConsulta(t);
      await atras(t);
      expect(find.text('¿Salir de Nivora?'), findsOneWidget);
      await t.tap(find.text('Seguir en Nivora'));
      await t.pumpAndSettle();
      expect(find.text('Hola, Persona de prueba'), findsOneWidget);
      expect(api.ingresos, 1);
      expect(api.salidas, 0);
      expect(salidasSistema, 0);
    },
  );
}
