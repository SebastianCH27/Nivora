# Manual de uso de Nivora

El alcance actual es agua potable. Windows muestra navegación lateral; el
celular permite elegir la sección administrativa desde el selector superior.

## Consulta del suministro

1. Abrir Nivora con conexión al backend configurado.
2. Introducir código de suministro y DNI de ocho dígitos. El DNI pertenece a
   quien consulta y puede diferir del titular; el código conserva ceros iniciales.
3. Esperar la confirmación del suministro y de identidad. Un fallo de fuente
   se informa como tal, sin convertirlo en suministro inexistente.
4. Consultar los módulos disponibles.

| Sección | Información |
| --- | --- |
| Consumo actual | Litros y m³, última medición y cobertura del periodo. |
| Historial | Meses y estados; ausencia de datos no equivale a consumo cero. |
| Costos | Estimación por tarifa y desglose con conceptos desconocidos separados. |
| Proyección | Estimación al cierre, supuestos y base, o motivo de indisponibilidad. |
| Comparación | Periodos, diferencias de consumo/costo y sentido de variación. |
| Estadísticas | Gráfico mensual y estados de los datos incluidos. |
| Recibos | Documento emitido, importe definitivo, disponibilidad y vencimiento; sin pagos. |
| Notificaciones | Bandeja del suministro, filtros, detalle y lectura confirmada. |

Actualizar consulta datos del backend, sin crear mediciones desde Flutter. Si
cambian lecturas o tarifas, los resultados pueden variar: comparar periodo,
fecha de medición y versión tarifaria, no dos condiciones distintas.

## Notificaciones por dispositivo

Comprobar permiso del sistema, activación para el suministro y receptor de la
plataforma. Cada instalación y suministro conserva su propia preferencia.
Android usa FCM y Windows WNS. El dispositivo necesita conexión y el backend
poder despachar. La bandeja conserva los avisos del servidor aunque esté
desactivado el permiso visual del sistema.

El alta del receptor o una respuesta de aceptación no prueban por sí solas la
presentación visual. El botón de aviso de prueba comprueba transporte; las
alertas y recibos automáticos dependen de sus eventos y del corte de registro o
activación del receptor. No se promete reenviar historial antiguo al registrarlo.

## Administración

Ingresar con cuenta vigente. Si requiere cambio obligatorio de clave, completarlo
antes de acceder al resto. Los permisos determinan las opciones visibles.

| Sección | Uso |
| --- | --- |
| Inicio | Secciones habilitadas y actualización de sesión/permisos. |
| Administradores | Cuentas, auditoría, creación, estado, gestión y restablecimiento autorizados. |
| Suministros y accesos | Suministros y registros; DNI completo bajo permiso administrativo. |
| Supervisión | Lecturas, recibos, intentos, reservas, incidencias y reintentos permitidos. |
| Tarifas | Versiones, tramos, vigencias, asignaciones y publicaciones. |
| Calendario mensual | Reglas mensuales y sus fechas de vigencia. |
| Alertas de consumo | Estado configurado/efectivo y cambio mediante revisión. |
| Mi clave | Cambio de la propia clave conforme a la política vigente. |

Para modificar: introducir datos, pulsar **Revisar cambio**, comprobar el resumen,
marcar la confirmación y pulsar **Confirmar cambio**. **Editar datos** vuelve al
formulario y **Cancelar** descarta lo pendiente. Revisar no equivale a guardar.
La clave nueva no se muestra en el resumen.

Programar un reintento confirma la solicitud, no su recuperación terminada.
Revisar después estado y hora; no repetir la escritura para capturar otro mensaje.
Cambiar la propia cuenta puede invalidar la sesión. Debe permanecer al menos un
gestor activo con su clave vigente.

## Navegación y salida

Atrás retrocede dentro de Nivora según el contexto: cierra el formulario pendiente
o vuelve al inicio. Desde el inicio solicita confirmar la salida; durante un
guardado protege la operación. Un cambio obligatorio de clave no se evita con
Atrás. El [registro de navegación](../../tecnologia/nivora-frontend/documentacion/correccion-boton-atras.md)
conserva los casos probados.

Cerrar sesión, vencer la sesión o terminar el proceso requiere ingresar de nuevo.
Conservar sesión al retroceder no implica conservarla después de salir.

## Ayuda

La [guía de ejecución](guia-ejecucion.md) cubre conexión y servicios. El
[cierre funcional](../05-validacion-final/revision-796ce4e.md) conserva las pruebas
Windows/Samsung y sus límites. [La guía de API](../../tecnologia/nivora-backend/documentacion/api.md)
detalla permisos, validaciones y respuestas.
