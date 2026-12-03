import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nivora_frontend/src/controlador_administracion.dart';
import 'package:nivora_frontend/src/pantalla_administracion.dart';

import 'datos_administracion_prueba.dart';

Future<void> elegirModuloSupervision(
  WidgetTester t,
  String etiqueta,
  double ancho,
) async {
  if (ancho < 850) {
    await t.tap(find.byType(DropdownButtonFormField<String>));
    await t.pumpAndSettle();
    await t.tap(find.text(etiqueta).last);
  } else {
    await t.tap(find.text(etiqueta).first);
  }
  await t.pumpAndSettle();
}

Future<AdministracionFalsa> prepararSupervision(
  WidgetTester t,
  double ancho,
) async {
  t.view.physicalSize = Size(ancho, 1000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final api = AdministracionFalsa();
  final c = ControladorAdministracion(api, reloj: () => ahoraAdminPrueba);
  addTearDown(c.dispose);
  await c.ingresar('admin.ejemplo', 'clave');
  await t.pumpWidget(
    MaterialApp(
      home: ListenableBuilder(
        listenable: c,
        builder: (context, _) => PanelAdministracion(controlador: c),
      ),
    ),
  );
  await elegirModuloSupervision(t, 'Supervisión', ancho);
  await t.enterText(
    find.widgetWithText(TextField, 'Código de suministro'),
    '13100390',
  );
  return api;
}

void main() {
  for (final recurso in ['lecturas', 'recibos']) {
    testWidgets(
      'consultar incidencias despues de $recurso y volver conserva el recurso del reintento',
      (t) async {
        final api = await prepararSupervision(t, 1200);
        await t.tap(find.text('Consultar $recurso'));
        await t.pumpAndSettle();
        expect(
          api.ultima?.operacion,
          recurso == 'lecturas' ? 'supervisarLecturas' : 'supervisarRecibos',
        );
        await t.tap(find.text('Consultar incidencias'));
        await t.pumpAndSettle();
        expect(api.ultima?.operacion, 'consultarIncidenciasIntegracion');
        expect(find.text('Incidencias: sin registros.'), findsOneWidget);
        expect(find.textContaining('Revisa el código'), findsNothing);
        expect(find.textContaining('Lecturas guardadas:'), findsNothing);
        expect(find.textContaining('Recibos guardados:'), findsNothing);
        expect(find.text('Programar reintento'), findsNothing);
        await t.tap(find.text('Consultar $recurso'));
        await t.pumpAndSettle();
        await t.tap(find.text('Programar reintento'));
        await t.pumpAndSettle();
        expect(find.text('Programar reintento de $recurso'), findsOneWidget);
        expect(find.textContaining('Revisa el código'), findsNothing);
        expect(t.takeException(), null);
        await t.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets(
    'consultar incidencias en movil no bloquea la consulta posterior de tarifas',
    (t) async {
      final api = await prepararSupervision(t, 320);
      await t.ensureVisible(find.text('Consultar incidencias'));
      await t.tap(find.text('Consultar incidencias'));
      await t.pumpAndSettle();
      expect(api.ultima?.operacion, 'consultarIncidenciasIntegracion');
      await elegirModuloSupervision(t, 'Tarifas', 320);
      expect(api.ultima?.operacion, 'consultarTarifasSuministro');
      expect(find.textContaining('Revisa el código'), findsNothing);
      expect(find.text('Consulta del suministro 13100390'), findsOneWidget);
      expect(t.takeException(), null);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
