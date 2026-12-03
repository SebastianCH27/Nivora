import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nivora_frontend/src/api_nivora.dart';
import 'package:nivora_frontend/src/controlador_administracion.dart';
import 'package:nivora_frontend/src/pantalla_administracion.dart';
import 'package:nivora_frontend/src/vista_datos_administrativos.dart';

import 'datos_administracion_prueba.dart';

void main() {
  test('auditoria historica acepta actor nulo y conserva los dos eventos', () {
    final q = SolicitudAdministrativa(
      'consultarAuditoriaAdministrador',
      usuario: 'admin.ejemplo',
    );
    final d = DocumentoAdministrativo.desdeJson(auditoriaInicial(), q);
    final eventos = d.datos['eventos'] as List;
    expect(eventos.length, 2);
    expect(eventos.first['actorUsuario'], null);
    expect(eventos.first['operacion'], 'CREACION_INICIAL');
    expect(eventos.last['actorUsuario'], 'admin.ejemplo');
  });
  test('el actor permite texto o nulo, pero rechaza otros tipos y la ausencia del campo', () {
    final q = SolicitudAdministrativa(
      'consultarAuditoriaAdministrador',
      usuario: 'admin.ejemplo',
    );
    for (final actor in <Object>[42, false, <String>[], <String, Object>{}]) {
      final d = auditoriaInicial();
      (d['eventos'] as List).first['actorUsuario'] = actor;
      expect(
        () => DocumentoAdministrativo.desdeJson(d, q),
        throwsFormatException,
      );
    }
    final d = auditoriaInicial();
    ((d['eventos'] as List).first as Map).remove('actorUsuario');
    expect(
      () => DocumentoAdministrativo.desdeJson(d, q),
      throwsFormatException,
    );
  });
  test('cuentas, auditoria, clave y reglas globales no heredan un suministro anterior', () {
    for (final op in [
      'listarAdministradores',
      'consultarAdministrador',
      'consultarAuditoriaAdministrador',
      'crearAdministrador',
      'cambiarEstadoAdministrador',
      'cambiarPermisoAdministrador',
      'restablecerClaveAdministrador',
      'cambiarClavePropia',
      'consultarCalendarioMensual',
      'consultarControlAlertas',
    ]) {
      final q = SolicitudAdministrativa(
        op,
        codigo: '13100390',
        usuario: 'admin.ejemplo',
      );
      expect(q.codigo, isEmpty, reason: op);
      expect(q.ruta, isNot(contains('13100390')), reason: op);
    }
  });
  test('las consultas por suministro conservan el codigo real de su ruta', () {
    for (final op in [
      'consultarAccesosSuministro',
      'consultarTarifasSuministro',
      'consultarRevisionTarifaria',
      'supervisarLecturas',
      'supervisarRecibos',
      'consultarIncidenciasIntegracion',
    ]) {
      final q = SolicitudAdministrativa(op, codigo: '13100390', revision: '1');
      expect(q.codigo, '13100390');
      expect(q.ruta, contains('/suministros/13100390/'));
    }
  });
  testWidgets(
    'un evento sin actor se presenta sin inventar el nombre de una persona',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: DatosAdministrativos(datos: auditoriaInicial()),
            ),
          ),
        ),
      );
      expect(find.textContaining('Sin actor registrado'), findsOneWidget);
      expect(find.textContaining('creacion inicial'), findsOneWidget);
      expect(t.takeException(), null);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'pasar de accesos de suministro a la ficha de una cuenta retira el rotulo anterior',
    (t) async {
      t.view.physicalSize = const Size(1200, 1000);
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
            builder: (ctx, _) => PanelAdministracion(controlador: c),
          ),
        ),
      );
      await t.tap(find.text('Suministros y accesos').first);
      await t.pumpAndSettle();
      await t.enterText(
        find.widgetWithText(TextField, 'Código de suministro'),
        '13100390',
      );
      await t.tap(find.text('Consultar accesos'));
      await t.pumpAndSettle();
      expect(find.text('Consulta del suministro 13100390'), findsOneWidget);
      await t.tap(find.text('Administradores').first);
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('Ver cuenta admin.ejemplo'));
      await t.tap(find.text('Ver cuenta admin.ejemplo'));
      await t.pumpAndSettle();
      expect(find.text('Cuenta consultada: admin.ejemplo'), findsOneWidget);
      expect(find.text('Consulta del suministro 13100390'), findsNothing);
      expect(t.takeException(), null);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
