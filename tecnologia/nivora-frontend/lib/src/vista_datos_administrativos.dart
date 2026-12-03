import 'package:material_ui/material_ui.dart';

import 'formatos_consulta.dart';

const etiquetasAdmin = <String, String>{
  'usuario': 'Usuario',
  'nombre': 'Nombre',
  'activa': 'Cuenta activa',
  'gestionarAdministradores': 'Gestiona administradores',
  'cambioClaveRequerido': 'Cambio de clave pendiente',
  'creadoEn': 'Creación',
  'actualizadoEn': 'Última actualización',
  'registradoEn': 'Registro',
  'codigoSuministro': 'Suministro',
  'titular': 'Titular',
  'verificadoEn': 'Última verificación',
  'revision': 'Revisión',
  'revisionAdministrativa': 'Revisión publicada',
  'publicadoPor': 'Publicado por',
  'publicadaPor': 'Publicada por',
  'publicadaEn': 'Publicación',
  'habilitada': 'Evaluación habilitada',
  'efectiva': 'Evaluación efectiva en el servidor',
  'actualizadaPor': 'Actualizada por',
  'actualizadaEn': 'Actualización',
  'diaInicio': 'Día de inicio',
  'diaInicioPredeterminado': 'Día predeterminado',
  'desde': 'Desde el mes',
  'periodo': 'Periodo',
  'inicioMes': 'Inicio del periodo',
  'finMesExclusivo': 'Fin del periodo (exclusivo)',
  'zonaHoraria': 'Zona horaria',
  'zonaFechas': 'Zona horaria',
  'moneda': 'Moneda',
  'fuente': 'Origen',
  'importada': 'Tarifas importadas',
  'publicada': 'Tarifas publicadas',
  'asignaciones': 'Asignaciones',
  'codigoTarifa': 'Código de tarifa',
  'versionTarifa': 'Versión de tarifa',
  'nombreTarifa': 'Nombre de tarifa',
  'vigenteDesde': 'Vigente desde',
  'vigenteHasta': 'Vigente hasta',
  'asignadaDesde': 'Asignada desde',
  'asignadaHasta': 'Asignada hasta',
  'aplicableDesde': 'Aplicable desde',
  'aplicableHasta': 'Aplicable hasta',
  'cargoFijo': 'Cargo fijo (S/)',
  'igvPorcentaje': 'IGV (%)',
  'tramos': 'Tramos de consumo',
  'desdeM3': 'Desde (m³)',
  'hastaM3': 'Hasta (m³)',
  'precioAguaPorM3': 'Agua por m³ (S/)',
  'precioAlcantarilladoPorM3': 'Alcantarillado por m³ (S/)',
  'claveActual': 'Tu clave actual',
  'claveInicial': 'Clave inicial de la cuenta',
  'claveTemporal': 'Clave temporal de la cuenta',
  'claveNueva': 'Tu nueva clave',
  'administradores': 'Cuentas administrativas',
  'eventos': 'Auditoría',
  'suministros': 'Suministros',
  'accesos': 'Accesos de consulta',
  'incidencias': 'Incidencias',
  'almacenamiento': 'Datos guardados',
  'recuperacion': 'Recuperación',
  'programacion': 'Programación',
  'consultadoEn': 'Consulta',
  'sincronizacionAutomaticaHabilitada': 'Sincronización automática',
  'lecturasGuardadas': 'Lecturas guardadas',
  'recibosGuardados': 'Recibos guardados',
  'primeraMedicion': 'Primera medición',
  'ultimaMedicion': 'Última medición',
  'ultimaRecepcion': 'Última recepción',
  'incidenciasLecturas': 'Incidencias de lecturas',
  'incidenciasRecuperacionAbiertas': 'Incidencias de recuperación abiertas',
  'ultimoPeriodo': 'Último periodo',
  'dni': 'DNI',
  'creadaEn': 'Creación',
  'expiraEn': 'Vencimiento',
  'revocadaEn': 'Cierre',
  'idEvento': 'Evento',
  'actorUsuario': 'Realizado por',
  'afectadoUsuario': 'Cuenta afectada',
  'operacion': 'Operación',
  'estado': 'Estado',
  'motivo': 'Motivo',
  'origen': 'Origen',
  'referencia': 'Referencia de origen',
  'idLectura': 'Lectura de origen',
  'primeraRecepcion': 'Primera recepción',
  'ultimaResolucion': 'Última resolución',
  'repeticiones': 'Repeticiones',
  'proximoIntento': 'Próximo intento',
  'intentosConsecutivos': 'Intentos consecutivos',
  'ultimoIntento': 'Último intento',
  'ultimoExito': 'Última sincronización correcta',
  'proceso': 'Proceso',
  'historial': 'Historial',
};
String etiquetaAdmin(String clave) =>
    etiquetasAdmin[clave] ??
    clave.replaceAllMapped(
      RegExp(r'([a-z])([A-Z])'),
      (m) => '${m[1]} ${m[2]!.toLowerCase()}',
    );
String valorAdmin(Object? dato, {String clave = ''}) {
  if (dato == null) {
    return clave == 'actorUsuario' ? 'Sin actor registrado' : 'Sin registro';
  }
  if (dato is bool) return dato ? 'Sí' : 'No';
  if (dato is String && RegExp(r'^\d{4}-\d{2}-\d{2}T.*Z$').hasMatch(dato)) {
    final d = DateTime.tryParse(dato);
    if (d != null) return fechaLima(d);
  }
  if (dato is String &&
      {'estado', 'operacion', 'origen', 'proceso', 'motivo'}.contains(clave) &&
      RegExp(r'^[A-Z][A-Z0-9_]+$').hasMatch(dato)) {
    return dato.toLowerCase().replaceAll('_', ' ');
  }
  return '$dato';
}

class DatosAdministrativos extends StatelessWidget {
  const DatosAdministrativos({
    super.key,
    required this.datos,
    this.abrirCuenta,
    this.abrirSuministro,
  });
  final Map<String, dynamic> datos;
  final void Function(String)? abrirCuenta, abrirSuministro;
  static const ocultos = {
    'idSesion',
    'versionCredenciales',
    'siguienteDespuesDe',
    'siguienteAntesDe',
    'hayMas',
    'token',
  };
  Widget _dato(String k, Object? v, int nivel) {
    final titulo = etiquetaAdmin(k);
    if (v is Map<String, dynamic>) {
      return ExpansionTile(
        title: Text(titulo),
        initiallyExpanded: nivel == 0,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: v.entries
                  .where((e) => !ocultos.contains(e.key))
                  .map((e) => _dato(e.key, e.value, nivel + 1))
                  .toList(),
            ),
          ),
        ],
      );
    }
    if (v is List) {
      if (v.isEmpty) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text('$titulo: sin registros.'),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 8),
            child: Text(
              '$titulo (${v.length})',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          for (var i = 0; i < v.length; i++)
            if (v[i] is Map<String, dynamic>)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final e
                          in (v[i] as Map<String, dynamic>).entries.where(
                            (e) => !ocultos.contains(e.key),
                          ))
                        _dato(e.key, e.value, nivel + 1),
                      if (k == 'administradores' && abrirCuenta != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: () =>
                                abrirCuenta!(v[i]['usuario'] as String),
                            child: Text('Ver cuenta ${v[i]['usuario']}'),
                          ),
                        ),
                      if (k == 'suministros' && abrirSuministro != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: () => abrirSuministro!(
                              v[i]['codigoSuministro'] as String,
                            ),
                            child: Text(
                              'Ver accesos de ${v[i]['codigoSuministro']}',
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(valorAdmin(v[i], clave: k)),
              ),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$titulo: ',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            TextSpan(text: valorAdmin(v, clave: k)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: datos.entries
        .where((e) => !ocultos.contains(e.key))
        .map((e) => _dato(e.key, e.value, 0))
        .toList(),
  );
}
