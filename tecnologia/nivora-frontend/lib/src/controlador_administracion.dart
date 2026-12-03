import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api_nivora.dart';

class ControladorAdministracion extends ChangeNotifier {
  ControladorAdministracion(this.api, {DateTime Function()? reloj})
    : ahora = reloj ?? (() => DateTime.now().toUtc()) {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_cerrado) return;
      final espera = segundosEspera;
      if (espera != _ultimaEspera) {
        _ultimaEspera = espera;
        notifyListeners();
      }
      verificarVencimiento();
    });
  }
  final ServicioAdministracion api;
  final DateTime Function() ahora;
  Timer? _timer;
  DateTime? _esperaHasta;
  int _ultimaEspera = 0, _version = 0;
  bool _cerrado = false, ocupado = false, saliendo = false;
  SesionAdministrativa? sesion;
  SolicitudAdministrativa? consulta;
  DocumentoAdministrativo? documento;
  String? aviso, mensaje;
  int get segundosEspera {
    final limite = _esperaHasta;
    if (limite == null) return 0;
    final ms = limite.difference(ahora()).inMilliseconds;
    return ms <= 0 ? 0 : (ms + 999) ~/ 1000;
  }

  bool get bloqueado => ocupado || saliendo || segundosEspera > 0;
  bool _vigente(int v, SesionAdministrativa s) =>
      !_cerrado && v == _version && sesion?.token == s.token;
  void _terminar(String texto) {
    _version++;
    sesion = null;
    consulta = null;
    documento = null;
    ocupado = false;
    mensaje = texto;
    aviso = null;
    if (!_cerrado) notifyListeners();
  }

  void verificarVencimiento() {
    final s = sesion;
    if (s != null &&
        (!ahora().isBefore(s.expiraEn) || !ahora().isBefore(s.inactivaHasta))) {
      _terminar('Tu sesión administrativa terminó. Ingresa nuevamente.');
    }
  }

  Future<bool> ingresar(String usuario, String clave) async {
    if (_cerrado || bloqueado || sesion != null) return false;
    ocupado = true;
    aviso = mensaje = null;
    final version = ++_version;
    notifyListeners();
    try {
      final nueva = await api.ingresarAdministracion(usuario, clave);
      if (_cerrado || version != _version) {
        try {
          await api.cerrarAdministracion(nueva);
        } catch (_) {}
        return false;
      }
      if (!ahora().isBefore(nueva.expiraEn) ||
          !ahora().isBefore(nueva.inactivaHasta)) {
        throw const FalloApi(
          'La sesión recibida ya terminó. Ingresa nuevamente.',
        );
      }
      sesion = nueva;
      return true;
    } on FalloApi catch (e) {
      if (!_cerrado && version == _version) _mostrarError(e);
      return false;
    } finally {
      if (!_cerrado && version == _version) {
        ocupado = false;
        notifyListeners();
      }
    }
  }

  void _mostrarError(FalloApi e) {
    aviso = e.mensaje;
    if (e.estado == 429) {
      final s = (e.reintentarEn?.inSeconds ?? 60).clamp(1, 86400);
      _esperaHasta = ahora().add(Duration(seconds: s));
    }
  }

  Future<SesionAdministrativa?> _comprobar(
    SesionAdministrativa s,
    int version,
  ) async {
    final actual = await api.verificarAdministracion(s);
    if (!_vigente(version, s)) return null;
    sesion = actual;
    verificarVencimiento();
    return _vigente(version, s) ? actual : null;
  }

  Future<void> _fallo(FalloApi e, SesionAdministrativa s, int version) async {
    if (!_vigente(version, s)) return;
    if (e.estado == 401) {
      _terminar('Tu sesión administrativa terminó. Ingresa nuevamente.');
      return;
    }
    _mostrarError(e);
    if (e.estado == 403) {
      try {
        await _comprobar(s, version);
      } on FalloApi catch (actual) {
        if (actual.estado == 401 && _vigente(version, s)) {
          _terminar('Tu sesión administrativa terminó. Ingresa nuevamente.');
        }
      }
      if (_vigente(version, s)) {
        documento = null;
        consulta = null;
      }
    }
  }

  Future<void> actualizarSesion() async {
    verificarVencimiento();
    final s = sesion;
    if (s == null || bloqueado || _cerrado) return;
    final v = _version;
    ocupado = true;
    aviso = mensaje = null;
    notifyListeners();
    try {
      await _comprobar(s, v);
    } on FalloApi catch (e) {
      await _fallo(e, s, v);
    } finally {
      if (_vigente(v, s)) {
        ocupado = false;
        notifyListeners();
      }
    }
  }

  Future<void> consultar(SolicitudAdministrativa nueva) async {
    verificarVencimiento();
    final s = sesion;
    if (s == null || bloqueado || _cerrado) return;
    final v = _version;
    ocupado = true;
    consulta = nueva;
    documento = null;
    aviso = mensaje = null;
    notifyListeners();
    try {
      final actual = await _comprobar(s, v);
      if (actual == null) return;
      if (!nueva.autorizada(actual)) {
        throw const FalloApi(
          'Tu cuenta no tiene permiso para esta consulta.',
          estado: 403,
        );
      }
      final d = await api.ejecutarAdministracion(actual, nueva);
      if (_vigente(v, s)) documento = d;
    } on FalloApi catch (e) {
      await _fallo(e, s, v);
    } finally {
      if (_vigente(v, s)) {
        ocupado = false;
        notifyListeners();
      }
    }
  }

  Future<bool> modificar(
    SolicitudAdministrativa accion,
    Map<String, Object?>? datos,
  ) async {
    verificarVencimiento();
    final s = sesion;
    if (s == null || bloqueado || _cerrado) return false;
    final v = _version;
    ocupado = true;
    aviso = mensaje = null;
    notifyListeners();
    try {
      final actual = await _comprobar(s, v);
      if (actual == null) return false;
      if (!accion.autorizada(actual)) {
        throw const FalloApi(
          'Tu cuenta no tiene permiso para este cambio.',
          estado: 403,
        );
      }
      final r = await api.ejecutarAdministracion(actual, accion, datos: datos);
      if (!_vigente(v, s)) return false;
      if (r.sesionRevocada || accion.operacion == 'cambiarClavePropia') {
        _terminar(
          'El cambio se guardó y tu sesión se cerró. Ingresa con tus credenciales vigentes.',
        );
        return true;
      }
      mensaje = accion.operacion == 'programarReintentoIntegracion'
          ? 'Reintento programado. La sincronización todavía debe ejecutarse.'
          : r.datos['modificada'] == false
          ? 'Los datos ya tenían ese valor.'
          : 'Cambios guardados.';
      documento = null;
      final q = consulta;
      if (q != null && q.autorizada(actual)) {
        try {
          final d = await api.ejecutarAdministracion(actual, q);
          if (_vigente(v, s)) documento = d;
        } on FalloApi catch (e) {
          if (_vigente(v, s)) {
            aviso =
                'El cambio se guardó, pero no pudimos actualizar la consulta. ${e.mensaje}';
            if (e.estado == 401) {
              _terminar(
                'El cambio se guardó y tu sesión terminó. Ingresa nuevamente.',
              );
            }
          }
        }
      }
      return true;
    } on FalloApi catch (e) {
      await _fallo(e, s, v);
      if (_vigente(v, s) && (e.estado == null || e.estado! >= 500)) {
        documento = null;
        aviso =
            '${e.mensaje} El resultado del cambio no está confirmado. Actualiza la consulta antes de repetirlo.';
      }
      return false;
    } finally {
      if (_vigente(v, s)) {
        ocupado = false;
        notifyListeners();
      }
    }
  }

  Future<void> salir() async {
    final s = sesion;
    if (s == null || saliendo) return;
    saliendo = true;
    _terminar('Sesión administrativa cerrada en este dispositivo.');
    try {
      await api.cerrarAdministracion(s);
    } on FalloApi catch (e) {
      if (!_cerrado && sesion == null && e.estado != 401) mensaje = 'Se cerró el acceso local. No se confirmó la revocación en el servidor; esa sesión vencerá según su plazo.';
    } finally {
      if (!_cerrado) {
        saliendo = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _cerrado = true;
    _version++;
    _timer?.cancel();
    sesion = null;
    documento = null;
    consulta = null;
    super.dispose();
  }
}
