import 'contrato_administracion.dart';

const permisosAdministrativos = {
  'GESTIONAR_ADMINISTRADORES',
  'SUPERVISAR_INTEGRACION',
  'REINTENTAR_INTEGRACION',
  'GESTIONAR_TARIFAS',
  'GESTIONAR_PERIODOS',
  'GESTIONAR_ALERTAS',
  'CONSULTAR_ACCESOS',
};
bool usuarioAdministrativoValido(String s) =>
    RegExp(r'^[A-Za-z][A-Za-z0-9._-]{2,49}$').hasMatch(s);
bool codigoAdministrativoValido(String s) =>
    RegExp(r'^[0-9]{1,20}$').hasMatch(s);

Map<String, dynamic> esquemaAdministrativo(Map<String, dynamic> s) {
  final ref = s[r'$ref'];
  if (ref is String) {
    return {
      ...(contratoAdministracion['definitions'][ref.split('/').last]
          as Map<String, dynamic>),
      ...s,
    }..remove(r'$ref');
  }
  return s;
}

bool multiploDecimalAdmin(num valor, num paso) {
  (BigInt, BigInt) fraccion(num n) {
    final partes = n.toString().toLowerCase().split('e');
    final exp = partes.length == 2 ? int.parse(partes[1]) : 0;
    final numero = partes[0].split('.');
    final dec = numero.length == 2 ? numero[1].length : 0;
    final escala = dec - exp;
    final entero = BigInt.parse(numero.join());
    return escala >= 0
        ? (entero, BigInt.from(10).pow(escala))
        : (entero * BigInt.from(10).pow(-escala), BigInt.one);
  }

  final (vn, vd) = fraccion(valor);
  final (pn, pd) = fraccion(paso);
  return pn > BigInt.zero && (vn * pd) % (pn * vd) == BigInt.zero;
}

bool validarContratoAdmin(Object? valor, Map<String, dynamic> inicial) {
  final s = esquemaAdministrativo(inicial);
  if (s['anyOf'] case final List variantes) {
    return variantes.any(
      (e) => validarContratoAdmin(valor, e as Map<String, dynamic>),
    );
  }
  if (s.containsKey('const') && valor != s['const']) return false;
  if (s['enum'] case final List valores) {
    if (!valores.contains(valor)) return false;
  }
  switch (s['type']) {
    case 'null':
      return valor == null;
    case 'boolean':
      return valor is bool;
    case 'string':
      if (valor is! String) return false;
      final n = valor.runes.length;
      if (n < (s['minLength'] as int? ?? 0) ||
          n > (s['maxLength'] as int? ?? 1048576)) {
        return false;
      }
      if (s['pattern'] case final String pattern) {
        if (!RegExp(pattern).hasMatch(valor)) return false;
      }
      if (s['format'] == 'date' || s['format'] == 'date-time') {
        final fecha = DateTime.tryParse(valor);
        if (fecha == null) return false;
        if (s['format'] == 'date') {
          if (!RegExp(r'^[1-9][0-9]{3}-[0-9]{2}-[0-9]{2}$').hasMatch(valor) ||
              fecha.toIso8601String().substring(0, 10) != valor) {
            return false;
          }
        } else if (!RegExp(
              r'^[1-9][0-9]{3}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]{1,9})?Z$',
            ).hasMatch(valor) ||
            fecha.toIso8601String().substring(0, 19) !=
                valor.substring(0, 19)) {
          return false;
        }
      }
      return true;
    case 'integer':
    case 'number':
      if (valor is! num ||
          !valor.isFinite ||
          (s['type'] == 'integer' && valor is! int)) {
        return false;
      }
      if (s['minimum'] case final num min) {
        if (valor < min) return false;
      }
      if (s['maximum'] case final num max) {
        if (valor > max) return false;
      }
      if (s['multipleOf'] case final num paso) {
        if (!multiploDecimalAdmin(valor, paso)) return false;
      }
      if (s['format'] == 'int32' &&
          (valor < -2147483648 || valor > 2147483647)) {
        return false;
      }
      return true;
    case 'array':
      if (valor is! List ||
          valor.length < (s['minItems'] as int? ?? 0) ||
          valor.length > (s['maxItems'] as int? ?? 10000)) {
        return false;
      }
      if (s['uniqueItems'] == true && valor.toSet().length != valor.length) {
        return false;
      }
      return valor.every(
        (v) => validarContratoAdmin(v, s['items'] as Map<String, dynamic>),
      );
    case 'object':
      if (valor is! Map<String, dynamic>) return false;
      final properties = s['properties'] as Map<String, dynamic>? ?? {};
      if ((s['required'] as List? ?? []).any((k) => !valor.containsKey(k))) {
        return false;
      }
      if (s['additionalProperties'] == false &&
          valor.keys.any((k) => !properties.containsKey(k))) {
        return false;
      }
      return properties.entries.every(
        (e) =>
            !valor.containsKey(e.key) ||
            validarContratoAdmin(valor[e.key], e.value as Map<String, dynamic>),
      );
    default:
      return true;
  }
}

Map<String, dynamic> operacionContratoAdmin(String id) {
  final valor = contratoAdministracion['operations'][id];
  if (valor is! Map<String, dynamic>) throw const FormatException();
  return valor;
}

class SesionAdministrativa {
  const SesionAdministrativa._(this.token, this.datos);
  final String token;
  final Map<String, dynamic> datos;
  String get usuario => datos['usuario'] as String;
  String get nombre => datos['nombre'] as String;
  String get id => datos['idSesion'] as String;
  bool get cambioClaveRequerido => datos['cambioClaveRequerido'] as bool;
  Set<String> get permisos =>
      (datos['permisos'] as List).cast<String>().toSet();
  bool permite(String permiso) =>
      !cambioClaveRequerido && permisos.contains(permiso);
  DateTime get expiraEn => DateTime.parse(datos['expiraEn'] as String);
  DateTime get inactivaHasta =>
      DateTime.parse(datos['inactivaHasta'] as String);
  factory SesionAdministrativa.inicio(Object? valor) {
    if (!validarContratoAdmin(
      valor,
      operacionContratoAdmin('iniciarSesionAdministrativa')['response']
          as Map<String, dynamic>,
    )) {
      throw const FormatException();
    }
    final json = valor as Map<String, dynamic>;
    if (json['tipoToken'] != 'Bearer' ||
        json['token'] is! String ||
        !RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(json['token'] as String)) {
      throw const FormatException();
    }
    return SesionAdministrativa.actual(json['token'] as String, json['sesion']);
  }
  factory SesionAdministrativa.actual(String token, Object? valor) {
    if (!RegExp(r'^[A-Za-z0-9_-]{43}$').hasMatch(token) ||
        !validarContratoAdmin(
          valor,
          operacionContratoAdmin('consultarSesionAdministrativa')['response']
              as Map<String, dynamic>,
        )) {
      throw const FormatException();
    }
    final d = valor as Map<String, dynamic>;
    if (d['rol'] != 'ADMIN' ||
        !usuarioAdministrativoValido(d['usuario'] as String) ||
        (d['usuario'] as String).toLowerCase() != d['usuario']) {
      throw const FormatException();
    }
    final permisos = (d['permisos'] as List).cast<String>();
    if (permisos.toSet().length != permisos.length ||
        permisos.any((p) => !permisosAdministrativos.contains(p)) ||
        (d['cambioClaveRequerido'] == true && permisos.isNotEmpty)) {
      throw const FormatException();
    }
    final creada = DateTime.parse(d['creadaEn'] as String),
        ultima = DateTime.parse(d['ultimaActividad'] as String),
        fin = DateTime.parse(d['expiraEn'] as String),
        inactiva = DateTime.parse(d['inactivaHasta'] as String);
    if (ultima.isBefore(creada) ||
        !fin.isAfter(creada) ||
        inactiva.isAfter(fin) ||
        !inactiva.isAfter(ultima)) {
      throw const FormatException();
    }
    return SesionAdministrativa._(token, Map.unmodifiable(d));
  }
  @override
  String toString() => 'SesionAdministrativa[credencial oculta]';
}

class SolicitudAdministrativa {
  SolicitudAdministrativa(
    this.operacion, {
    String codigo = '',
    this.usuario = '',
    this.revision = '',
    this.cursor = '',
    this.limite = 20,
    this.recurso = 'lecturas',
  }) : codigo =
           (operacionContratoAdmin(operacion)['path'] as String).contains(
             '{codigo}',
           )
           ? codigo
           : '' {
    if ({
      'iniciarSesionAdministrativa',
      'consultarSesionAdministrativa',
      'cerrarSesionAdministrativa',
    }.contains(operacion)) {
      throw const FormatException();
    }
    final c = operacionContratoAdmin(operacion);
    final p = c['path'] as String;
    if ((p.contains('{codigo}') && !codigoAdministrativoValido(codigo)) ||
        (p.contains('{usuario}') && !usuarioAdministrativoValido(usuario)) ||
        (p.contains('{revision}') &&
            !RegExp(r'^[1-9][0-9]{0,18}$').hasMatch(revision)) ||
        !{'lecturas', 'recibos'}.contains(recurso) ||
        limite < 1 ||
        limite > 100 ||
        cursor.length > 2048) {
      throw const FormatException();
    }
    if (operacion == 'listarAdministradores' &&
        cursor.isNotEmpty &&
        !usuarioAdministrativoValido(cursor)) {
      throw const FormatException();
    }
    if (operacion == 'consultarAuditoriaAdministrador' &&
        cursor.isNotEmpty &&
        !RegExp(r'^(0|[1-9][0-9]{0,18})$').hasMatch(cursor)) {
      throw const FormatException();
    }
    if (operacion == 'listarSuministrosRegistrados' &&
        cursor.isNotEmpty &&
        !codigoAdministrativoValido(cursor)) {
      throw const FormatException();
    }
  }
  final String operacion, codigo, usuario, revision, cursor, recurso;
  final int limite;
  Map<String, dynamic> get contrato => operacionContratoAdmin(operacion);
  String get metodo => contrato['method'] as String;
  int get estado => contrato['status'] as int;
  Set<String> get permisos =>
      (contrato['permissions'] as List).cast<String>().toSet();
  String get ruta {
    var r = (contrato['path'] as String)
        .replaceAll('{codigo}', Uri.encodeComponent(codigo))
        .replaceAll('{usuario}', Uri.encodeComponent(usuario))
        .replaceAll('{revision}', revision)
        .replaceAll('{recurso}', recurso);
    if ({
      'listarAdministradores',
      'consultarAuditoriaAdministrador',
      'listarSuministrosRegistrados',
      'consultarAccesosSuministro',
      'consultarIncidenciasIntegracion',
    }.contains(operacion)) {
      final q = {'limite': '$limite'};
      if (cursor.isNotEmpty) {
        q[{
                  'consultarAccesosSuministro',
                  'consultarIncidenciasIntegracion',
                }.contains(operacion)
                ? 'antesDe'
                : 'despuesDe'] =
            cursor;
      }
      r += '?${Uri(queryParameters: q).query}';
    }
    return r;
  }

  bool autorizada(SesionAdministrativa s) =>
      operacion == 'cambiarClavePropia' ||
      (!s.cambioClaveRequerido && permisos.every(s.permite));
}

class DocumentoAdministrativo {
  DocumentoAdministrativo._(this.datos);
  final Map<String, dynamic> datos;
  factory DocumentoAdministrativo.desdeJson(
    Object? valor,
    SolicitudAdministrativa solicitud,
  ) {
    if (!validarContratoAdmin(
          valor,
          solicitud.contrato['response'] as Map<String, dynamic>,
        ) ||
        valor is! Map<String, dynamic>) {
      throw const FormatException();
    }
    if (valor.containsKey('codigoSuministro') &&
        solicitud.codigo.isNotEmpty &&
        valor['codigoSuministro'] != solicitud.codigo) {
      throw const FormatException();
    }
    if (solicitud.operacion == 'consultarAdministrador' &&
        valor['usuario'] != solicitud.usuario.toLowerCase()) {
      throw const FormatException();
    }
    if (valor['historial'] case final Map<String, dynamic> historial) {
      if (historial['codigoSuministro'] != solicitud.codigo) {
        throw const FormatException();
      }
      if (solicitud.operacion == 'consultarRevisionTarifaria' &&
          historial['revision'] != solicitud.revision) {
        throw const FormatException();
      }
    }
    if (valor['hayMas'] == true &&
        (valor['siguienteDespuesDe'] ?? valor['siguienteAntesDe']) == null) {
      throw const FormatException();
    }
    return DocumentoAdministrativo._(Map.unmodifiable(valor));
  }
  String? get siguiente =>
      (datos['siguienteDespuesDe'] ?? datos['siguienteAntesDe']) as String?;
  bool get hayMas => datos['hayMas'] == true;
  bool get sesionRevocada => datos['sesionActualRevocada'] == true;
  @override
  String toString() => 'DocumentoAdministrativo[datos omitidos]';
}

abstract interface class ServicioAdministracion {
  Future<SesionAdministrativa> ingresarAdministracion(
    String usuario,
    String clave,
  );
  Future<SesionAdministrativa> verificarAdministracion(
    SesionAdministrativa sesion,
  );
  Future<void> cerrarAdministracion(SesionAdministrativa sesion);
  Future<DocumentoAdministrativo> ejecutarAdministracion(
    SesionAdministrativa sesion,
    SolicitudAdministrativa solicitud, {
    Map<String, Object?>? datos,
  });
}
