# ADR-006: Nivora solo para celulares Android

- **Estado:** Aceptado por el responsable.
- **Fecha:** 2026-12-05, America/Lima.
- **Base:** `d4d68ba`, más el instalador Windows aplicado sin commit.
- Sustituye el alcance Android/Windows de ADR-005. Conserva Java, MySQL, Flutter y Clean Architecture.

## Decisión

Se entrega únicamente la aplicación Android. Se mantienen acceso por suministro
y DNI, consumo, historial, costos, proyección, comparación, estadísticas, recibos,
bandeja, administración con permisos y recepción Firebase FCM.

Se retiran el proyecto nativo Windows, sus adaptadores Dart, receptor WNS,
endpoints, emisores y repositorios WNS del backend, herramientas de escritorio,
instalador y opción Windows de Jenkins. No se prepara iPhone ni cliente web.
El adaptador independiente Web Push del backend se conserva como capacidad
previa; no constituye un cliente web de entrega.

## Servicios y datos

La PC Windows sigue ejecutando MySQL, Empresa de Agua, backend, ngrok y Jenkins.
Los scripts PowerShell y la etiqueta `windows` del nodo describen ese entorno.
El APK de presentación usa HTTPS de ngrok; requiere el PC y el túnel activos.

El cambio no ejecuta SQL ni elimina datos, cuentas o preferencias. Las tablas
WNS anteriores pueden permanecer inactivas. Retirar el script 25 de fuentes no
deshace esa migración. Se conserva la firma Android externa para actualizar el
APK instalado, con versión propuesta `1.0.1+2`.

## Validación

Las evidencias y cifras anteriores mantienen fecha y versión. No validan este
ajuste. Faltan las suites actuales, la compilación firmada y la comprobación
física del APK actualizado. Véase [ajuste Android](../07-distribucion/ajuste-solo-android.md).
