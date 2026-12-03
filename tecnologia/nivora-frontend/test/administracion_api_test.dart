import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nivora_frontend/src/api_nivora.dart';

import 'datos_administracion_prueba.dart';

void main() {
  group('contrato administrativo', () {
    test('rol, token, permisos y fechas estrictos; la credencial no sale por toString', () {
      final s = sesionAdmin();
      expect(s.permite('GESTIONAR_ADMINISTRADORES'), true);
      expect(s.toString(), isNot(contains(tokenAdminPrueba)));
      for (final cambio in <void Function(Map<String, dynamic>)>[
        (d) => d['tipoToken'] = 'Basic',
        (d) => d['token'] = 'nc_$tokenAdminPrueba',
        (d) => d['sesion']['rol'] = 'CONSULTA',
        (d) => d['sesion']['cambioClaveRequerido'] = 'false',
        (d) => d['sesion']['permisos'] = ['PERMISO_INVENTADO'],
        (d) => d['sesion']['permisos'] = [
          'GESTIONAR_ALERTAS',
          'GESTIONAR_ALERTAS',
        ],
        (d) => d['sesion']['inactivaHasta'] = '2026-12-03T08:00:00Z',
        (d) => d['sesion']['creadaEn'] = '2026-02-30T09:00:00Z',
      ]) {
        final d = inicioAdmin();
        cambio(d);
        expect(() => SesionAdministrativa.inicio(d), throwsFormatException);
      }
      expect(sesionAdmin(cambio: true).permisos, isEmpty);
      expect(
        SolicitudAdministrativa('cambiarClavePropia')
            .autorizada(sesionAdmin(cambio: true)),
        true,
      );
    });
    test(
      'ruta no acepta usuario, suministro o revision que cambien el destino',
      () {
        expect(
          () => SolicitudAdministrativa(
            'consultarAdministrador',
            usuario: '../sesion',
          ),
          throwsFormatException,
        );
        expect(
          () => SolicitudAdministrativa(
            'supervisarLecturas',
            codigo: 'https://otro',
          ),
          throwsFormatException,
        );
        expect(
          () => SolicitudAdministrativa(
            'consultarRevisionTarifaria',
            codigo: '1',
            revision: '0',
          ),
          throwsFormatException,
        );
        expect(
          () => SolicitudAdministrativa('operacionInventada'),
          throwsFormatException,
        );
        expect(
          () => SolicitudAdministrativa('listarAdministradores', limite: 101),
          throwsFormatException,
        );
      },
    );
    test('respuesta de otro suministro o pagina sin cursor no se muestra como propia', () {
      final q = SolicitudAdministrativa('supervisarLecturas', codigo: '1');
      final d = respuestaAdmin(q)..['codigoSuministro'] = '2';
      expect(
        () => DocumentoAdministrativo.desdeJson(d, q),
        throwsFormatException,
      );
      expect(
        () => DocumentoAdministrativo.desdeJson({
          'administradores': <Object>[],
          'hayMas': true,
          'siguienteDespuesDe': null,
        }, SolicitudAdministrativa('listarAdministradores')),
        throwsFormatException,
      );
    });
    test(
      'importes y tipos de formularios respetan el contrato sin redondear',
      () {
        final e = esquemaAdministrativo(
          operacionContratoAdmin('publicarTarifaSuministro')['request']
              as Map<String, dynamic>,
        );
        final props = e['properties'] as Map<String, dynamic>;
        expect(
          validarContratoAdmin(
            1.23,
            props['cargoFijo'] as Map<String, dynamic>,
          ),
          true,
        );
        expect(
          validarContratoAdmin(
            1.234,
            props['cargoFijo'] as Map<String, dynamic>,
          ),
          false,
        );
        expect(
          validarContratoAdmin(
            '1.23',
            props['cargoFijo'] as Map<String, dynamic>,
          ),
          false,
        );
        expect(
          validarContratoAdmin(
            1.0,
            props['versionTarifa'] as Map<String, dynamic>,
          ),
          false,
        );
        expect(multiploDecimalAdmin(0.0001, 0.0001), true);
        expect(multiploDecimalAdmin(0.00001, 0.0001), false);
      },
    );
  });
  group('HTTP administrativo real local', () {
    late HttpServer server;
    late ApiNivora api;
    final capturas = <Map<String, dynamic>>[];
    int? rechazo;
    Object? sustituir;
    String? nuevoDestino;
    setUp(() async {
      capturas.clear();
      rechazo = null;
      sustituir = null;
      nuevoDestino = null;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      api = ApiNivora(
        Uri.parse('http://127.0.0.1:${server.port}'),
        desarrollo: true,
      );
      server.listen((r) async {
        final texto = await utf8.decoder.bind(r).join();
        capturas.add({
          'metodo': r.method,
          'ruta': r.uri.path,
          'query': r.uri.queryParameters,
          'auth': r.headers.value('authorization'),
          'cuerpo': texto,
        });
        r.response.headers.contentType = ContentType.json;
        if (rechazo != null) {
          r.response.statusCode = rechazo!;
          r.response.headers.set('Retry-After', '17');
          if (nuevoDestino != null) {
            r.response.headers.set('Location', nuevoDestino!);
          }
          r.response.write('{"detail":"DATOS_PRIVADOS_FICTICIOS"}');
          await r.response.close();
          return;
        }
        Object? datos;
        if (r.uri.path.endsWith('/sesiones')) {
          r.response.statusCode = 201;
          datos = inicioAdmin();
        } else if (r.uri.path.endsWith('/sesion')) {
          r.response.statusCode = r.method == 'DELETE' ? 204 : 200;
          datos = metadatosAdmin();
        } else {
          final ruta = r.uri.path;
          late SolicitudAdministrativa q;
          if (ruta.endsWith('/sesion/clave')) {
            q = SolicitudAdministrativa('cambiarClavePropia');
          } else if (ruta.endsWith('/administradores')) {
            q = SolicitudAdministrativa(
              r.method == 'POST'
                  ? 'crearAdministrador'
                  : 'listarAdministradores',
            );
          } else if (ruta.contains('/administradores/')) {
            final partes = ruta.split('/');
            final u = partes[5];
            final tail = partes.last;
            q = SolicitudAdministrativa(switch (tail) {
              'auditoria' => 'consultarAuditoriaAdministrador',
              'estado' => 'cambiarEstadoAdministrador',
              'permisos' => 'cambiarPermisoAdministrador',
              'clave' => 'restablecerClaveAdministrador',
              _ => 'consultarAdministrador',
            }, usuario: u);
          } else if (ruta.endsWith('/periodos-mensuales')) {
            q = SolicitudAdministrativa(
              r.method == 'PUT'
                  ? 'publicarReglaMensual'
                  : 'consultarCalendarioMensual',
            );
          } else if (ruta.endsWith('/alertas-consumo')) {
            q = SolicitudAdministrativa(
              r.method == 'PUT'
                  ? 'configurarControlAlertas'
                  : 'consultarControlAlertas',
            );
          } else if (ruta.endsWith('/suministros')) {
            q = SolicitudAdministrativa('listarSuministrosRegistrados');
          } else {
            final partes = ruta.split('/');
            final codigo = partes[5];
            final tail = partes.last;
            q = SolicitudAdministrativa(
              switch (tail) {
                'accesos' => 'consultarAccesosSuministro',
                'lecturas' => 'supervisarLecturas',
                'recibos' => 'supervisarRecibos',
                'incidencias' => 'consultarIncidenciasIntegracion',
                'reintentos' => 'programarReintentoIntegracion',
                'tarifas' =>
                  r.method == 'PUT'
                      ? 'publicarTarifaSuministro'
                      : 'consultarTarifasSuministro',
                _ => 'consultarRevisionTarifaria',
              },
              codigo: codigo,
              revision: '1',
              recurso: ruta.contains('/recibos/') ? 'recibos' : 'lecturas',
            );
          }
          if (q.operacion == 'crearAdministrador') {
            q = SolicitudAdministrativa(
              'crearAdministrador',
              usuario:
                  (jsonDecode(texto) as Map<String, dynamic>)['usuario']
                      as String,
            );
          }
          r.response.statusCode = q.estado;
          datos = respuestaAdmin(q);
        }
        if (r.response.statusCode != 204) {
          r.response.write(jsonEncode(sustituir ?? datos));
        }
        await r.response.close();
      });
    });
    tearDown(() async {
      await server.close(force: true);
    });
    test(
      'inicio compara clave exacta, cuerpo estricto y sin Bearer de consulta',
      () async {
        final s = await api.ingresarAdministracion(
          'admin.ejemplo',
          ' clave exacta de prueba ',
        );
        expect(s.usuario, 'admin.ejemplo');
        expect(capturas.single['auth'], null);
        expect(
          capturas.single['ruta'],
          '/api/v1/acceso/administradores/sesiones',
        );
        expect(jsonDecode(capturas.single['cuerpo'] as String), {
          'usuario': 'admin.ejemplo',
          'clave': ' clave exacta de prueba ',
        });
        await api.verificarAdministracion(s);
        expect(capturas.last['auth'], 'Bearer $tokenAdminPrueba');
        await api.cerrarAdministracion(s);
        expect(capturas.last['metodo'], 'DELETE');
        expect(capturas.last['cuerpo'], '');
      },
    );
    for (final codigo in [400, 401, 403, 404, 409, 429, 503]) {
      test('HTTP $codigo no publica el cuerpo de error', () async {
        rechazo = codigo;
        try {
          await api.ingresarAdministracion('admin.ejemplo', 'clave');
          fail('debia fallar');
        } on FalloApi catch (e) {
          expect(e.estado, codigo);
          expect(e.toString(), isNot(contains('DATOS_PRIVADOS')));
          if (codigo == 429) {
            expect(e.reintentarEn, const Duration(seconds: 17));
          }
        }
      });
    }
    test('redireccion no recibe credenciales', () async {
      rechazo = 302;
      nuevoDestino = 'http://127.0.0.1:${server.port}/destino-ajeno';
      await expectLater(
        api.ingresarAdministracion('admin.ejemplo', 'clave'),
        throwsA(isA<FalloApi>()),
      );
      expect(capturas.length, 1);
    });
    final consultas = {
      'listarAdministradores': '/api/v1/administracion/administradores',
      'consultarAdministrador':
          '/api/v1/administracion/administradores/admin.ejemplo',
      'consultarAuditoriaAdministrador':
          '/api/v1/administracion/administradores/admin.ejemplo/auditoria',
      'listarSuministrosRegistrados': '/api/v1/administracion/suministros',
      'consultarAccesosSuministro':
          '/api/v1/administracion/suministros/13100390/accesos',
      'consultarTarifasSuministro':
          '/api/v1/administracion/suministros/13100390/tarifas',
      'consultarRevisionTarifaria':
          '/api/v1/administracion/suministros/13100390/tarifas/revisiones/1',
      'consultarCalendarioMensual': '/api/v1/administracion/periodos-mensuales',
      'consultarControlAlertas':
          '/api/v1/administracion/notificaciones/alertas-consumo',
      'supervisarLecturas': '/api/v1/supervision/suministros/13100390/lecturas',
      'supervisarRecibos': '/api/v1/supervision/suministros/13100390/recibos',
      'consultarIncidenciasIntegracion':
          '/api/v1/supervision/suministros/13100390/incidencias',
    };
    for (final e in consultas.entries) {
      test('consulta ${e.key} usa su ruta, permiso y contrato', () async {
        final q = SolicitudAdministrativa(
          e.key,
          codigo: '13100390',
          usuario: 'admin.ejemplo',
          revision: '1',
        );
        final r = await api.ejecutarAdministracion(sesionAdmin(), q);
        expect(r.datos, isNotEmpty);
        expect(capturas.single['ruta'], e.value);
        expect(capturas.single['metodo'], 'GET');
        expect(capturas.single['cuerpo'], '');
        expect(capturas.single['auth'], 'Bearer $tokenAdminPrueba');
      });
    }
    final cambios = <String, Map<String, Object?>?>{
      'cambiarClavePropia': {
        'claveActual': 'anterior',
        'claveNueva': 'nueva clave segura de prueba',
      },
      'crearAdministrador': {
        'usuario': 'nuevo.admin',
        'nombre': 'Persona nueva',
        'claveInicial': 'clave inicial segura de prueba',
        'claveActual': 'anterior',
        'gestionarAdministradores': false,
      },
      'cambiarEstadoAdministrador': {
        'activa': false,
        'claveActual': 'anterior',
      },
      'cambiarPermisoAdministrador': {
        'gestionarAdministradores': false,
        'claveActual': 'anterior',
      },
      'restablecerClaveAdministrador': {
        'claveTemporal': 'clave temporal segura de prueba',
        'claveActual': 'anterior',
      },
      'publicarReglaMensual': {
        'revisionEsperada': '0',
        'desde': '2027-01',
        'diaInicio': 5,
      },
      'configurarControlAlertas': {'habilitada': false},
      'publicarTarifaSuministro': {
        'revisionEsperada': '0',
        'codigoTarifa': 'EJEMPLO',
        'versionTarifa': 1,
        'nombreTarifa': 'Tarifa de prueba',
        'vigenteDesde': '2027-01-01',
        'asignadaDesde': '2027-01-01',
        'asignadaHasta': null,
        'cargoFijo': 5,
        'igvPorcentaje': 0,
        'tramos': [
          {
            'desdeM3': 0,
            'hastaM3': null,
            'precioAguaPorM3': 1.5,
            'precioAlcantarilladoPorM3': 0.5,
          },
        ],
      },
      'programarReintentoIntegracion': null,
    };
    for (final e in cambios.entries) {
      test(
        'mutacion ${e.key} conserva cuerpo y confirma solo su estado esperado',
        () async {
          final q = SolicitudAdministrativa(
            e.key,
            codigo: '13100390',
            usuario: 'otro.admin',
          );
          final r = await api.ejecutarAdministracion(
            sesionAdmin(),
            q,
            datos: e.value,
          );
          expect(r.datos, isNotEmpty);
          expect(capturas.single['metodo'], q.metodo);
          expect(
            e.value == null
                ? capturas.single['cuerpo']
                : jsonDecode(capturas.single['cuerpo'] as String),
            e.value ?? '',
          );
          expect(capturas.single['auth'], 'Bearer $tokenAdminPrueba');
        },
      );
    }
    test('sin permiso o datos validos no envia ninguna solicitud', () async {
      await expectLater(
        api.ejecutarAdministracion(
          sesionAdmin(gestor: false),
          SolicitudAdministrativa('listarAdministradores'),
        ),
        throwsA(isA<FalloApi>()),
      );
      await expectLater(
        api.ejecutarAdministracion(
          sesionAdmin(),
          SolicitudAdministrativa('configurarControlAlertas'),
          datos: {'habilitada': 'false'},
        ),
        throwsA(isA<FalloApi>()),
      );
      expect(capturas, isEmpty);
    });
    test(
      'accesos HTTP autorizado conserva el DNI completo y los ceros iniciales',
      () async {
        final q = SolicitudAdministrativa(
          'consultarAccesosSuministro',
          codigo: '13100390',
        );
        final d = await api.ejecutarAdministracion(sesionAdmin(), q);
        expect((d.datos['accesos'] as List).single['dni'], '00001234');
        expect(capturas.single['metodo'], 'GET');
        expect(
          capturas.single['ruta'],
          '/api/v1/administracion/suministros/13100390/accesos',
        );
      },
    );
    test('auditoria historica HTTP 200 admite creacion inicial sin actor y preserva eventos', () async {
      sustituir = auditoriaInicial();
      final d = await api.ejecutarAdministracion(
        sesionAdmin(),
        SolicitudAdministrativa(
          'consultarAuditoriaAdministrador',
          usuario: 'admin.ejemplo',
        ),
      );
      expect((d.datos['eventos'] as List).length, 2);
      expect((d.datos['eventos'] as List).first['actorUsuario'], null);
      expect(capturas.single['metodo'], 'GET');
      expect(capturas.single['cuerpo'], isEmpty);
      expect(
        capturas.single['ruta'],
        '/api/v1/administracion/administradores/admin.ejemplo/auditoria',
      );
    });
    test(
      'codifica el cursor opaco sin convertirlo en otro parametro',
      () async {
        await api.ejecutarAdministracion(
          sesionAdmin(),
          SolicitudAdministrativa(
            'consultarAccesosSuministro',
            codigo: '13100390',
            cursor: 'dato&limite=100',
            limite: 7,
          ),
        );
        expect(capturas.single['query'], {
          'limite': '7',
          'antesDe': 'dato&limite=100',
        });
      },
    );
  });
}
