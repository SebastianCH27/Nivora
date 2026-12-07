# Aviso automático de recibo: comprobación Windows

> **Alcance actualizado:** Nivora se entrega solo para celulares Android. Los resultados de Windows de este documento son antecedentes de una plataforma retirada; no son instrucciones ni validaciones de la versión actual. Véase [ADR-006](../decisiones/ADR-006-solo-android.md).


Fecha: 3 de diciembre de 2026, America/Lima. Fuentes revisadas: `796ce4e`.

## Preparación y alcance

La consulta del responsable mostró los mismos recibos de octubre y noviembre
de 2026 en `empresa_agua.recibos` y `nivora.recibos` para el suministro `13100390`.
Septiembre no tenía recibo en ninguna de esas bases. El receptor Windows estaba
registrado, con permiso concedido y preferencia activa.

Se insertó exclusivamente en `nivora.recibos` el recibo ficticio
`DEMO-AUTO-202609-13100390`, periodo `2026-09-01`, importes y consumo cero,
disponibilidad `2026-12-03`, vencimiento `2026-12-10`, tarifa `DEMO-AUTO`, versión 1.
MySQL confirmó una inserción, sin duplicados ni advertencias. No se insertaron
filas manualmente en `avisos_recibo` ni en las colas de entrega. Tampoco se usó el
botón de aviso técnico para generar este evento.

Este caso comprueba la generación automática desde un recibo almacenado y su
entrega por WNS. La importación desde Empresa de Agua conserva sus evidencias
previas; no se presenta la inserción controlada como otra prueba de importación.
No se modificaron los recibos existentes de octubre o noviembre.

## Resultado observado

| Dato | Resultado recibido |
| --- | --- |
| Recibo | `DEMO-AUTO-202609-13100390` |
| Periodo | `2026-09-01` |
| Tipo de evento | `RECIBO_DISPONIBLE` |
| Registro automático, Lima | `2026-12-03 15:27:10.599345` |
| Registro automático, UTC | `2026-12-03 20:27:10.599345` |
| Cola Windows | `ACEPTADA` |
| Intentos | 1 |
| Consulta recibo / aviso / receptor / entrega | Una fila |
| Presentación visual | Win+A: «Tu recibo está disponible», «Abre Nivora para consultar el detalle», hora 15:27, emisor `Nivora_wns_receptor` |

El responsable recibió la instrucción de cerrar Nivora con la X, conservando los
servicios activos. La captura muestra el aviso en el panel del sistema; no se
tomó una lista de procesos para este nuevo evento. La ausencia comprobada de los
procesos antes del envío y la apertura al pulsar conservan las pruebas técnicas
anteriores, descritas en [la validación Windows](../../tecnologia/nivora-frontend/documentacion/validacion-recepcion-windows.md).

La captura muestra también un aviso técnico anterior del receptor aislado
`Nivora_wns_prueba`. Se distingue del nuevo aviso de recibo del receptor integrado.
El texto visual no contiene el periodo ni el número de recibo; la asociación con
septiembre se apoya en la consulta posterior y en la coincidencia de la hora.
La aceptación del proveedor y la presentación visual son evidencias separadas;
en este caso se recibieron ambas.

**Resultado: aprobado para recibo disponible y recepción Windows.** No se afirma
otra presentación física automática de alerta de consumo ni de FCM en este caso.
Esos recorridos conservan sus pruebas automatizadas y las comprobaciones físicas
técnicas anteriores; no se solicitaron repeticiones adicionales al responsable.

## Retirada del dato de demostración

La primera salida de limpieza confirmó la eliminación del aviso y del recibo,
sin marcas de lectura afectadas. La consulta final conservó exclusivamente
`EA-202610-13100390` y `EA-202611-13100390`. Los tres borrados de las colas
fallaron con MySQL 1046 porque no se había seleccionado la base actual.

La corrección seleccionó `nivora` y retiró exclusivamente las entregas de
`RECIBO_DISPONIBLE`, periodo `2026-09-01`, suministro `13100390` y fecha original
del aviso `2026-12-03 20:27:10.599345` UTC. La salida recibida confirmó una fila
WNS, una FCM y cero Web Push, sin errores. No se borraron receptores, dispositivos,
permisos ni preferencias. No se cambia el resultado observado al retirar después
los datos de la prueba.

**Limpieza completada y caso cerrado.** La existencia de una entrega FCM retirada
no acredita presentación visual en el Samsung; no se consultó su estado final
ni se recibió otra captura Android para este evento.

El [resumen estructurado](evidencias/aviso-automatico-windows-2026-12-03.json)
conserva los valores recibidos y la huella de la captura original, sin copiar
su fondo de navegador y conversaciones al repositorio.
