import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nivora_frontend/src/api_nivora.dart';
import 'package:nivora_frontend/src/controlador_administracion.dart';
import 'package:nivora_frontend/src/pantalla_administracion.dart';

import 'datos_administracion_prueba.dart';

void main() {
  test(
    'el DNI administrativo conserva ocho digitos y rechaza datos incompletos',
    () {
      final q = SolicitudAdministrativa(
        'consultarAccesosSuministro',
        codigo: '13100390',
      );
      final documento = DocumentoAdministrativo.desdeJson(respuestaAdmin(q), q);
      expect((documento.datos['accesos'] as List).single['dni'], '00001234');
      for (final invalido in <Object?>[
        '******34',
        '1234',
        '123456789',
        '12A45678',
        12345678,
        null,
      ]) {
        final datos = respuestaAdmin(q);
        final registro = Map<String, dynamic>.from(
          (datos['accesos'] as List).single as Map,
        );
        registro['dni'] = invalido;
        datos['accesos'] = [registro];
        expect(
          () => DocumentoAdministrativo.desdeJson(datos, q),
          throwsFormatException,
        );
      }
      final datos = respuestaAdmin(q);
      final registro = Map<String, dynamic>.from(
        (datos['accesos'] as List).single as Map,
      )..remove('dni');
      datos['accesos'] = [registro];
      expect(
        () => DocumentoAdministrativo.desdeJson(datos, q),
        throwsFormatException,
      );
    },
  );

  test('consultar DNI requiere el permiso de accesos y el cambio de clave completo', () {
    final q = SolicitudAdministrativa(
      'consultarAccesosSuministro',
      codigo: '13100390',
    );
    expect(q.autorizada(sesionAdmin()), true);
    expect(q.autorizada(sesionAdmin(gestor: false)), true);
    expect(q.autorizada(sesionAdmin(cambio: true)), false);
    final inicio = inicioAdmin();
    (inicio['sesion']['permisos'] as List).remove('CONSULTAR_ACCESOS');
    expect(q.autorizada(SesionAdministrativa.inicio(inicio)), false);
  });

  for (final ancho in [320.0, 1200.0]) {
    testWidgets('accesos presenta el DNI completo en pantalla de $ancho', (
      t,
    ) async {
      t.view.physicalSize = Size(ancho, 1000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final c = ControladorAdministracion(
        AdministracionFalsa(),
        reloj: () => ahoraAdminPrueba,
      );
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
      if (ancho < 850) {
        await t.tap(find.byType(DropdownButtonFormField<String>));
        await t.pumpAndSettle();
        await t.tap(find.text('Suministros y accesos').last);
      } else {
        await t.tap(find.text('Suministros y accesos').first);
      }
      await t.pumpAndSettle();
      await t.enterText(
        find.widgetWithText(TextField, 'Código de suministro'),
        '13100390',
      );
      await t.ensureVisible(find.text('Consultar accesos'));
      await t.tap(find.text('Consultar accesos'));
      await t.pumpAndSettle();
      expect(find.textContaining('DNI: 00001234'), findsOneWidget);
      expect(find.textContaining('DNI protegido'), findsNothing);
      expect(t.takeException(), null);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }
}
