import 'package:nivora_frontend/src/api_nivora.dart';

const tokenAdminPrueba = 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA';
final ahoraAdminPrueba = DateTime.parse('2026-12-03T10:00:00Z');
Map<String, dynamic> metadatosAdmin({
  bool cambio = false,
  bool gestor = true,
}) => {
  'idSesion': '11111111-2222-4333-8444-555555555555',
  'usuario': 'admin.ejemplo',
  'nombre': 'Persona de prueba',
  'rol': 'ADMIN',
  'permisos': cambio
      ? <String>[]
      : permisosAdministrativos
            .where((p) => gestor || p != 'GESTIONAR_ADMINISTRADORES')
            .toList(),
  'cambioClaveRequerido': cambio,
  'creadaEn': '2026-12-03T09:00:00Z',
  'ultimaActividad': '2026-12-03T10:00:00Z',
  'expiraEn': '2026-12-03T17:00:00Z',
  'inactivaHasta': '2026-12-03T10:15:00Z',
};
Map<String, dynamic> inicioAdmin({bool cambio = false, bool gestor = true}) => {
  'tipoToken': 'Bearer',
  'token': tokenAdminPrueba,
  'sesion': metadatosAdmin(cambio: cambio, gestor: gestor),
};
SesionAdministrativa sesionAdmin({bool cambio = false, bool gestor = true}) =>
    SesionAdministrativa.inicio(inicioAdmin(cambio: cambio, gestor: gestor));
Map<String, dynamic> cuentaAdmin({String usuario = 'admin.ejemplo'}) => {
  'usuario': usuario,
  'nombre': 'Persona de prueba',
  'activa': true,
  'gestionarAdministradores': true,
  'cambioClaveRequerido': false,
  'versionCredenciales': '1',
  'creadoEn': '2026-12-03T09:00:00Z',
  'actualizadoEn': '2026-12-03T10:00:00Z',
};
Map<String, dynamic> respuestaAdmin(SolicitudAdministrativa q) {
  switch (q.operacion) {
    case 'listarAdministradores':
      return {
        'administradores': [cuentaAdmin()],
        'siguienteDespuesDe': 'admin.ejemplo',
        'hayMas': false,
      };
    case 'consultarAdministrador':
      return cuentaAdmin(usuario: q.usuario);
    case 'consultarAuditoriaAdministrador':
      return {
        'eventos': [
          {
            'idEvento': '1',
            'actorUsuario': 'admin.ejemplo',
            'afectadoUsuario': q.usuario,
            'operacion': 'CREACION_ADMINISTRADOR',
            'registradoEn': '2026-12-03T09:00:00Z',
          },
        ],
        'siguienteDespuesDe': '1',
        'hayMas': false,
      };
    case 'listarSuministrosRegistrados':
      return {
        'suministros': [
          {
            'codigoSuministro': '13100390',
            'titular': 'Titular de prueba',
            'verificadoEn': '2026-12-03T09:00:00Z',
          },
        ],
        'siguienteDespuesDe': '13100390',
        'hayMas': false,
      };
    case 'consultarAccesosSuministro':
      return {
        'codigoSuministro': q.codigo,
        'accesos': [
          {
            'dni': '00001234',
            'creadaEn': '2026-12-03T09:00:00Z',
            'expiraEn': '2026-12-03T17:00:00Z',
            'revocadaEn': null,
          },
        ],
        'hayMas': false,
        'siguienteAntesDe': null,
      };
    case 'consultarTarifasSuministro':
      return {
        'codigoSuministro': q.codigo,
        'moneda': 'PEN',
        'zonaFechas': 'America/Lima',
        'revisionAdministrativa': '0',
        'importada': null,
        'publicada': null,
      };
    case 'consultarCalendarioMensual':
      return {
        'revision': '0',
        'zonaHoraria': 'America/Lima',
        'diaInicioPredeterminado': 1,
        'actual': {
          'periodo': '2026-12',
          'inicioMes': '2026-12-01T05:00:00Z',
          'finMesExclusivo': '2027-01-01T05:00:00Z',
        },
        'reglas': <Object>[],
      };
    case 'consultarControlAlertas':
    case 'configurarControlAlertas':
      return {
        'habilitada': true,
        'efectiva': true,
        'actualizadaPor': null,
        'actualizadaEn': null,
      };
    case 'supervisarLecturas':
      return {
        'fuente': 'empresa-agua',
        'codigoSuministro': q.codigo,
        'consultadoEn': '2026-12-03T10:00:00Z',
        'sincronizacionAutomaticaHabilitada': true,
        'almacenamiento': {
          'lecturasGuardadas': 2,
          'primeraMedicion': null,
          'ultimaMedicion': null,
          'ultimaRecepcion': null,
          'incidenciasLecturas': 0,
          'incidenciasRecuperacionAbiertas': 0,
        },
        'recuperacion': null,
        'programacion': null,
      };
    case 'supervisarRecibos':
      return {
        'fuente': 'empresa-agua',
        'codigoSuministro': q.codigo,
        'consultadoEn': '2026-12-03T10:00:00Z',
        'sincronizacionAutomaticaHabilitada': true,
        'almacenamiento': {
          'recibosGuardados': 2,
          'ultimoPeriodo': '2026-11',
          'ultimaRecepcion': null,
        },
        'programacion': null,
      };
    case 'consultarIncidenciasIntegracion':
      return {
        'codigoSuministro': q.codigo,
        'incidencias': <Object>[],
        'hayMas': false,
        'siguienteAntesDe': null,
      };
    case 'consultarRevisionTarifaria':
    case 'publicarTarifaSuministro':
      return {
        'historial': {
          'fuente': 'administracion',
          'codigoSuministro': q.codigo,
          'revision': '1',
          'registradoEn': '2026-12-03T10:00:00Z',
          'asignaciones': <Object>[],
        },
        'publicadoPor': 'admin.ejemplo',
      };
    case 'publicarReglaMensual':
      return {
        'revision': '1',
        'desde': '2027-01',
        'diaInicio': 5,
        'publicadaEn': '2026-12-03T10:00:00Z',
        'publicadaPor': 'admin.ejemplo',
      };
    case 'programarReintentoIntegracion':
      return {
        'codigoSuministro': q.codigo,
        'proceso': q.recurso == 'lecturas' ? 'LECTURAS' : 'RECIBOS',
        'estado': 'PROGRAMADO',
        'proximoIntento': '2026-12-03T10:00:00Z',
      };
    default:
      return {
        'cuenta': cuentaAdmin(
          usuario: q.usuario.isEmpty ? 'admin.ejemplo' : q.usuario,
        ),
        'modificada': true,
        'sesionActualRevocada': q.operacion == 'cambiarClavePropia',
      };
  }
}

class AdministracionFalsa implements ServicioAdministracion {
  bool cambio = false, gestor = true;
  FalloApi? fallo;
  int llamadas = 0, cierres = 0;
  SolicitudAdministrativa? ultima;
  Map<String, Object?>? enviados;
  @override
  Future<SesionAdministrativa> ingresarAdministracion(
    String u,
    String p,
  ) async {
    if (fallo != null) throw fallo!;
    return sesionAdmin(cambio: cambio, gestor: gestor);
  }

  @override
  Future<SesionAdministrativa> verificarAdministracion(
    SesionAdministrativa s,
  ) async {
    if (fallo != null) throw fallo!;
    return sesionAdmin(cambio: cambio, gestor: gestor);
  }

  @override
  Future<void> cerrarAdministracion(SesionAdministrativa s) async {
    cierres++;
  }

  @override
  Future<DocumentoAdministrativo> ejecutarAdministracion(
    SesionAdministrativa s,
    SolicitudAdministrativa q, {
    Map<String, Object?>? datos,
  }) async {
    llamadas++;
    ultima = q;
    enviados = datos;
    if (fallo != null) throw fallo!;
    return DocumentoAdministrativo.desdeJson(respuestaAdmin(q), q);
  }
}

Map<String, dynamic> auditoriaInicial() => {
  'eventos': <Map<String, dynamic>>[
    {
      'idEvento': '1',
      'actorUsuario': null,
      'afectadoUsuario': 'admin.ejemplo',
      'operacion': 'CREACION_INICIAL',
      'registradoEn': '2026-11-10T23:48:00Z',
    },
    {
      'idEvento': '2',
      'actorUsuario': 'admin.ejemplo',
      'afectadoUsuario': 'admin.ejemplo',
      'operacion': 'INICIO_SESION',
      'registradoEn': '2026-12-03T10:00:00Z',
    },
  ],
  'siguienteDespuesDe': '2',
  'hayMas': false,
};
