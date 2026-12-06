# Nivora: aplicación para Android y Windows

Frontend con acceso mediante código de suministro y DNI, consumo actual,
historial mensual, costos estimados, proyección mensual, comparación de meses,
estadísticas con gráfico mensual, recibos y bandeja de notificaciones,
actualización manual y cierre de sesión. Usa el contrato
existente de `nivora-backend`; no contiene un acceso de demostración ni datos simulados
en la aplicación.

## Ejecutar las comprobaciones

Requiere Flutter 3.50.0 y Dart 3.14.0. Desde esta carpeta, ejecuta cada comando por separado:

```cmd
flutter pub get --enforce-lockfile
```

```cmd
flutter analyze
```

```cmd
flutter test
```

## Probar en el Samsung Galaxy S22

En un equipo de 4 GB, cierra el emulador y Android Studio. Compila antes de iniciar los
servicios Java para reducir el uso simultáneo de memoria. La configuración de Gradle
conserva un máximo de 1 GB de heap y un trabajador. Evita abrir todo el repositorio en
VS Code: abre solamente `tecnologia/nivora-frontend`.

1. Conecta el teléfono mediante la depuración inalámbrica ya emparejada. La dirección
   IP y el puerto se consultan en **Depuración inalámbrica**, en la pantalla principal;
   el puerto de emparejamiento es distinto y no sirve para `adb connect`.
2. Compila el APK actualizado, con los servicios Java detenidos:

```cmd
flutter build apk --debug
```

3. Inicia `empresa-agua` en el puerto 8081 y `nivora-backend` en el puerto 8082 con su
   configuración habitual. MySQL debe estar disponible y la integración de identidad
   del backend configurada. El suministro debe existir y el DNI debe ser válido para
   la fuente de identidad. No introduzcas tokens de APIs externas en el frontend.
4. Conecta el teléfono; sustituye la dirección si cambió:

```cmd
"%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" connect 192.168.18.41:44219
```

5. Habilita el acceso desde el teléfono al backend local:

```cmd
"%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" -s 192.168.18.41:44219 reverse tcp:8082 tcp:8082
```

6. Instala el APK que acabas de compilar, sin repetir Gradle:

```cmd
"%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" -s 192.168.18.41:44219 install -r "build\app\outputs\flutter-apk\app-debug.apk"
```

7. Abre Nivora directamente:

```cmd
"%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" -s 192.168.18.41:44219 shell am start -S -n pe.nivora.nivora_frontend/.MainActivity
```

Esta ruta permite comprobar la app sin esperar la conexión del servicio de
depuración de Flutter. El reinicio de la app requiere volver a ingresar.

La aplicación usa `http://127.0.0.1:8082` durante el desarrollo. `adb reverse` conecta
ese puerto del teléfono con el mismo puerto de la PC; también funciona por ADB
inalámbrico. Repite el paso del puente si reinicias o reconectas el teléfono.

Para trabajar con recarga de cambios cuando los servicios ya estén iniciados y haya
memoria disponible, el siguiente ayudante conecta, comprueba ADB, crea el puente y
realiza `flutter run`:

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -File herramientas\IniciarCelular.ps1 -Dispositivo 192.168.18.41:44219
```

`Bypass` se aplica solamente a ese proceso de PowerShell. Para un dispositivo USB
se puede pasar su identificador en lugar de la dirección IP.

## Probar en Windows

Con el backend local disponible:

```cmd
flutter run -d windows
```

La interfaz se adapta al ancho de la ventana. El código de suministro se mantiene
como texto para conservar sus ceros iniciales. El DNI debe tener ocho dígitos.

## Comportamiento y contrato

- `POST /api/v1/acceso/consulta/sesiones`: crea la sesión con suministro y DNI.
- `GET /api/v1/acceso/consulta/consumo-actual`: consulta con el Bearer de la sesión.
- `GET /api/v1/acceso/consulta/historial?meses=12`: historial con el mismo Bearer.
  Se carga al abrir **Historial mensual**, permite elegir 3, 6 o 12 meses,
  recorrer ventanas anteriores y regresar a los últimos meses. `hasta=AAAA-MM`
  se envía al navegar; el primer rango lo decide el backend en hora de Lima.
- `DELETE /api/v1/acceso/consulta/sesion`: revoca la sesión al salir.
- `GET /api/v1/acceso/consulta/costos?meses=3`: costo del mes actual y de
  3, 6 o 12 meses anteriores. Se consulta al abrir **Costos estimados**.
  Cada mes muestra un total estimado, un subtotal conocido cuando faltan
  conceptos, o el motivo que impide estimar. El detalle conserva las unidades,
  la cobertura, los conceptos disponibles y la tarifa aplicada.
- `GET /api/v1/acceso/consulta/proyeccion`: proyección del consumo y del costo
  del mes actual, usando el mismo Bearer. Se carga al abrir **Proyección mensual**.
  Distingue lo observado, el volumen proyectado y el total o subtotal proyectado.
  Explica cuándo faltan lecturas, cobertura o tiempo suficiente para proyectar.
- `GET /api/v1/acceso/consulta/comparacion`: compara el consumo y el costo
  estimado de dos meses. Se carga al abrir **Comparación**; inicialmente el
  backend elige el actual y el anterior. Los selectores permiten comparar
  dos meses entre el actual y sus doce anteriores, enviando `periodoBase`
  y `periodoComparado`. Muestra diferencias con signo, cobertura y avisos
  sobre periodos en curso, duraciones y tarifas diferentes. Cuando faltan
  totales, puede conservar la diferencia de consumo sin inventar un costo.
- `GET /api/v1/acceso/consulta/recibos?limite=12`: recibos emitidos guardados
  para el suministro de la sesión. Se carga al abrir **Recibos**. Cada tarjeta
  muestra número, periodo, consumo facturado, importe definitivo y vencimiento.
  Al desplegarla aparecen los cargos, la disponibilidad, la tarifa, la fecha
  de recepción y los límites del periodo facturado. Se avisa cuando difiere
  del periodo de análisis de Nivora. Permite consultar recibos anteriores con
  `antesDe=AAAA-MM` y volver a los más recientes.
- `GET /api/v1/acceso/consulta/estadisticas?meses=12`: serie cronológica de
  meses anteriores con un resumen de los que tienen cobertura completa.
  Se carga al abrir **Estadísticas** y permite elegir 3, 6 o 12 meses.
  Presenta un gráfico de columnas verticales con meses abajo y escala común
  de consumo en m³ al costado, seguido de total, promedio, mínimo y máximo.
  Tocar una columna selecciona su detalle de cobertura y fechas. Los parciales
  conservan su volumen; los meses sin datos se distinguen de los ceros.
- `GET /api/v1/acceso/consulta/notificaciones?limite=20&soloPendientes=false`:
  bandeja de alertas de consumo y avisos de recibos. Se carga al abrir
  **Notificaciones**. Permite filtrar pendientes, desplegar el detalle,
  actualizar y cargar más sin perder los avisos anteriores, usando el cursor
  `siguienteAntesDe`. El contador indica los avisos mostrados.
- `PUT /api/v1/acceso/consulta/notificaciones/{id}/leida`: marca un aviso solo
  cuando se recibe HTTP 204. La lectura se guarda por suministro y se comparte
  entre sesiones y personas que lo consultan. Abrir el detalle no marca el aviso.
  Actualizar recupera la fecha del servidor; leer no cambia el pago de un recibo.
- `GET/PUT /api/v1/acceso/consulta/notificaciones/dispositivos/{uuid}`: permiso
  del sistema y activación para esta instalación y el suministro de la sesión.
  Se sincroniza al ingresar y al volver a la app. Solicitar permiso y activar
  son acciones distintas; revocar el permiso desactiva la preferencia.
- El token se mantiene únicamente en memoria. El formulario con el DNI se destruye
  al ingresar. El cierre de la aplicación no conserva el acceso.
- Al vencer la sesión o recibir 401 en una consulta, se borran los datos y vuelve
  el formulario. Se comprueba el vencimiento también al regresar a la aplicación.
- 400, 401, 429, 503, desconexiones, respuestas inválidas y espera agotada tienen
  mensajes visibles. `Retry-After` impide repetir el acceso antes de tiempo.
- Si falla una actualización, se identifica el resultado anterior como tal.
  En historial solo se conserva el resultado si pertenece al mismo filtro.
  Cambiar de rango elimina los meses anteriores mientras se consulta el nuevo.
- Si falla el cierre remoto, se elimina la sesión local y se informa que no se
  pudo confirmar la revocación; el servidor conserva su vencimiento habitual.
- Los valores de consumo se conservan como cadenas decimales exactas. `SIN_DATOS`
  e `INCOMPATIBLE` no se representan como cero. Se indica la cobertura parcial,
  el tramo medido y la última lectura; las fechas se muestran en hora de Lima.
- Las peticiones tienen un límite total de 20 segundos y no siguen redirecciones.

Los detalles de cobertura, navegación y comprobación del historial están en
[Historial mensual](documentacion/historial-mensual.md).
La consulta en soles, sus estados y las pruebas manuales se describen en
[Costos estimados](documentacion/costos-estimados.md).
Los supuestos, estados y comprobaciones de la nueva pestaña están en
[Proyección mensual](documentacion/proyeccion-mensual.md).
La selección de periodos y la lectura de diferencias se describen en
[Comparación mensual](documentacion/comparacion-mensual.md).
La presentación de importes emitidos y la navegación están en
[Recibos](documentacion/recibos.md).
Las reglas del resumen y la lectura de las barras se describen en
[Estadísticas y gráfico mensual](documentacion/estadisticas.md).
Los tipos de avisos, la lectura compartida y sus comprobaciones se describen en
[Bandeja de notificaciones](documentacion/notificaciones.md).
El permiso de Android/Windows, la identidad por instalación y las pruebas locales
se describen en [Configuración de notificaciones](documentacion/configuracion-notificaciones.md).

El HTTP de desarrollo se limita a direcciones locales. Android permite tráfico en
claro local solamente en la variante `debug`; la variante de publicación utiliza
HTTPS con certificados válidos. El [procedimiento de entrega Android](../../docs/07-distribucion/README.md)
crea una firma privada fuera del repositorio y compila con
`--dart-define=NIVORA_API_URL=https://TU_SERVIDOR`, usando el origen real.
`release` requiere la firma de entrega; `debug` conserva su firma de desarrollo.
La presentación por Internet utiliza ngrok hacia el backend local en 8082.
La [validación del APK de entrega](../../docs/07-distribucion/validacion-android-ed9da2f.md)
confirma compilación en Windows, firma, instalación y avisos visibles en el
Android elegido, con la app abierta y después de retirarla de Recientes.
La distribución Windows sigue pendiente dentro del bloque 5.

## Alcance de esta entrega

Esta entrega conecta el acceso, el resumen, el historial, los costos, la proyección,
la comparación, las estadísticas, los recibos y la bandeja de notificaciones al
backend existente. Las pantallas administrativas y la recepción nativa se describen en las
secciones siguientes. El ícono sigue siendo
el de Flutter; el nombre visible de la aplicación ahora es Nivora.

Las pruebas usan respuestas controladas, incluidas peticiones HTTP locales reales.
La comprobación contra MySQL, la empresa de agua y la fuente de identidad debe
realizarse con los servicios del entorno local. No se requiere modificar el backend
para aplicar estos archivos.
La bandeja utiliza los scripts existentes 14, 15 y 16 del backend; si aún no se
aplicaron en un entorno, consulta su documentación antes de probarla.

## Recepción nativa Android

La integración FCM y su configuración se describen en
[recepcion-nativa.md](documentacion/recepcion-nativa.md). Requiere proyecto Firebase,
configuración Android y la nueva migración del backend.

## Recepción nativa Windows

Ver [recepcion-windows.md](documentacion/recepcion-windows.md) para la integración
WNS, migración 25, compilación del receptor y prueba con Nivora cerrada.
El receptor aislado y el bundle integrado se compilaron en el PC. La prueba
integrada `c0a63d3a` apareció con ambos procesos cerrados antes del envío. La
apertura por clic y la retirada también se confirmaron; la evidencia está en
[validacion-recepcion-windows.md](documentacion/validacion-recepcion-windows.md).

## Interfaz administrativa

El acceso inicial incorpora **Acceso de administración**, con sesiones propias,
cambio obligatorio de clave y secciones según permisos. Incluye cuentas/auditoría,
suministros/accesos, tarifas, calendario, alertas y supervisión con reintentos.
Ver [interfaz-administracion.md](documentacion/interfaz-administracion.md) para
compilar y probar, y [validacion-interfaz-administracion.md](documentacion/validacion-interfaz-administracion.md)
para la evidencia de desarrollo, el recorrido confirmado en Windows y sus límites.

La revisión 1 de la interfaz corrige la auditoría histórica sin actor y los
rótulos de suministro heredados en consultas de cuentas. Ver
[Corrección de auditoría](documentacion/correccion-auditoria-administrativa.md).

La revisión 2 presenta el DNI completo en los accesos autorizados del panel de
administración. Requiere recompilar y reiniciar también el backend. Consulta
[DNI administrativo](documentacion/dni-administrativo.md).

La revisión 3 corrige la consulta de incidencias en Supervisión. Si ya aplicaste
la revisión 2, basta con volver a compilar Flutter; los servicios pueden seguir
activos. Consulta [la corrección de incidencias](documentacion/correccion-consulta-incidencias.md).

El cierre documental del 3 de diciembre registra las pruebas de tarifas,
calendario, alertas y ciclo de la cuenta administrativa de prueba en Windows.
Sobre la revisión 3 ya instalada solo se copian los documentos; no requiere
recompilación ni reinicio de servicios. Ese cierre quedó incluido en `6f869a9`.

El recorrido breve posterior en el Samsung SM S901U confirmó acceso administrativo,
consulta de incidencias y visualización del formulario de alertas. Se detectó que
Atrás salía de la aplicación. La corrección posterior conserva la sesión al volver
entre secciones y pide confirmación antes de salir desde el inicio. Son **674
pruebas** aprobadas en desarrollo y análisis limpio. Después de compilar e instalar
el APK corregido, el usuario confirmó en el Samsung que la sesión se mantiene al
usar Atrás. El cierre posterior solo registra ese resultado en documentación; no
requiere otro APK ni cambia el backend.
Consulta [correccion-boton-atras.md](documentacion/correccion-boton-atras.md).

## Validación final integrada

La auditoría de `796ce4e` vuelve a aprobar **674 pruebas Flutter**, con análisis
limpio y cobertura de líneas LCOV **94,54 %**. Las fuentes, pruebas y dependencias
no cambian en esta actualización documental. La
[matriz del sistema](../../docs/05-validacion-final/matriz-validacion-integrada.md)
y el [balance de regresión](../../docs/05-validacion-final/revision-796ce4e.md)
reúnen los resultados de las tres suites, la evidencia física y los límites.
El [registro de cierre](../../docs/05-validacion-final/recorridos-pendientes.md)
confirma la compilación Windows actual y el aviso automático de recibo visible
el 3/12 a las 15:27 Lima. La limpieza retiró el recibo y las entregas DEMO.
La revisión funcional acordada queda cerrada; no requiere reinstalar el APK ni
repetir los recorridos existentes. Conserva las reservas de evidencia indicadas
en la matriz y no se presenta como una evaluación con cinco participantes.
