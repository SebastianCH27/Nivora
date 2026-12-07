import 'package:material_ui/material_ui.dart';

import 'api_nivora.dart';
import 'controlador_consulta.dart';
import 'formatos_consulta.dart';

class ConfiguracionNotificaciones extends StatelessWidget {
  const ConfiguracionNotificaciones({super.key, required this.controlador});
  final ControladorConsulta controlador;

  Future<void> _cambiar(bool habilitar) async {
    final c = controlador;
    final sesion = c.sesion;
    await c.configurarNotificaciones(
      habilitar: habilitar,
      solicitar:
          habilitar && c.permisoDispositivo == PermisoNotificaciones.pendiente,
    );
    if (habilitar && c.sesion == sesion && c.puedeRegistrarRecepcionAndroid) {
      await c.operarRecepcionAndroid(registrar: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = controlador;
    final ocupada =
        c.configurandoNotificaciones || c.saliendo || c.ocupadaRecepcionAndroid;
    final preferencia = c.preferenciaNotificaciones;
    final concedido = c.permisoDispositivo == PermisoNotificaciones.concedido;
    final etiquetaEstado = c.configuracionConfirmada
        ? 'Estado guardado'
        : 'Último estado confirmado';
    final denegado = c.permisoDispositivo == PermisoNotificaciones.denegado;
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            title: const Text('Recibir avisos en este celular'),
            subtitle: Text(
              ocupada
                  ? 'Comprobando configuración…'
                  : denegado
                  ? 'Habilita las notificaciones en los ajustes de Android.'
                  : preferencia?.habilitadas == true &&
                        c.errorRecepcionAndroid != null
                  ? 'No se pudo completar la recepción.'
                  : 'Alertas de consumo y nuevos recibos.',
            ),
            value: concedido && preferencia?.habilitadas == true,
            onChanged: ocupada || !c.configuracionConfirmada || denegado
                ? null
                : _cambiar,
          ),
          if (c.errorConfiguracion != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Semantics(
                liveRegion: true,
                child: Text(c.errorConfiguracion!),
              ),
            ),
          if (c.errorRecepcionAndroid != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Semantics(
                liveRegion: true,
                child: Text(c.errorRecepcionAndroid!),
              ),
            ),
          if (denegado ||
              c.errorConfiguracion != null ||
              (c.errorRecepcionAndroid != null &&
                  c.puedeRegistrarRecepcionAndroid))
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: ocupada
                    ? null
                    : denegado
                    ? c.abrirAjustesNotificaciones
                    : c.errorConfiguracion != null
                    ? () => c.configurarNotificaciones()
                    : () => c.operarRecepcionAndroid(registrar: true),
                child: Text(denegado ? 'Abrir ajustes' : 'Reintentar'),
              ),
            ),
          ExpansionTile(
            title: const Text('Configurar notificaciones'),
            onExpansionChanged: (abierta) {
              if (abierta && !c.configuracionAbierta) {
                c.configurarNotificaciones();
              }
            },
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            children: [
              Text(
                'Permiso del sistema: ${c.permisoDispositivo?.etiqueta ?? "Sin comprobar"}',
              ),
              if (preferencia != null) ...[
                const SizedBox(height: 12),
                Text(
                  '$etiquetaEstado: ${preferencia.habilitadas ? 'activadas' : 'desactivadas'}',
                ),
                Text('Último cambio: ${fechaLima(preferencia.actualizadaEn)}'),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  if (!concedido)
                    OutlinedButton(
                      onPressed: ocupada
                          ? null
                          : () => c.configurarNotificaciones(solicitar: true),
                      child: const Text('Solicitar permiso'),
                    ),
                  OutlinedButton(
                    onPressed: ocupada ? null : c.abrirAjustesNotificaciones,
                    child: const Text('Abrir ajustes del sistema'),
                  ),
                  TextButton(
                    onPressed: ocupada
                        ? null
                        : () => c.configurarNotificaciones(),
                    child: const Text('Actualizar configuración'),
                  ),
                ],
              ),
              if (c.admiteRecepcionAndroid) ...[
                const Divider(height: 28),
                const Text(
                  'Recepción en este Android',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (c.estadoRecepcionAndroid case final estado?) ...[
                  const SizedBox(height: 8),
                  Text(
                    !estado.servicioDisponible
                        ? 'El servidor aún no tiene habilitada la recepción Android.'
                        : estado.registrada
                        ? 'Receptor registrado en el servidor.'
                        : 'No hay un receptor vigente registrado.',
                  ),
                  if (estado.registradaEn != null)
                    Text('Registro: ${fechaLima(estado.registradaEn!)}'),
                  const Text(
                    'El registro no confirma que un aviso haya aparecido en pantalla.',
                  ),
                ],
                if (c.ocupadaRecepcionAndroid) const LinearProgressIndicator(),
                if (c.mensajeRecepcionAndroid != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(c.mensajeRecepcionAndroid!),
                  ),
                const Text(
                  'Para probar: comprueba el receptor y envía un aviso de prueba. '
                  'Luego pulsa Inicio y revisa el panel de notificaciones. Máximo un envío por minuto.',
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: c.puedeRegistrarRecepcionAndroid
                          ? () => c.operarRecepcionAndroid(registrar: true)
                          : null,
                      child: const Text('Registrar recepción Android'),
                    ),
                    TextButton(
                      onPressed: ocupada || c.idDispositivo == null
                          ? null
                          : () => c.operarRecepcionAndroid(),
                      child: const Text('Comprobar recepción'),
                    ),
                    OutlinedButton(
                      onPressed: c.puedeProbarRecepcionAndroid
                          ? () => c.operarRecepcionAndroid(probar: true)
                          : null,
                      child: const Text('Enviar aviso de prueba'),
                    ),
                    TextButton(
                      onPressed: ocupada || c.idDispositivo == null
                          ? null
                          : () => c.operarRecepcionAndroid(retirar: true),
                      child: const Text('Retirar recepción'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
