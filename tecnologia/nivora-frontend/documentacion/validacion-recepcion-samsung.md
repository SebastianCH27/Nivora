# Recepción Android comprobada en Samsung

Fecha de las pruebas: 2 de diciembre de 2026, zona horaria America/Lima.
Dispositivo: Samsung Galaxy S22, modelo SM-S901U, Android 13/API 33.
Base de desarrollo: `0c443f7`, más los incrementos de recepción FCM, aviso técnico
y herramienta de comprobación. El nuevo commit lo realiza el usuario después
de revisar los archivos de su copia local.

## Resultados físicos

| Estado antes del envío | Evidencia disponible | Resultado observado |
|---|---|---|
| Aplicación abierta | Captura del panel Android con «Nivora: aviso de prueba» y pantalla de Nivora con la aceptación por Firebase. | El aviso apareció. Al pulsarlo, el usuario compartió la pantalla de Nivora abierta. |
| Segundo plano | Consola de la laptop: proceso ACTIVO EN SEGUNDO PLANO antes del envío, 02/12/2026 22:25:48 (Lima), HTTP 204. | El usuario confirmó que llegó un aviso nuevo al celular. |
| Proceso cerrado | Consola de la laptop: proceso NO PRESENTE antes del envío, 02/12/2026 22:29:52 (Lima), HTTP 204. | El usuario confirmó que apareció un aviso nuevo sin abrir previamente Nivora. |

La aceptación por Firebase y la presentación en pantalla son evidencias distintas.
La herramienta conserva `Resultado visual: PENDIENTE` porque no puede observar
el panel del celular. Las confirmaciones físicas de este registro proceden del
usuario; no se deducen únicamente de HTTP 204.

Extractos de las dos ejecuciones, sin DNI, token ni identificador de instalación:

```text
Estado que se comprobara: SegundoPlano
Proceso de Nivora antes del envio: ACTIVO EN SEGUNDO PLANO
Hora local del envio: 2026-12-02 22:25:48
Firebase acepto el aviso de prueba (HTTP 204).
```

```text
Estado que se comprobara: ProcesoCerrado
Proceso de Nivora antes del envio: NO PRESENTE
Hora local del envio: 2026-12-02 22:29:52
Firebase acepto el aviso de prueba (HTTP 204).
```

## Preparación y verificaciones en la laptop

- Firebase configurado para el paquete `pe.nivora.nivora_frontend`. Cuenta de
  servicio fuera del repositorio y configuración Android excluida de Git.
- Migración 23 aplicada: `dispositivos_fcm`, `receptores_fcm`, `entregas_fcm`.
- Migración 24 aplicada: `pruebas_recepcion_fcm`.
- Backend: `mvnw.cmd clean verify`, 796 pruebas, 0 fallos, 0 errores y 0 omitidas;
  BUILD SUCCESS y JAR generado.
- Flutter: dependencias con lockfile, análisis sin incidencias y 557 pruebas
  aprobadas. APK debug actualizado generado correctamente en 98,2 segundos.
- APK reinstalado con `adb install -r`: Success; conexión inversa del puerto 8082
  configurada. Se conservaron los datos y preferencias de la instalación.
- Empresa-agua y Nivora: HTTP 200 y salud UP. La consulta de suministro respondió
  200. La herramienta de identidad confirmó el DNI con HTTP 200 del proveedor.
- En Android: permiso CONCEDIDO, preferencia activa y receptor registrado.

## Incidencias observadas

La primera herramienta agregaba un cuerpo vacío a GET por la conversión del
parámetro string nulo. Se corrigió para omitir Body y ContentType en GET/DELETE,
conservando el JSON requerido por POST. Se verificaron 6 regresiones HTTP además
de los 16 casos locales anteriores de la herramienta. Los errores ahora indican
si ocurrieron al iniciar sesión, consultar el receptor o enviar el aviso.

También se observó un HTTP 503 al iniciar una sesión temporal. Se comprobaron las
fuentes de suministro e identidad, ambas con HTTP 200, y la ejecución posterior
completó la sesión y el envío. No se identificó la causa raíz de ese 503; no se
registra como un defecto corregido ni se atribuye sin evidencia a Firebase.

## Alcance confirmado

Los tres casos utilizaron avisos técnicos PRUEBA, enviados por el mismo emisor
FCM HTTP v1 del backend y presentados por el servicio nativo Android. El aviso no
creó recibos, lecturas, alertas de consumo ni entradas en la bandeja de negocio.

La prueba de proceso cerrado fue controlada: la herramienta pulsó Inicio,
terminó únicamente los procesos de Nivora que Android permitió cerrar con
`am kill --user current` y comprobó su ausencia mediante `pidof` antes de enviar.
No se utilizó `force-stop`. La herramienta creó y cerró su propia sesión temporal,
sin retirar el receptor ni cambiar la preferencia o la sesión de la aplicación.

Estas evidencias corresponden a este dispositivo con Internet, permiso concedido
y preferencia activa. No constituyen una garantía de entrega bajo cualquier
condición. La generación automática de avisos de negocio se valida por separado;
estas pruebas físicas no recorrieron su cola ni generaron un recibo real.

En este corte del 2 de diciembre la recepción nativa Windows seguía pendiente.
Se confirmó posteriormente el 3 de diciembre; véase el
[registro Windows](validacion-recepcion-windows.md). No se midió una cobertura
nueva para aquel incremento; la medición de 796ce4e está en el
[balance integrado](../../../docs/05-validacion-final/revision-796ce4e.md).
