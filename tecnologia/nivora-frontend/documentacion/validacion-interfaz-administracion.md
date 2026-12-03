# Validación de interfaz administrativa

Base del repositorio: `fd390b4bc782c3f0855b20689ef9c936ccc7848b`.
Fecha del recorrido: 3 de diciembre de 2026. Horas expresadas en `America/Lima`.
Estado de implementación: interfaz administrativa con corrección de Atrás posterior
al commit `6f869a9`, que contiene el cierre documental de Windows.
La entrega incluye Flutter y el ajuste Java/OpenAPI para el DNI administrativo;
no agrega migraciones SQL.

## Verificaciones de desarrollo

| Área | Resultado |
| --- | --- |
| Suite Flutter completa | 674 pruebas correctas |
| Flutter analyze | Sin observaciones |
| Regresión existente | 594 pruebas de consulta, configuración y recepción nativa conservadas |
| Administración nueva | 69 pruebas: 38 de contrato/HTTP, 10 de controlador, 8 de pantalla, 6 de auditoría, 4 de DNI y 3 de Supervisión |
| Retroceso de Android | 11 pruebas adicionales de navegación, conservación de sesión, formularios, cambio obligatorio y salida confirmada |
| Transporte | Servidor HTTP local real, Bearer, rutas, cuerpos y estados de las 24 operaciones |
| Sesiones | Cambio obligatorio, inactividad, 401, 403, 429, cierre y descarte de respuestas tardías |
| Alcance | Rechazo de respuesta de otro suministro/cuenta y rutas inválidas |
| DNI administrativo | Ocho dígitos con ceros iniciales; rechazo de máscaras y tipos incorrectos; pantallas a 320 y 1200 px |
| Backend actualizado | 831 pruebas correctas; incluye autorización del DNI completo y paginación |
| Formularios | Revisión y confirmación; claves ocultas y ausentes del resumen |
| Tarifas | Tipos numéricos, escala decimal, editor de tramos y revisión consultada |
| Diseño adaptable | Secciones a 320 y 1200 px, texto ampliado y ausencia de desbordamientos en esos casos |

La revisión 3 se comprobó en Linux con Flutter 3.50.0/Dart 3.14.0; se conserva el
lockfile. Las identidades de las pruebas automatizadas son ficticias y su servidor
HTTP es local al entorno de desarrollo. Ese entorno no accedió al MySQL ni al
backend de la laptop. El backend pasó con Java 21 y compilador Eclipse 3.38 en
una configuración temporal; el `pom.xml` entregado conserva su configuración.
El usuario confirmó después la compilación nativa del backend en Windows con
**831 pruebas aprobadas**, sin depender de esa configuración temporal.

## Recorrido confirmado en Windows

Las siguientes comprobaciones proceden de las capturas y confirmaciones del
usuario contra sus servicios locales. Las 663 pruebas de Flutter corresponden
al entorno de desarrollo: la última salida completa de pruebas compartida desde
Windows fue la de la revisión 2, con 660, análisis limpio y build correcto.
La ejecución de la revisión 3 quedó comprobada visualmente al desaparecer el
fallo de incidencias y continuar el recorrido administrativo.

| Función | Evidencia y resultado |
| --- | --- |
| Acceso y cierre | Ingreso con la cuenta principal, navegación entre secciones y cierre para cambiar de cuenta |
| Auditoría histórica | Página de 20 eventos abierta sin error; creación inicial presentada como **Sin actor registrado** y rótulo limitado a la cuenta consultada |
| Suministros y accesos | Un suministro verificado; listado de 20 accesos históricos, con DNI completo y fechas de cada acceso |
| Lecturas | 110 lecturas guardadas, sin incidencias de lecturas ni recuperaciones abiertas en la consulta mostrada |
| Recibos | Dos recibos; último periodo consultado `2026-11` |
| Incidencias | Consulta corregida abierta; un incidente histórico de recuperación `ERROR_FUENTE`, ya resuelto |
| Reintento de recibos | A las 12:15 se mostró **Reintento programado. La sincronización todavía debe ejecutarse.**; se confirma la aceptación de la programación |
| Tarifas | Publicación de prueba, revisión 1 a las 12:32; consulta histórica de esa revisión con una asignación |
| Calendario mensual | Publicación de una regla futura, revisión 1 a las 12:39; el periodo actual continuó en diciembre de 2026 |
| Alertas | Deshabilitación guardada a las 12:42, seguida de restauración a las 12:44; estado final habilitada y efectiva **Sí/Sí** |
| Alta de cuenta | `prueba.interfaz`, creada a las 12:48, activa, sin gestión de administradores y con cambio de clave obligatorio |
| Primer acceso y clave propia | Acceso limitado a Mi clave, cambio obligatorio, cierre y nuevo ingreso; inicio mostrado a las 12:53 sin Administradores |
| Permiso de gestión | Concesión a las 12:56; posterior ingreso con Administradores visible y listado de cuentas disponible |
| Estado de cuenta | Desactivación a las 12:58 y reactivación a las 12:59; ambos estados persistidos |
| Auditoría de la cuenta de prueba | Eventos visibles de creación, ingresos, cambio de clave, concesión de gestión y desactivación/reactivación |
| Restablecimiento | Aplicado desde la cuenta principal a las 13:13; la ficha mostró **Cambio de clave pendiente: Sí** |
| Ingreso posterior al restablecimiento | El usuario confirmó cambio de clave e ingreso posterior; captura de las 13:17 con el menú administrativo completo |
| Cierre de la cuenta de prueba | Gestión retirada a las 13:18 y cuenta desactivada a las 13:19; ficha final con activa **No**, gestión **No** y cambio pendiente **No** |

La ficha final fue consultada desde la cuenta principal, que siguió disponible.
La cuenta anterior `admin.prueba` no se usó para estas modificaciones.
No se incorporan claves, tokens, hashes ni los DNI reales a esta documentación.

## Recorrido breve confirmado en Samsung y corrección de Atrás

El APK debug de `6f869a9` se compiló en el PC y se instaló mediante ADB. Las capturas
del Samsung Galaxy S22 (SM S901U, Android 13) muestran el inicio administrativo,
la consulta de incidencias del suministro probado y el formulario de control de
alertas con sus textos, casilla y botones visibles. La incidencia mostrada estaba
resuelta y conservaba su resolución de las 11:01; no es un error nuevo de la interfaz.

Durante ese recorrido el usuario informó que el botón Atrás de Android salía de
Nivora y obligaba a ingresar de nuevo. Dos pruebas reprodujeron la ausencia de
retorno al inicio antes de la corrección, a 320 y 1200 px. La actualización añade
navegación local para formularios/secciones y confirmación de salida desde el inicio,
tanto en administración como en consulta. La suite completa suma **674 pruebas
aprobadas** y el análisis queda sin observaciones en desarrollo. El usuario compiló
el APK corregido en el PC (82,0 s) y, después de actualizar el Samsung y realizar
la comprobación indicada, confirmó que la sesión se mantiene. Esa confirmación
corresponde al recorrido administrativo con Atrás; no se atribuye una nueva
comprobación física completa de todas las secciones de consulta.

Detalle: [correccion-boton-atras.md](correccion-boton-atras.md).

## Datos de las publicaciones de prueba

La asignación publicada para el suministro probado usa código `DEMO-ADMIN`,
versión 1 y nombre **Tarifa de prueba administrativa**. Su vigencia comienza el
`2099-01-01`; la asignación abarca desde esa fecha hasta el `2099-02-01`, exclusivo.
El cargo fijo es S/ 5.00 y los precios de agua son 1.50 para 0–10 m³, 2.20 para
10–20 m³ y 3.00 desde 20 m³ sin tope. IGV y alcantarillado quedaron sin registro;
esa ausencia no se interpreta como un precio cero.

La regla mensual publicada comienza en `2099-01`, con día de inicio 1. La consulta
del periodo actual mantuvo `2026-12`, desde el 1 de diciembre de 2026 a las 00:00
hasta el 1 de enero de 2027 a las 00:00, fin exclusivo. Ambas publicaciones de
prueba permanecen guardadas para fechas futuras; no se borraron al cerrar la cuenta.

## Correcciones verificadas durante el recorrido

1. Auditoría: el evento inicial permite actor nulo, que se muestra sin atribuirlo
   a otro usuario. Las consultas de cuenta dejan de heredar un suministro ajeno.
2. DNI: el endpoint de accesos entrega ocho dígitos a administradores autorizados
   mediante `CONSULTAR_ACCESOS`; se mantiene la autorización del servidor.
3. Supervisión: Consultar incidencias deja de sobrescribir el recurso de reintento.
   Se agregaron tres pruebas de regresión y se confirmó la consulta en Windows.

Detalles: [auditoría](correccion-auditoria-administrativa.md),
[DNI administrativo](dni-administrativo.md) y
[consulta de incidencias](correccion-consulta-incidencias.md).

## Límites de la evidencia y comprobaciones adicionales

- La programación manual del reintento está confirmada. La captura del estado
  posterior aún mostraba una ejecución anterior a la solicitud; no acredita por
  sí sola una sincronización causada por ese reintento. También se observó una
  ejecución exitosa del planificador de lecturas, sin atribuirla a la acción manual.
- Se confirmó el recorrido breve de acceso, consulta y visualización del formulario
  en el Samsung y la conservación de sesión con Atrás después de actualizar el APK.
  Ese recorrido breve no equivale a repetir todos los casos de Windows.
- Este recorrido no es una nueva prueba de carga ni demuestra que se hayan
  ejecutado físicamente todos los casos de error, concurrencia o autorización.
  Esos casos están cubiertos en las suites en la medida indicada por sus pruebas.
- El cierre documental que ya quedó en `6f869a9` no modificaba código. La corrección
  posterior de Atrás sí modifica Flutter y requiere recompilar para cada plataforma
  que se use. No cambia Java, SQL, dependencias ni el contrato de la API.
- El cierre posterior a la confirmación del Samsung solo actualiza documentación.
  Sobre el APK corregido ya instalado no requiere otra compilación ni reinstalación.
