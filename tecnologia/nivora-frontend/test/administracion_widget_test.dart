import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nivora_frontend/src/api_nivora.dart';
import 'package:nivora_frontend/src/aplicacion.dart';
import 'package:nivora_frontend/src/controlador_administracion.dart';
import 'package:nivora_frontend/src/pantalla_administracion.dart';

import 'datos_administracion_prueba.dart';

Finder campoAdmin(String etiqueta) =>
    find.widgetWithText(TextFormField, etiqueta);
Future<void> elegir(
  WidgetTester t,
  String seccion, {
  required bool movil,
}) async {
  if (movil) {
    await t.tap(find.byType(DropdownButtonFormField<String>));
    await t.pumpAndSettle();
    await t.tap(find.text(seccion).last);
  } else {
    await t.tap(find.text(seccion).first);
  }
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
    'acceso administrativo aparece junto al acceso de consulta y permite volver',
    (t) async {
      await t.pumpWidget(
        NivoraApp(
          api: ApiNivora(Uri.parse('http://127.0.0.1:8082'), desarrollo: true),
        ),
      );
      await t.ensureVisible(find.text('Soy administrador'));
      await t.tap(find.text('Soy administrador'));
      await t.pumpAndSettle();
      expect(find.text('Administración de Nivora'), findsOneWidget);
      expect(campoAdmin('Clave administrativa'), findsOneWidget);
      await t.ensureVisible(find.text('Volver a consulta'));
      await t.tap(find.text('Volver a consulta'));
      await t.pumpAndSettle();
      expect(find.text('Consulta tu suministro'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
  for (final ancho in [320.0, 1200.0]) {
    testWidgets('todas las secciones a $ancho sin desbordamientos', (t) async {
      t.view.physicalSize = Size(ancho, 900);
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
            builder: (ctx, _) => c.sesion == null
                ? const Text('Sesión cerrada')
                : PanelAdministracion(controlador: c),
          ),
        ),
      );
      for (final modulo in [
        'Administradores',
        'Suministros y accesos',
        'Supervisión',
        'Tarifas',
        'Calendario mensual',
        'Alertas de consumo',
        'Mi clave',
      ]) {
        await elegir(t, modulo, movil: ancho < 850);
        expect(t.takeException(), null, reason: modulo);
      }
      await t.pumpWidget(const SizedBox.shrink());
    });
  }
  testWidgets('cuenta sin gestion no muestra administradores', (t) async {
    final api = AdministracionFalsa()..gestor = false;
    final c = ControladorAdministracion(api, reloj: () => ahoraAdminPrueba);
    addTearDown(c.dispose);
    await c.ingresar('admin.ejemplo', 'clave');
    await t.pumpWidget(MaterialApp(home: PanelAdministracion(controlador: c)));
    expect(find.text('Administradores'), findsNothing);
    expect(find.text('Tarifas'), findsWidgets);
    await t.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
    'cambio obligatorio muestra solo clave y mantiene ocultos los secretos',
    (t) async {
      final api = AdministracionFalsa()..cambio = true;
      final c = ControladorAdministracion(api, reloj: () => ahoraAdminPrueba);
      addTearDown(c.dispose);
      await c.ingresar('admin.ejemplo', 'clave');
      await t.pumpWidget(
        MaterialApp(home: PanelAdministracion(controlador: c)),
      );
      expect(find.text('Cambia tu clave para continuar'), findsOneWidget);
      expect(find.text('Crear cuenta'), findsNothing);
      expect(
        t
            .widget<TextField>(
              find.descendant(
                of: campoAdmin('Tu clave actual'),
                matching: find.byType(TextField),
              ),
            )
            .obscureText,
        true,
      );
      expect(
        t
            .widget<TextField>(
              find.descendant(
                of: campoAdmin('Tu nueva clave'),
                matching: find.byType(TextField),
              ),
            )
            .obscureText,
        true,
      );
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'crear cuenta exige revisar y confirmar; no presenta claves en resumen',
    (t) async {
      t.view.physicalSize = const Size(1200, 1200);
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
      await elegir(t, 'Administradores', movil: false);
      await t.tap(find.text('Crear cuenta'));
      await t.pumpAndSettle();
      for (final e in {
        'Usuario': 'nuevo.admin',
        'Nombre': 'Persona nueva',
        'Clave inicial de la cuenta': 'CLAVE_NUEVA_FICTICIA_123',
        'Tu clave actual': 'CLAVE_ACTUAL_FICTICIA',
        'Repite la clave nueva': 'CLAVE_NUEVA_FICTICIA_123',
      }.entries) {
        await t.ensureVisible(campoAdmin(e.key));
        await t.enterText(campoAdmin(e.key), e.value);
      }
      await t.ensureVisible(find.text('Revisar cambio'));
      await t.tap(find.text('Revisar cambio'));
      await t.pumpAndSettle();
      expect(find.text('CLAVE_NUEVA_FICTICIA_123'), findsNothing);
      expect(find.text('CLAVE_ACTUAL_FICTICIA'), findsNothing);
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Confirmar cambio'),
            )
            .onPressed,
        null,
      );
      final casilla = find.byType(CheckboxListTile);
      await t.ensureVisible(casilla);
      await t.tap(casilla);
      await t.pumpAndSettle();
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Confirmar cambio'),
            )
            .onPressed,
        isNotNull,
      );
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'tarifa usa tramos editables sin editor JSON y conserva revision consultada',
    (t) async {
      t.view.physicalSize = const Size(1200, 1100);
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
      await elegir(t, 'Tarifas', movil: false);
      await t.enterText(
        find.widgetWithText(TextField, 'Código de suministro'),
        '13100390',
      );
      await t.tap(find.text('Consultar tarifas'));
      await t.pumpAndSettle();
      await t.tap(find.text('Publicar asignación'));
      await t.pumpAndSettle();
      expect(find.text('Revisión consultada: 0'), findsOneWidget);
      expect(campoAdmin('Desde (m³)'), findsOneWidget);
      expect(campoAdmin('Agua por m³ (S/)'), findsOneWidget);
      expect(find.textContaining('JSON'), findsNothing);
      expect(t.takeException(), null);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets('texto ampliado en movil mantiene opciones usables', (t) async {
    t.view.physicalSize = const Size(320, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final api = AdministracionFalsa();
    final c = ControladorAdministracion(api, reloj: () => ahoraAdminPrueba);
    addTearDown(c.dispose);
    await c.ingresar('admin.ejemplo', 'clave');
    await t.pumpWidget(
      MaterialApp(
        builder: (ctx, child) => MediaQuery(
          data: MediaQuery.of(ctx).copyWith(textScaler: TextScaler.linear(1.7)),
          child: child!,
        ),
        home: PanelAdministracion(controlador: c),
      ),
    );
    expect(t.takeException(), null);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
