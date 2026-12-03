# Validación de recepción Windows

Fecha de la entrega: 3 de diciembre de 2026. Base del repositorio: `16da9e7`.

## Evidencia física recibida

| Comprobación del receptor aislado | Resultado del PC Windows 10 x64 |
| --- | --- |
| Compilación | Correcta, C++ v143 y SDK 10.0.26100.0 |
| Procesos antes del envío | Nivora y receptor aislado ausentes |
| Intento | 03/12/2026 02:01:58, hora de Lima |
| Prueba nueva | `373b3018` |
| Microsoft / WNS | HTTP 200 / 200 |
| Activación | `Push` |
| ID de notificación | `8409` |
| Estado Shell | `ACEPTA_NOTIFICACIONES` |
| Historial propio | `ENCONTRADA` |
| Presentación | Captura Win+A: aviso nuevo visible a las 02:02 |

Esta evidencia corresponde a `nivora_wns_prueba.exe`, identidad
`pe.nivora.PruebaWns`. No se atribuye al receptor integrado, cuya identidad es
`pe.nivora.Consulta`.

## Verificaciones de código de esta entrega

| Verificación | Resultado |
| --- | --- |
| Backend completo y JAR | 830 pruebas; 0 fallos, 0 errores, 0 omitidas |
| Flutter completo | 594 pruebas correctas |
| Flutter analyze | Sin observaciones |
| Verificador WNS PowerShell | 40 casos correctos |
| Transporte aislado PowerShell | 63 casos correctos |
| Herramienta de prueba integrada | 18 comprobaciones correctas |
| C++ reglas de la prueba aislada | 11 casos correctos |
| C++ contrato del aviso integrado | 16 casos correctos |
| PowerShell / proyectos XML / referencias OpenAPI | Sintaxis y referencias revisadas |

Las pruebas de desarrollo se ejecutaron en Linux, con JDK 21.0.13.1, Flutter
3.50.1/Dart 3.14 y PowerShell 7.4.6. Los scripts productivos usan sintaxis/APIs
compatibles con Windows PowerShell 5.1. Las pruebas nativas puras verifican
contrato, fechas y rechazo de datos inválidos; no ejecutan WinRT ni sustituyen
la compilación MSVC. Las dependencias Flutter y del receptor aislado se conservan
sin actualización.

## Integración comprobada en el PC

El usuario ejecutó los siguientes pasos sobre Windows 10 19045.6466 x64:

| Comprobación | Evidencia recibida |
| --- | --- |
| Migración 25 en MySQL | Cuatro tablas WNS creadas y listadas |
| Backend | 830 pruebas, sin fallos, errores u omisiones; BUILD SUCCESS el 03/12/2026 a las 02:47 Lima |
| Flutter | Analyze sin observaciones; 594 pruebas correctas |
| Bundle Windows | `flutter build windows --debug` correcto en 84,2 segundos |
| Servicios | Salud 8081 y 8082 HTTP 200, UP; 02:57 Lima |
| Configuración de la app | Permiso concedido, activadas y receptor registrado; 02:59 Lima |
| Herramienta integrada | `ProbarRecepcionNivoraWindows.ps1` |
| Procesos antes del envío | `nivora_frontend` y `nivora_wns_receptor`: NO PRESENTE |
| Hora del envío | 03/12/2026 03:03:44, Lima (08:03:44 UTC) |
| API autenticada | HTTP 204: aceptación por WNS |
| Recepción nueva | Código `c0a63d3a`, ID de notificación `8415` |
| Presentación visual | Captura Win+A: «Nivora: aviso de prueba», mismo código `c0a63d3a`, hora 03:03 |

La captura muestra el emisor `Nivora_wns_receptor`, distinto del receptor aislado
`Nivora_wns_prueba`. Queda comprobado el recorrido aplicación/API/WNS/receptor
integrado y presentación de una prueba técnica nueva con ambos procesos ausentes
antes del envío. La confirmación visual procede de la captura; no se infiere
únicamente del HTTP 204 o del ID asignado por Windows.

Un primer intento fue detenido antes del envío porque todavía estaba activo al
menos uno de los procesos. El cierre posterior permitió repetir la prueba sin
modificar código ni omitir esa comprobación.

## Apertura y retirada comprobadas

El usuario confirmó expresamente que **pulsar el aviso abrió Nivora**. La captura
posterior del 03/12/2026 a las 03:08 Lima muestra el resultado de retirar y
consultar la recepción:

- Mensaje: **No hay un receptor vigente registrado**.
- Botón **Enviar aviso de prueba** deshabilitado.
- Permiso del sistema concedido y preferencia general activada conservados.
- Bandeja presente, con filtro **Todos los avisos** y acción **Actualizar notificaciones**.

La captura confirma la baja consultada en el servidor y la disponibilidad de la
interfaz de bandeja. No prueba por sí sola la ausencia de presentación de un
mensaje que ya estuviera en tránsito; ese caso tiene guardas locales en el
receptor y cobertura de código, sin comprobación física adicional en esta sesión.

## Estado al cerrar estas comprobaciones

| Comportamiento en este Windows | Resultado |
| --- | --- |
| Registro de recepción desde Nivora | Confirmado en servidor |
| Prueba técnica con Nivora y receptor ausentes antes del envío | Aviso visible con código coincidente |
| Apertura al pulsar el aviso | Confirmada por el usuario |
| Retirada del receptor del suministro | Confirmada por consulta y captura |
| Bandeja después de retirar recepción | Interfaz disponible |
| Reactivación al terminar | Acción pendiente del usuario: registrar y comprobar recepción |

La recepción integrada de la prueba con la app cerrada queda **confirmada en este
equipo**. Para dejarla operativa después de la baja de prueba, se debe pulsar
**Registrar recepción Windows** y **Comprobar recepción**. No requiere cambiar
fuentes, repetir la migración ni recompilar.

## Alcance de la validación final

En la validación final del sistema se debe confirmar un aviso de negocio nuevo
de la cola WNS sin alterar datos históricos de facturación. La prueba técnica
no acredita por sí sola ese evento real. Su contrato, cola, concurrencia y
despacho tienen pruebas automatizadas, que son evidencia distinta de la física.

No se certifican aún instalación firmada/MSIX, distribución a otros equipos,
disponibilidad continua del backend ni entrega garantizada bajo todas las
políticas de Windows. El registro público de Entra y las credenciales locales
existentes siguen siendo los usados en esta comprobación.
