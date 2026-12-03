import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:material_ui/material_ui.dart';

import 'api_nivora.dart';
import 'controlador_consulta.dart';
import 'formatos_consulta.dart';

class ConfiguracionNotificaciones extends StatelessWidget {
  const ConfiguracionNotificaciones({super.key, required this.controlador});
  final ControladorConsulta controlador;

  @override
  Widget build(BuildContext context) {
    final c = controlador;
    final ocupada =
        c.configurandoNotificaciones ||
        c.saliendo ||
        c.ocupadaRecepcionAndroid ||
        c.ocupadaRecepcionWindows;
    final preferencia = c.preferenciaNotificaciones;
    final concedido = c.permisoDispositivo == PermisoNotificaciones.concedido;
    final etiquetaEstado = c.configuracionConfirmada
        ? 'Estado guardado'
        : 'Último estado confirmado';
    return Card(
      child: ExpansionTile(
        title: const Text('Configurar notificaciones'),
        onExpansionChanged: (abierta) {
          if (abierta) c.configurarNotificaciones();
        },
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        children: [
          Text('Suministro: ${c.sesion?.suministro ?? ""}'),
          const SizedBox(height: 12),
          const Text(
            'Esta preferencia corresponde a esta instalación y a este suministro. '
            'Los otros dispositivos conservan su propia configuración.',
          ),
          const SizedBox(height: 12),
          Text(
            'Permiso del sistema: ${c.permisoDispositivo?.etiqueta ?? "Sin comprobar"}',
          ),
          if (ocupada) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
            const Text('Comprobando configuración…'),
          ],
          if (c.errorConfiguracion != null) ...[
            const SizedBox(height: 12),
            Semantics(liveRegion: true, child: Text(c.errorConfiguracion!)),
            const Text(
              'El estado guardado puede haber cambiado. Actualiza antes de volver a activarlo.',
            ),
          ],
          if (preferencia != null) ...[
            const SizedBox(height: 12),
            Text(
              '$etiquetaEstado: ${preferencia.habilitadas ? 'activadas' : 'desactivadas'}',
            ),
            Text('Último cambio: ${fechaLima(preferencia.actualizadaEn)}'),
          ],
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Activar para este suministro'),
            subtitle: Text(
              concedido
                  ? 'Guarda la activación en este dispositivo.'
                  : 'Primero concede el permiso del sistema.',
            ),
            // Comprobar bloquea la edición, pero conserva el estado conocido.
            // Una revocación del permiso sí apaga el control inmediatamente.
            value: concedido && preferencia?.habilitadas == true,
            onChanged: ocupada || !c.configuracionConfirmada || !concedido
                ? null
                : (valor) => c.configurarNotificaciones(habilitar: valor),
          ),
          if (defaultTargetPlatform == TargetPlatform.windows) ...[
            const Text(
              'En Windows no aparece un diálogo de permiso. '
              'Solicitar permiso registra Nivora como emisor. Si Windows aún no conoce su estado, puede mostrar un aviso de prueba. Después pulsa Actualizar configuración.',
            ),
            const SizedBox(height: 12),
          ],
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
                onPressed: ocupada ? null : () => c.configurarNotificaciones(),
                child: const Text('Actualizar configuración'),
              ),
            ],
          ),
          if (c.mensajeConfiguracion != null)
            Semantics(liveRegion: true, child: Text(c.mensajeConfiguracion!)),
          if (c.admiteRecepcionAndroid) ...[
            const Divider(height: 28),
            const Text(
              'Recepción en este Android',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Registra este dispositivo para recibir avisos nuevos mediante Firebase, incluso con Nivora en segundo plano o cerrada normalmente. Requiere conexión y permiso del sistema.',
            ),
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
            if (c.errorRecepcionAndroid != null)
              Semantics(
                liveRegion: true,
                child: Text(c.errorRecepcionAndroid!),
              ),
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
          if (c.admiteRecepcionWindows) ...[
            const Divider(height: 28),
            const Text(
              'Recepción en este equipo Windows',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Registra este dispositivo para recibir avisos nuevos mediante Windows, incluso con Nivora en segundo plano o cerrada normalmente. Requiere conexión y permiso del sistema.',
            ),
            if (c.estadoRecepcionWindows case final estado?) ...[
              const SizedBox(height: 8),
              Text(
                !estado.servicioDisponible
                    ? 'El servidor aún no tiene habilitada la recepción Windows.'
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
            if (c.ocupadaRecepcionWindows) const LinearProgressIndicator(),
            if (c.errorRecepcionWindows != null)
              Semantics(
                liveRegion: true,
                child: Text(c.errorRecepcionWindows!),
              ),
            if (c.mensajeRecepcionWindows != null)
              Semantics(
                liveRegion: true,
                child: Text(c.mensajeRecepcionWindows!),
              ),
            const Text(
              'Para probar: comprueba el receptor y envía un aviso de prueba. '
              'Luego cierra la ventana de Nivora y revisa el panel de notificaciones. Máximo un envío por minuto.',
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: c.puedeRegistrarRecepcionWindows
                      ? () => c.operarRecepcionWindows(registrar: true)
                      : null,
                  child: const Text('Registrar recepción Windows'),
                ),
                TextButton(
                  onPressed: ocupada || c.idDispositivo == null
                      ? null
                      : () => c.operarRecepcionWindows(),
                  child: const Text('Comprobar recepción'),
                ),
                OutlinedButton(
                  onPressed: c.puedeProbarRecepcionWindows
                      ? () => c.operarRecepcionWindows(probar: true)
                      : null,
                  child: const Text('Enviar aviso de prueba'),
                ),
                TextButton(
                  onPressed: ocupada || c.idDispositivo == null
                      ? null
                      : () => c.operarRecepcionWindows(retirar: true),
                  child: const Text('Retirar recepción'),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          const Text(
            'La bandeja sigue disponible aunque desactives esta preferencia. '
            'La activación se guarda por dispositivo y suministro.',
          ),
        ],
      ),
    );
  }
}
