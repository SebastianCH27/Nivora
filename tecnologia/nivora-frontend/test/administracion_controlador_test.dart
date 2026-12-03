import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nivora_frontend/src/api_nivora.dart';
import 'package:nivora_frontend/src/controlador_administracion.dart';

import 'datos_administracion_prueba.dart';

class ApiDemorada extends AdministracionFalsa {
  Completer<DocumentoAdministrativo>? pendiente;
  @override
  Future<DocumentoAdministrativo> ejecutarAdministracion(
    SesionAdministrativa s,
    SolicitudAdministrativa q, {
    Map<String, Object?>? datos,
  }) async {
    if (pendiente != null) return pendiente!.future;
    return super.ejecutarAdministracion(s, q, datos: datos);
  }
}

void main() {
  late AdministracionFalsa api;
  late ControladorAdministracion c;
  late DateTime hora;
  setUp(() {
    hora = ahoraAdminPrueba;
    api = AdministracionFalsa();
    c = ControladorAdministracion(api, reloj: () => hora);
  });
  tearDown(() => c.dispose());
  test(
    'sesion con cambio obligatorio solo admite cambiar su propia clave',
    () async {
      api.cambio = true;
      await c.ingresar('admin.ejemplo', 'clave');
      await c.consultar(SolicitudAdministrativa('listarAdministradores'));
      expect(c.documento, null);
      expect(api.llamadas, 0);
      expect(c.sesion!.cambioClaveRequerido, true);
      final ok = await c.modificar(
        SolicitudAdministrativa('cambiarClavePropia'),
        {
          'claveActual': 'anterior',
          'claveNueva': 'una clave nueva suficientemente larga',
        },
      );
      expect(ok, true);
      expect(c.sesion, null);
      expect(c.mensaje, contains('Ingresa'));
    },
  );
  test('403 actualiza permisos, oculta datos y no confirma cambios', () async {
    await c.ingresar('admin.ejemplo', 'clave');
    await c.consultar(SolicitudAdministrativa('listarAdministradores'));
    expect(c.documento, isNotNull);
    api.gestor = false;
    await c.consultar(SolicitudAdministrativa('listarAdministradores'));
    expect(c.documento, null);
    expect(c.consulta, null);
    expect(c.sesion!.permite('GESTIONAR_ADMINISTRADORES'), false);
  });
  test('401 limpia la sesion y los datos anteriores', () async {
    await c.ingresar('admin.ejemplo', 'clave');
    await c.consultar(SolicitudAdministrativa('listarAdministradores'));
    api.fallo = const FalloApi('caducada', estado: 401);
    await c.consultar(SolicitudAdministrativa('listarAdministradores'));
    expect(c.sesion, null);
    expect(c.documento, null);
    expect(c.mensaje, contains('terminó'));
  });
  test(
    'inactividad local impide nuevas consultas sin renovar silenciosamente',
    () async {
      await c.ingresar('admin.ejemplo', 'clave');
      hora = hora.add(const Duration(minutes: 16));
      await c.consultar(SolicitudAdministrativa('listarAdministradores'));
      expect(c.sesion, null);
      expect(api.llamadas, 0);
    },
  );
  test('429 bloquea intentos hasta el plazo del servidor', () async {
    api.fallo = const FalloApi(
      'espera',
      estado: 429,
      reintentarEn: Duration(seconds: 17),
    );
    expect(await c.ingresar('admin.ejemplo', 'clave'), false);
    expect(c.segundosEspera, 17);
    api.fallo = null;
    expect(await c.ingresar('admin.ejemplo', 'clave'), false);
    hora = hora.add(const Duration(seconds: 17));
    expect(await c.ingresar('admin.ejemplo', 'clave'), true);
  });
  test('sesion revocada por un cambio propio vuelve al acceso', () async {
    await c.ingresar('admin.ejemplo', 'clave');
    await c.modificar(SolicitudAdministrativa('cambiarClavePropia'), {
      'claveActual': 'anterior',
      'claveNueva': 'nueva clave de prueba con longitud',
    });
    expect(c.sesion, null);
    expect(c.documento, null);
    expect(c.mensaje, contains('cambio se guardó'));
  });
  test(
    'conflicto no se convierte en exito ni reintenta una escritura',
    () async {
      await c.ingresar('admin.ejemplo', 'clave');
      api.fallo = const FalloApi('actualiza', estado: 409);
      expect(
        await c.modificar(SolicitudAdministrativa('configurarControlAlertas'), {
          'habilitada': false,
        }),
        false,
      );
      expect(c.mensaje, null);
      expect(c.aviso, 'actualiza');
    },
  );
  test('202 indica programacion y nunca sincronizacion terminada', () async {
    await c.ingresar('admin.ejemplo', 'clave');
    expect(
      await c.modificar(
        SolicitudAdministrativa(
          'programarReintentoIntegracion',
          codigo: '13100390',
        ),
        null,
      ),
      true,
    );
    expect(c.mensaje, contains('todavía debe ejecutarse'));
  });
  test('respuesta tardia tras salir no recupera datos ni sesion', () async {
    final lenta = ApiDemorada();
    final ctrl = ControladorAdministracion(lenta, reloj: () => hora);
    addTearDown(ctrl.dispose);
    await ctrl.ingresar('admin.ejemplo', 'clave');
    lenta.pendiente = Completer<DocumentoAdministrativo>();
    final q = SolicitudAdministrativa('listarAdministradores');
    final consulta = ctrl.consultar(q);
    await Future<void>.delayed(Duration.zero);
    await ctrl.salir();
    expect(ctrl.sesion, null);
    lenta.pendiente!.complete(
      DocumentoAdministrativo.desdeJson(respuestaAdmin(q), q),
    );
    await consulta;
    expect(ctrl.sesion, null);
    expect(ctrl.documento, null);
    expect(lenta.cierres, 1);
  });
  test('un error al cerrar no afirma revocacion remota', () async {
    final f = ApiCerrarFalla();
    final ctrl = ControladorAdministracion(f, reloj: () => hora);
    addTearDown(ctrl.dispose);
    await ctrl.ingresar('admin.ejemplo', 'clave');
    await ctrl.salir();
    expect(ctrl.sesion, null);
    expect(ctrl.mensaje, contains('No se confirmó'));
  });
}

class ApiCerrarFalla extends AdministracionFalsa {
  @override
  Future<void> cerrarAdministracion(SesionAdministrativa s) async =>
      throw const FalloApi('conexion', estado: 503);
}
