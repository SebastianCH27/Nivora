import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'modelos_administracion.dart';
export 'modelos_administracion.dart';

import 'modelos_recepcion_android.dart';
import 'modelos_recepcion_windows.dart';
import 'modelos_costos.dart';
import 'modelos_proyeccion.dart';
import 'modelos_comparacion.dart';
import 'modelos_recibos.dart';
import 'modelos_estadisticas.dart';
import 'modelos_notificaciones.dart';
import 'modelos_configuracion_notificaciones.dart';
export 'modelos_recepcion_android.dart';
export 'modelos_recepcion_windows.dart';
export 'modelos_configuracion_notificaciones.dart';
export 'modelos_costos.dart';
export 'modelos_proyeccion.dart';
export 'modelos_comparacion.dart';
export 'modelos_recibos.dart';
export 'modelos_estadisticas.dart';
export 'modelos_notificaciones.dart';

class FalloApi implements Exception {
  const FalloApi(this.mensaje, {this.estado, this.reintentarEn});
  final String mensaje;
  final int? estado;
  final Duration? reintentarEn;

  @override
  String toString() => mensaje;
}

Map<String, dynamic> objeto(Object? valor) {
  if (valor is! Map<String, dynamic>) throw const FormatException();
  return valor;
}

String texto(Map<String, dynamic> json, String clave) {
  final valor = json[clave];
  if (valor is! String || valor.isEmpty) throw const FormatException();
  return valor;
}

DateTime fecha(Map<String, dynamic> json, String clave) {
  final valor = DateTime.parse(texto(json, clave));
  if (!valor.isUtc) throw const FormatException();
  return valor;
}

class SesionConsulta {
  const SesionConsulta({
    required this.token,
    required this.suministro,
    required this.nombre,
    required this.expiraEn,
  });

  factory SesionConsulta.desdeJson(Object? valor) {
    final json = objeto(valor);
    final sesion = objeto(json['sesion']);
    final token = texto(json, 'token');
    final suministro = texto(sesion, 'codigoSuministro');
    if (json['tipoToken'] != 'Bearer' ||
        sesion['rol'] != 'CONSULTA' ||
        !RegExp(r'^nc_[A-Za-z0-9_-]{43}$').hasMatch(token) ||
        !RegExp(r'^[0-9]{1,20}$').hasMatch(suministro)) {
      throw const FormatException();
    }
    return SesionConsulta(
      token: token,
      suministro: suministro,
      nombre: texto(sesion, 'nombre'),
      expiraEn: fecha(sesion, 'expiraEn'),
    );
  }

  final String token;
  final String suministro;
  final String nombre;
  final DateTime expiraEn;
}

class ConsumoActual {
  const ConsumoActual({
    required this.periodo,
    required this.estado,
    required this.metrosCubicos,
    required this.litros,
    required this.desde,
    required this.hasta,
    required this.ultimaLectura,
    required this.actualizacion,
  });

  factory ConsumoActual.desdeJson(Object? valor, String suministro) {
    final json = objeto(valor);
    final consumo = objeto(json['consumo']);
    final actualizacion = objeto(json['actualizacion']);
    final estado = texto(consumo, 'estado');
    if (json['codigoSuministro'] != suministro ||
        !RegExp(r'^[0-9]{4}-(0[1-9]|1[0-2])$')
            .hasMatch(texto(json, 'periodo')) ||
        !{
          'COMPLETO',
          'PARCIAL',
          'SIN_DATOS',
          'INCOMPATIBLE',
        }.contains(estado)) {
      throw const FormatException();
    }
    String? cantidad(String clave) {
      final valor = consumo[clave];
      if (valor == null) return null;
      if (valor is! String ||
          !RegExp(r'^[0-9]+(?:\.[0-9]+)?$').hasMatch(valor)) {
        throw const FormatException();
      }
      return valor;
    }

    final m3 = cantidad('metrosCubicos');
    final litros = cantidad('litros');
    if ({'COMPLETO', 'PARCIAL'}.contains(estado) &&
        (m3 == null || litros == null)) {
      throw const FormatException();
    }
    return ConsumoActual(
      periodo: texto(json, 'periodo'),
      estado: estado,
      metrosCubicos: {'COMPLETO', 'PARCIAL'}.contains(estado) ? m3 : null,
      litros: {'COMPLETO', 'PARCIAL'}.contains(estado) ? litros : null,
      desde: consumo['desde'] == null ? null : fecha(consumo, 'desde'),
      hasta: consumo['hasta'] == null ? null : fecha(consumo, 'hasta'),
      ultimaLectura: actualizacion['ultimaLectura'] == null
          ? null
          : fecha(actualizacion, 'ultimaLectura'),
      actualizacion: texto(actualizacion, 'estado'),
    );
  }

  final String periodo;
  final String estado;
  final String? metrosCubicos;
  final String? litros;
  final DateTime? desde;
  final DateTime? hasta;
  final DateTime? ultimaLectura;
  final String actualizacion;
}

abstract class ServicioNivora {
  Future<SesionConsulta> ingresar(String suministro, String dni);
  Future<ConsumoActual> consumo(SesionConsulta sesion);
  Future<HistorialMensual> historial(
    SesionConsulta sesion, {
    int meses = 12,
    String? hasta,
  });
  Future<void> salir(SesionConsulta sesion);
  Future<CostosConsumo> costos(SesionConsulta sesion, {int meses = 3});
  Future<ProyeccionConsumo> proyeccion(SesionConsulta sesion);
  Future<EstadisticasConsumo> estadisticas(
    SesionConsulta sesion, {
    int meses = 12,
  });
  Future<PaginaRecibos> recibos(
    SesionConsulta sesion, {
    int limite = 12,
    String? antesDe,
  });
  Future<ComparacionConsumo> comparar(
    SesionConsulta sesion, {
    String? periodoBase,
    String? periodoComparado,
  });
  Future<PaginaNotificaciones> notificaciones(
    SesionConsulta sesion, {
    int limite = 20,
    bool soloPendientes = false,
    String? antesDe,
  });
  Future<void> marcarNotificacionLeida(SesionConsulta sesion, String id);
  Future<PreferenciaNotificaciones?> configuracionNotificaciones(
    SesionConsulta sesion,
    String id,
  );
  Future<PreferenciaNotificaciones> guardarConfiguracionNotificaciones(
    SesionConsulta sesion,
    String id,
    PermisoNotificaciones permiso,
    bool habilitadas,
  );
  void cerrar();
}

abstract interface class ServicioRecepcionAndroid {
  Future<EstadoRecepcionAndroid> consultarRecepcionAndroid(
    SesionConsulta sesion,
    String id,
  );
  Future<void> registrarRecepcionAndroid(
    SesionConsulta sesion,
    String id,
    String token,
  );
  Future<void> retirarRecepcionAndroid(SesionConsulta sesion, String id);
  Future<void> probarRecepcionAndroid(SesionConsulta sesion, String id);
}

abstract interface class ServicioRecepcionWindows {
  Future<EstadoRecepcionWindows> consultarRecepcionWindows(
    SesionConsulta sesion,
    String id,
  );
  Future<void> registrarRecepcionWindows(
    SesionConsulta sesion,
    String id,
    String canal,
  );
  Future<void> retirarRecepcionWindows(SesionConsulta sesion, String id);
  Future<void> probarRecepcionWindows(SesionConsulta sesion, String id);
}

class ApiNivora
    implements
        ServicioNivora,
        ServicioRecepcionAndroid,
        ServicioRecepcionWindows,
        ServicioAdministracion {
  ApiNivora(
    this.base, {
    bool desarrollo = false,
    this.espera = const Duration(seconds: 20),
  }) : configuracionValida = _validar(base, desarrollo);

  final Uri base;
  final bool configuracionValida;
  final Duration espera;
  static const _ruta = '/api/v1/acceso/consulta';
  final Set<HttpClient> _clientes = {};

  static bool _validar(Uri uri, bool desarrollo) {
    final local = {
      'localhost',
      '127.0.0.1',
      '10.0.2.2',
      '::1',
    }.contains(uri.host);
    return uri.host.isNotEmpty &&
        uri.userInfo.isEmpty &&
        !uri.hasQuery &&
        !uri.hasFragment &&
        (uri.path.isEmpty || uri.path == '/') &&
        (uri.scheme == 'https' ||
            (desarrollo && local && uri.scheme == 'http'));
  }

  Future<Object?> _pedir(
    String metodo,
    String ruta,
    int esperado, {
    SesionConsulta? sesion,
    Map<String, Object?>? datos,
    String? credencialAdministrativa,
    bool rutaAdministrativa = false,
  }) async {
    if (!configuracionValida) {
      throw const FalloApi('No se pudo configurar la conexión con Nivora.');
    }
    final cliente = HttpClient()..connectionTimeout = espera;
    _clientes.add(cliente);
    try {
      return await (() async {
        final peticion = await cliente.openUrl(
          metodo,
          base.resolve(rutaAdministrativa ? ruta : '$_ruta$ruta'),
        );
        peticion.followRedirects = false;
        peticion.headers.set(HttpHeaders.acceptHeader, 'application/json');
        if (sesion != null || credencialAdministrativa != null) {
          peticion.headers.set(
            HttpHeaders.authorizationHeader,
            'Bearer ${credencialAdministrativa ?? sesion!.token}',
          );
        }
        if (datos != null) {
          peticion.headers.contentType = ContentType.json;
          peticion.write(jsonEncode(datos));
        }
        final respuesta = await peticion.close();
        if (respuesta.statusCode != esperado) {
          final segundos = int.tryParse(
            respuesta.headers.value('retry-after') ?? '',
          );
          throw FalloApi(
            _mensaje(respuesta.statusCode),
            estado: respuesta.statusCode,
            reintentarEn: respuesta.statusCode == 429
                ? Duration(
                    seconds: segundos != null && segundos > 0 ? segundos : 60,
                  )
                : null,
          );
        }
        if (esperado == 204) return null;
        final bytes = <int>[];
        await for (final parte in respuesta) {
          bytes.addAll(parte);
          if (bytes.length > 1048576) throw const FormatException();
        }
        return jsonDecode(utf8.decode(bytes));
      })().timeout(espera);
    } on TimeoutException {
      throw const FalloApi(
        'La conexión está tardando demasiado. Inténtalo de nuevo.',
      );
    } on SocketException {
      throw const FalloApi(
        'No podemos conectar con Nivora. Revisa tu conexión e inténtalo de nuevo.',
      );
    } on HandshakeException {
      throw const FalloApi(
        'No se pudo establecer una conexión segura con Nivora.',
      );
    } on HttpException {
      throw const FalloApi('La conexión se interrumpió. Inténtalo de nuevo.');
    } on FormatException {
      throw const FalloApi(
        'Nivora devolvió una respuesta inesperada. Inténtalo más tarde.',
      );
    } finally {
      cliente.close(force: true);
      _clientes.remove(cliente);
    }
  }

  Future<T> _administracion<T>(Future<T> Function() trabajo) async {
    try {
      return await trabajo();
    } on FalloApi catch (e) {
      final mensaje = switch (e.estado) {
        400 => 'Revisa los datos del formulario y vuelve a intentarlo.',
        401 => 'El acceso administrativo no es válido o la sesión terminó.',
        403 => 'Tu cuenta no tiene permiso para esta operación. Actualiza tu sesión.',
        404 =>
          'No encontramos la cuenta, el suministro o la revisión solicitada.',
        409 => 'Los datos cambiaron o la operación entra en conflicto. Actualiza la consulta antes de repetirla.',
        413 => 'El formulario supera el tamaño permitido. Reduce la cantidad de tramos o texto.',
        429 => 'Se alcanzó el límite de intentos. Espera el plazo indicado.',
        503 => 'La administración no está disponible en este momento. Inténtalo más tarde.',
        _ => e.mensaje,
      };
      throw FalloApi(mensaje, estado: e.estado, reintentarEn: e.reintentarEn);
    } on FormatException {
      throw const FalloApi(
        'No se pudo comprobar la respuesta administrativa. Actualiza la consulta.',
      );
    }
  }

  @override
  Future<SesionAdministrativa> ingresarAdministracion(
    String usuario,
    String clave,
  ) => _administracion(() async {
    if (!usuarioAdministrativoValido(usuario) ||
        clave.isEmpty ||
        clave.runes.length > 128 ||
        utf8.encode(jsonEncode({'usuario': usuario, 'clave': clave})).length >
            4096) {
      throw const FalloApi('Revisa tu usuario y clave administrativa.');
    }
    final nueva = SesionAdministrativa.inicio(
      await _pedir(
        'POST',
        '/api/v1/acceso/administradores/sesiones',
        201,
        rutaAdministrativa: true,
        datos: {'usuario': usuario, 'clave': clave},
      ),
    );
    if (nueva.usuario != usuario.toLowerCase()) throw const FormatException();
    return nueva;
  });
  @override
  Future<SesionAdministrativa> verificarAdministracion(
    SesionAdministrativa sesion,
  ) => _administracion(() async {
    final nueva = SesionAdministrativa.actual(
      sesion.token,
      await _pedir(
        'GET',
        '/api/v1/acceso/administradores/sesion',
        200,
        rutaAdministrativa: true,
        credencialAdministrativa: sesion.token,
      ),
    );
    if (nueva.id != sesion.id || nueva.usuario != sesion.usuario) {
      throw const FormatException();
    }
    return nueva;
  });
  @override
  Future<void> cerrarAdministracion(SesionAdministrativa sesion) =>
      _administracion(() async {
        await _pedir(
          'DELETE',
          '/api/v1/acceso/administradores/sesion',
          204,
          rutaAdministrativa: true,
          credencialAdministrativa: sesion.token,
        );
      });
  @override
  Future<DocumentoAdministrativo> ejecutarAdministracion(
    SesionAdministrativa sesion,
    SolicitudAdministrativa solicitud, {
    Map<String, Object?>? datos,
  }) => _administracion(() async {
    if (!solicitud.autorizada(sesion)) {
      throw const FalloApi(
        'Tu cuenta no tiene permiso para esta operación.',
        estado: 403,
      );
    }
    if (solicitud.contrato['request'] case final Map<String, dynamic> esquema) {
      if (!validarContratoAdmin(datos, esquema) ||
          utf8.encode(jsonEncode(datos)).length > 4096) {
        throw const FalloApi('Revisa los datos del formulario.');
      }
    } else if (datos != null) {
      throw const FalloApi('Esta operación no admite un formulario.');
    }
    final resultado = DocumentoAdministrativo.desdeJson(
      await _pedir(
        solicitud.metodo,
        solicitud.ruta,
        solicitud.estado,
        datos: datos,
        rutaAdministrativa: true,
        credencialAdministrativa: sesion.token,
      ),
      solicitud,
    );
    if (resultado.datos['cuenta'] case final Map<String, dynamic> cuenta) {
      final esperado = solicitud.operacion == 'crearAdministrador'
          ? (datos!['usuario'] as String).toLowerCase()
          : solicitud.operacion == 'cambiarClavePropia'
          ? sesion.usuario
          : solicitud.usuario.toLowerCase();
      if (cuenta['usuario'] != esperado) throw const FormatException();
    }
    return resultado;
  });

  String _rutaRecepcionAndroid(String id) {
    if (!idDispositivoValido(id)) {
      throw const FalloApi('No se pudo identificar este dispositivo.');
    }
    return '/notificaciones/dispositivos/$id/recepcion-android';
  }

  @override
  Future<EstadoRecepcionAndroid> consultarRecepcionAndroid(
    SesionConsulta sesion,
    String id,
  ) async {
    try {
      return EstadoRecepcionAndroid.desdeJson(
        await _pedir('GET', _rutaRecepcionAndroid(id), 200, sesion: sesion),
        id,
      );
    } on FormatException {
      throw const FalloApi(
        'No pudimos interpretar el registro de recepción Android.',
      );
    }
  }

  @override
  Future<void> registrarRecepcionAndroid(
    SesionConsulta sesion,
    String id,
    String token,
  ) async {
    if (!RegExp(r'^[A-Za-z0-9_:.\-]{20,4096}$').hasMatch(token)) {
      throw const FalloApi('El receptor Android no es válido.');
    }
    try {
      await _pedir(
        'PUT',
        _rutaRecepcionAndroid(id),
        204,
        sesion: sesion,
        datos: {'token': token},
      );
    } on FalloApi catch (e) {
      if (e.estado == 503) {
        throw const FalloApi(
          'La recepción Android no está disponible. Comprueba la configuración Firebase del servidor.',
          estado: 503,
        );
      }
      if (e.estado == 409) {
        throw const FalloApi(
          'No se pudo registrar el receptor. Comprueba la activación y que corresponde a esta instalación.',
          estado: 409,
        );
      }
      if (e.estado == 400 || e.estado == 413) {
        throw FalloApi(
          'El servidor no aceptó el receptor Android.',
          estado: e.estado,
        );
      }
      rethrow;
    }
  }

  @override
  Future<void> retirarRecepcionAndroid(SesionConsulta sesion, String id) async {
    await _pedir('DELETE', _rutaRecepcionAndroid(id), 204, sesion: sesion);
  }

  @override
  Future<void> probarRecepcionAndroid(SesionConsulta sesion, String id) async {
    try {
      await _pedir(
        'POST',
        '${_rutaRecepcionAndroid(id)}/prueba',
        204,
        sesion: sesion,
        datos: const {},
      );
    } on FalloApi catch (e) {
      final mensaje = switch (e.estado) {
        409 => 'Comprueba el receptor y activa las notificaciones con permiso concedido.',
        410 => 'El receptor caducó. Registra de nuevo la recepción Android.',
        429 =>
          'Espera ${e.reintentarEn?.inSeconds ?? 60} segundos antes de enviar otro aviso de prueba.',
        502 => 'Firebase rechazó el aviso. Comprueba que la app y el servidor usan el mismo proyecto Firebase.',
        503 => 'No se pudo enviar el aviso a Firebase. Comprueba la conexión y la configuración del servidor.',
        _ => e.mensaje,
      };
      throw FalloApi(mensaje, estado: e.estado, reintentarEn: e.reintentarEn);
    }
  }

  String _rutaRecepcionWindows(String id) {
    if (!idDispositivoValido(id)) {
      throw const FalloApi('No se pudo identificar este dispositivo.');
    }
    return '/notificaciones/dispositivos/$id/recepcion-windows';
  }

  @override
  Future<EstadoRecepcionWindows> consultarRecepcionWindows(
    SesionConsulta sesion,
    String id,
  ) async {
    try {
      return EstadoRecepcionWindows.desdeJson(
        await _pedir('GET', _rutaRecepcionWindows(id), 200, sesion: sesion),
        id,
      );
    } on FormatException {
      throw const FalloApi(
        'No pudimos interpretar el registro de recepción Windows.',
      );
    }
  }

  @override
  Future<void> registrarRecepcionWindows(
    SesionConsulta sesion,
    String id,
    String canal,
  ) async {
    if (!canalWindowsValido(canal)) {
      throw const FalloApi('El receptor Windows no es válido.');
    }
    try {
      await _pedir(
        'PUT',
        _rutaRecepcionWindows(id),
        204,
        sesion: sesion,
        datos: {'canal': canal},
      );
    } on FalloApi catch (e) {
      if (e.estado == 503) {
        throw const FalloApi(
          'La recepción Windows no está disponible. Comprueba la configuración Microsoft WNS del servidor.',
          estado: 503,
        );
      }
      if (e.estado == 409) {
        throw const FalloApi(
          'No se pudo registrar el receptor. Comprueba la activación y que corresponde a esta instalación.',
          estado: 409,
        );
      }
      if (e.estado == 400 || e.estado == 413) {
        throw FalloApi(
          'El servidor no aceptó el receptor Windows.',
          estado: e.estado,
        );
      }
      rethrow;
    }
  }

  @override
  Future<void> retirarRecepcionWindows(SesionConsulta sesion, String id) async {
    await _pedir('DELETE', _rutaRecepcionWindows(id), 204, sesion: sesion);
  }

  @override
  Future<void> probarRecepcionWindows(SesionConsulta sesion, String id) async {
    try {
      await _pedir(
        'POST',
        '${_rutaRecepcionWindows(id)}/prueba',
        204,
        sesion: sesion,
        datos: const {},
      );
    } on FalloApi catch (e) {
      final mensaje = switch (e.estado) {
        409 => 'Comprueba el receptor y activa las notificaciones con permiso concedido.',
        410 => 'El receptor caducó. Registra de nuevo la recepción Windows.',
        429 =>
          'Espera ${e.reintentarEn?.inSeconds ?? 60} segundos antes de enviar otro aviso de prueba.',
        502 => 'Microsoft WNS rechazó el aviso. Comprueba la identidad de la app y las credenciales WNS del servidor.',
        503 => 'No se pudo enviar el aviso a Microsoft WNS. Comprueba la conexión y la configuración del servidor.',
        _ => e.mensaje,
      };
      throw FalloApi(mensaje, estado: e.estado, reintentarEn: e.reintentarEn);
    }
  }

  static String _mensaje(int estado) => switch (estado) {
    400 => 'Revisa el código de suministro y el DNI ingresados.',
    401 => 'No se pudo validar el acceso. Revisa los datos ingresados.',
    404 => 'La información del suministro aún no está disponible.',
    429 => 'Se realizaron varios intentos. Espera antes de volver a ingresar.',
    503 =>
      'El servicio no está disponible en este momento. Inténtalo más tarde.',
    _ => 'No se pudo completar la solicitud. Inténtalo más tarde.',
  };

  @override
  Future<SesionConsulta> ingresar(String suministro, String dni) async {
    final json = await _pedir(
      'POST',
      '/sesiones',
      201,
      datos: {'codigoSuministro': suministro, 'dni': dni},
    );
    try {
      final sesion = SesionConsulta.desdeJson(json);
      if (sesion.suministro != suministro ||
          !sesion.expiraEn.isAfter(DateTime.now())) {
        throw const FormatException();
      }
      return sesion;
    } on FormatException {
      throw const FalloApi(
        'No se pudo confirmar la sesión. Inténtalo de nuevo.',
      );
    }
  }

  @override
  Future<ConsumoActual> consumo(SesionConsulta sesion) async {
    final json = await _pedir('GET', '/consumo-actual', 200, sesion: sesion);
    try {
      return ConsumoActual.desdeJson(json, sesion.suministro);
    } on FormatException {
      throw const FalloApi(
        'No se pudo interpretar el consumo. Inténtalo más tarde.',
      );
    }
  }

  @override
  Future<void> salir(SesionConsulta sesion) async {
    try {
      await _pedir('DELETE', '/sesion', 204, sesion: sesion);
    } on FalloApi catch (fallo) {
      if (fallo.estado != 401) rethrow;
    }
  }

  @override
  Future<HistorialMensual> historial(
    SesionConsulta sesion, {
    int meses = 12,
    String? hasta,
  }) async {
    if (meses < 1 || meses > 12 || (hasta != null && !periodoValido(hasta))) {
      throw const FalloApi('Selecciona entre 1 y 12 meses anteriores.');
    }
    final parametros = {'meses': '$meses'};
    if (hasta != null) parametros['hasta'] = hasta;
    final consulta = Uri(queryParameters: parametros).query;
    final json = await _pedir(
      'GET',
      '/historial?$consulta',
      200,
      sesion: sesion,
    );
    try {
      return HistorialMensual.desdeJson(
        json,
        sesion.suministro,
        meses: meses,
        hasta: hasta,
      );
    } on FormatException {
      throw const FalloApi(
        'No se pudo interpretar el historial. Inténtalo más tarde.',
      );
    }
  }

  @override
  void cerrar() {
    for (final cliente in _clientes.toList()) {
      cliente.close(force: true);
    }
    _clientes.clear();
  }

  @override
  Future<CostosConsumo> costos(SesionConsulta sesion, {int meses = 3}) async {
    if (meses < 1 || meses > 12) {
      throw const FalloApi('Selecciona entre 1 y 12 meses anteriores.');
    }
    final json = await _pedir(
      'GET',
      '/costos?meses=$meses',
      200,
      sesion: sesion,
    );
    try {
      return CostosConsumo.desdeJson(json, sesion.suministro, meses: meses);
    } on FormatException {
      throw const FalloApi(
        'No se pudieron interpretar los costos. Inténtalo más tarde.',
      );
    }
  }

  @override
  Future<ProyeccionConsumo> proyeccion(SesionConsulta sesion) async {
    final json = await _pedir('GET', '/proyeccion', 200, sesion: sesion);
    try {
      return ProyeccionConsumo.desdeJson(json, sesion.suministro);
    } on FormatException {
      throw const FalloApi(
        'No se pudo interpretar la proyección. Inténtalo más tarde.',
      );
    }
  }

  @override
  Future<EstadisticasConsumo> estadisticas(
    SesionConsulta sesion, {
    int meses = 12,
  }) async {
    if (meses < 1 || meses > 12) {
      throw const FalloApi('Selecciona de 1 a 12 meses.');
    }
    final json = await _pedir(
      'GET',
      '/estadisticas?meses=$meses',
      200,
      sesion: sesion,
    );
    try {
      return EstadisticasConsumo.desdeJson(
        json,
        sesion.suministro,
        meses: meses,
      );
    } on FormatException {
      throw const FalloApi(
        'No se pudieron interpretar las estadísticas. Inténtalo más tarde.',
      );
    }
  }

  @override
  Future<PaginaNotificaciones> notificaciones(
    SesionConsulta sesion, {
    int limite = 20,
    bool soloPendientes = false,
    String? antesDe,
  }) async {
    if (!parametrosNotificacionesValidos(limite, antesDe)) {
      throw const FalloApi(
        'El rango de notificaciones no es válido. Actualiza la bandeja.',
      );
    }
    final consulta = Uri(
      queryParameters: {
        'limite': '$limite',
        'soloPendientes': '$soloPendientes',
        'antesDe': ?antesDe,
      },
    ).query;
    final json = await _pedir(
      'GET',
      '/notificaciones?$consulta',
      200,
      sesion: sesion,
    );
    try {
      return PaginaNotificaciones.desdeJson(
        json,
        sesion.suministro,
        limite: limite,
        soloPendientes: soloPendientes,
        antesDe: antesDe,
      );
    } on FormatException {
      throw const FalloApi(
        'No se pudieron interpretar las notificaciones. Inténtalo más tarde.',
      );
    }
  }

  @override
  Future<PreferenciaNotificaciones?> configuracionNotificaciones(
    SesionConsulta sesion,
    String id,
  ) async {
    if (!idDispositivoValido(id)) {
      throw const FalloApi('El dispositivo no es válido.');
    }
    Object? json;
    try {
      json = await _pedir(
        'GET',
        '/notificaciones/dispositivos/$id',
        200,
        sesion: sesion,
      );
    } on FalloApi catch (e) {
      if (e.estado == 404) return null;
      rethrow;
    }
    return _preferencia(json, id);
  }

  PreferenciaNotificaciones _preferencia(Object? json, String id) {
    try {
      return PreferenciaNotificaciones.desdeJson(json, id);
    } on FormatException {
      throw const FalloApi(
        'No pudimos interpretar la configuración de notificaciones. Actualízala.',
      );
    }
  }

  @override
  Future<PreferenciaNotificaciones> guardarConfiguracionNotificaciones(
    SesionConsulta sesion,
    String id,
    PermisoNotificaciones permiso,
    bool habilitadas,
  ) async {
    if (!idDispositivoValido(id) ||
        (habilitadas && permiso != PermisoNotificaciones.concedido)) {
      throw const FalloApi(
        'Concede el permiso antes de activar las notificaciones.',
      );
    }
    final json = await _pedir(
      'PUT',
      '/notificaciones/dispositivos/$id',
      200,
      sesion: sesion,
      datos: {'permiso': permiso.codigo, 'habilitadas': habilitadas},
    );
    final preferencia = _preferencia(json, id);
    if (preferencia.permiso != permiso ||
        preferencia.habilitadas != habilitadas) {
      throw const FalloApi(
        'No pudimos confirmar el cambio. Actualiza la configuración.',
      );
    }
    return preferencia;
  }

  @override
  Future<void> marcarNotificacionLeida(SesionConsulta sesion, String id) async {
    if (!idNotificacionValido(id)) {
      throw const FalloApi('El aviso no es válido. Actualiza la bandeja.');
    }
    await _pedir('PUT', '/notificaciones/$id/leida', 204, sesion: sesion);
  }

  @override
  Future<PaginaRecibos> recibos(
    SesionConsulta sesion, {
    int limite = 12,
    String? antesDe,
  }) async {
    if (!parametrosRecibosValidos(limite, antesDe)) {
      throw const FalloApi('Usa un límite de 1 a 60 y un mes de corte válido.');
    }
    final consulta = Uri(
      queryParameters: {'limite': '$limite', 'antesDe': ?antesDe},
    ).query;
    final json = await _pedir('GET', '/recibos?$consulta', 200, sesion: sesion);
    try {
      return PaginaRecibos.desdeJson(
        json,
        sesion.suministro,
        limite: limite,
        antesDe: antesDe,
      );
    } on FormatException {
      throw const FalloApi(
        'No se pudieron interpretar los recibos. Inténtalo más tarde.',
      );
    }
  }

  @override
  Future<ComparacionConsumo> comparar(
    SesionConsulta sesion, {
    String? periodoBase,
    String? periodoComparado,
  }) async {
    if (!rangoComparacionValido(periodoBase, periodoComparado)) {
      throw const FalloApi(
        'Selecciona ambos meses, con hasta 12 meses de separación.',
      );
    }
    final consulta = periodoBase == null
        ? ''
        : '?${Uri(queryParameters: {'periodoBase': periodoBase, 'periodoComparado': periodoComparado!}).query}';
    final json = await _pedir(
      'GET',
      '/comparacion$consulta',
      200,
      sesion: sesion,
    );
    try {
      return ComparacionConsumo.desdeJson(
        json,
        sesion.suministro,
        periodoBase: periodoBase,
        periodoComparado: periodoComparado,
      );
    } on FormatException {
      throw const FalloApi(
        'No se pudo interpretar la comparación. Inténtalo más tarde.',
      );
    }
  }
}

bool periodoValido(String valor) =>
    RegExp(r'^[1-9][0-9]{3}-(0[1-9]|1[0-2])$').hasMatch(valor);

String moverMes(String periodo, int meses) {
  final fecha = DateTime.utc(
    int.parse(periodo.substring(0, 4)),
    int.parse(periodo.substring(5)) + meses,
  );
  return '${fecha.year.toString().padLeft(4, '0')}-'
      '${fecha.month.toString().padLeft(2, '0')}';
}

class ConsumoMensual {
  const ConsumoMensual({
    required this.periodo,
    required this.estado,
    required this.metrosCubicos,
    required this.litros,
    required this.desde,
    required this.hasta,
  });

  factory ConsumoMensual.desdeJson(Object? valor) {
    final json = objeto(valor);
    final periodo = texto(json, 'periodo');
    if (!periodoValido(periodo)) throw const FormatException();
    final inicio = DateTime.utc(
      int.parse(periodo.substring(0, 4)),
      int.parse(periodo.substring(5)),
      1,
      5,
    );
    final fin = DateTime.utc(inicio.year, inicio.month + 1, 1, 5);
    if (fecha(json, 'inicioMes') != inicio ||
        fecha(json, 'finMesExclusivo') != fin) {
      throw const FormatException();
    }
    final consumo = objeto(json['consumo']);
    final estado = texto(consumo, 'estado');
    if (!{
      'COMPLETO',
      'PARCIAL',
      'SIN_DATOS',
      'INCOMPATIBLE',
    }.contains(estado)) {
      throw const FormatException();
    }
    final conValor = estado == 'COMPLETO' || estado == 'PARCIAL';
    final litros = consumo['litros'];
    final m3 = consumo['metrosCubicos'];
    final desde = consumo['desde'] == null ? null : fecha(consumo, 'desde');
    final hasta = consumo['hasta'] == null ? null : fecha(consumo, 'hasta');
    if (conValor) {
      if (litros is! String ||
          !RegExp(r'^[0-9]+$').hasMatch(litros) ||
          m3 is! String ||
          !RegExp(r'^[0-9]+(?:\.[0-9]{1,3})?$').hasMatch(m3) ||
          desde == null ||
          hasta == null ||
          desde.isBefore(inicio) ||
          hasta.isAfter(fin) ||
          desde.isAfter(hasta)) {
        throw const FormatException();
      }
      // Compara unidades sin redondear con double ni perder decimales.
      final partes = m3.split('.');
      final convertido =
          BigInt.parse(partes[0]) * BigInt.from(1000) +
          BigInt.parse(partes.length == 1 ? '0' : partes[1].padRight(3, '0'));
      if (convertido != BigInt.parse(litros) ||
          (estado == 'COMPLETO' && (desde != inicio || hasta != fin))) {
        throw const FormatException();
      }
    } else if (litros != null || m3 != null || desde != null || hasta != null) {
      throw const FormatException();
    }
    return ConsumoMensual(
      periodo: periodo,
      estado: estado,
      metrosCubicos: conValor ? m3 as String : null,
      litros: conValor ? litros as String : null,
      desde: desde,
      hasta: hasta,
    );
  }

  final String periodo;
  final String estado;
  final String? metrosCubicos;
  final String? litros;
  final DateTime? desde;
  final DateTime? hasta;
}

class HistorialMensual {
  const HistorialMensual({required this.consultadoEn, required this.periodos});

  factory HistorialMensual.desdeJson(
    Object? valor,
    String suministro, {
    required int meses,
    String? hasta,
  }) {
    final json = objeto(valor);
    final consultadoEn = fecha(json, 'consultadoEn');
    final lima = consultadoEn.subtract(const Duration(hours: 5));
    final mesActual =
        '${lima.year.toString().padLeft(4, '0')}-'
        '${lima.month.toString().padLeft(2, '0')}';
    final ultimo = hasta ?? moverMes(mesActual, -1);
    final lista = json['periodos'];
    if (json['codigoSuministro'] != suministro ||
        json['zonaHoraria'] != 'America/Lima' ||
        lista is! List ||
        lista.length != meses ||
        ultimo.compareTo(mesActual) >= 0) {
      throw const FormatException();
    }
    final periodos = lista.map(ConsumoMensual.desdeJson).toList();
    for (var i = 0; i < periodos.length; i++) {
      if (periodos[i].periodo != moverMes(ultimo, -i)) {
        throw const FormatException();
      }
    }
    return HistorialMensual(
      consultadoEn: consultadoEn,
      periodos: List.unmodifiable(periodos),
    );
  }

  final DateTime consultadoEn;
  final List<ConsumoMensual> periodos;
}
