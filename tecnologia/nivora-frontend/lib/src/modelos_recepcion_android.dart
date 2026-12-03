import 'modelos_configuracion_notificaciones.dart';

class EstadoRecepcionAndroid {
  const EstadoRecepcionAndroid({
    required this.idDispositivo,
    required this.servicioDisponible,
    required this.registrada,
    required this.registradaEn,
  });
  final String idDispositivo;
  final bool servicioDisponible;
  final bool registrada;
  final DateTime? registradaEn;
  factory EstadoRecepcionAndroid.desdeJson(Object? valor, String id) {
    if (!idDispositivoValido(id) ||
        valor is! Map<String, dynamic> ||
        valor['idDispositivo'] != id ||
        valor['servicioDisponible'] is! bool ||
        valor['registrada'] is! bool) {
      throw const FormatException();
    }
    DateTime? fecha;
    final dato = valor['registradaEn'];
    if (dato != null) {
      if (dato is! String ||
          !RegExp(
            r'^[1-9][0-9]{3}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]{1,6})?Z$',
          ).hasMatch(dato)) {
        throw const FormatException();
      }
      fecha = DateTime.tryParse(dato);
      if (fecha == null ||
          fecha.toIso8601String().substring(0, 19) != dato.substring(0, 19)) {
        throw const FormatException();
      }
    }
    if (valor['registrada'] == true && fecha == null) {
      throw const FormatException();
    }
    return EstadoRecepcionAndroid(
      idDispositivo: id,
      servicioDisponible: valor['servicioDisponible'] as bool,
      registrada: valor['registrada'] as bool,
      registradaEn: fecha,
    );
  }
}
