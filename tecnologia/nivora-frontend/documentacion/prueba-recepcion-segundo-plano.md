# Pruebas de recepción: segundo plano y proceso cerrado

La prueba anterior confirmó un aviso visible con Nivora abierta y su apertura
al pulsarlo. Esta herramienta permite enviar otro aviso desde la laptop, después
de comprobar el estado del proceso Android. No requiere otro APK, cambios de
Firebase, migraciones ni recompilar los servicios.

## Preparación

1. Conserva empresa-agua en 8081, Nivora en 8082 y MySQL funcionando, como están
   ahora. Nivora debe haberse iniciado con su lanzador de Firebase.
2. Extrae este ZIP aparte y copia su carpeta `tecnologia` dentro de
   `C:\Users\HP\Desktop\Nivora`, combinando las carpetas. Solo agrega esta
   herramienta y su documentación; no reemplaza el código de la aplicación.
3. Mantén el Samsung conectado por ADB y con Internet. La dirección por defecto
   es `192.168.18.42:43739`, la última comprobada en esta sesión.
4. En el Samsung, Nivora debe conservar permiso concedido, preferencia activa
   y receptor registrado. Elimina solamente el aviso técnico anterior para
   distinguir el nuevo. No elimines tus recibos ni cambies sus estados.
5. Espera al menos 60 segundos desde el último aviso de prueba.

## Prueba 1: segundo plano

En una ventana nueva de **CMD** ejecuta:

```cmd
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-backend
powershell -NoProfile -ExecutionPolicy Bypass -File herramientas\ProbarRecepcionAndroid.ps1 -EstadoApp SegundoPlano
```

La herramienta lee únicamente el archivo del UUID de esta instalación debug,
mediante `adb run-as`, y valida su formato. No lee archivos de Firebase, tokens,
DNI guardados, preferencias de otras aplicaciones ni su bandeja.

1. Escribe el DNI del titular cuando lo solicite: la entrada permanece oculta.
   Se usa con el suministro `13100390` en la API local; no lo envíes al chat.
2. La herramienta crea una sesión temporal independiente y comprueba el receptor.
3. Cuando lo indique, abre Nivora en el celular y pulsa Enter **en la laptop**.
4. La herramienta pulsa Inicio mediante ADB, espera dos segundos, comprueba que
   el proceso sigue activo y envía el aviso técnico desde la laptop.
5. Debe imprimir `Proceso de Nivora antes del envio: ACTIVO EN SEGUNDO PLANO`
   y, si el proveedor lo acepta, `Firebase acepto el aviso de prueba (HTTP 204)`.
6. Sin abrir Nivora, despliega el panel de notificaciones del Samsung. Busca un
   aviso nuevo «Nivora: aviso de prueba». Comprueba su hora y conserva una captura.

La recepción visual se confirma mirando el panel. El programa deja siempre ese
resultado como PENDIENTE: un 204 no permite afirmar que haya aparecido en pantalla.

## Prueba 2: proceso cerrado

Hazla después de comprobar el resultado de la primera. Espera por lo menos un
minuto, elimina únicamente el aviso de prueba anterior y ejecuta en la misma CMD:

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -File herramientas\ProbarRecepcionAndroid.ps1 -EstadoApp ProcesoCerrado
```

1. Ingresa el DNI cuando se solicite y sigue las indicaciones.
2. La herramienta pulsa Inicio y termina únicamente el proceso de Nivora que
   quedó en segundo plano, con `adb shell am kill --user current`.
3. Comprueba mediante `pidof` que ya no está presente antes de enviar el aviso.
   Si sigue activo o la comprobación falla, detiene la prueba sin enviar.
4. Debe imprimir `Proceso de Nivora antes del envio: NO PRESENTE` y después
   la aceptación por Firebase si el envío funciona.
5. Mantén Nivora sin abrir y revisa el panel. Ver un aviso nuevo, junto con esa
   comprobación previa, aporta evidencia de recepción tras terminar el proceso.
   Después puedes tocarlo y comprobar la reapertura de Nivora.

Es una prueba controlada de terminación del proceso en segundo plano. No prueba
un reinicio del teléfono, un apagado, falta de Internet o entrega ilimitada en
cualquier condición. Deslizar una actividad desde Recientes no demuestra por sí
solo que el proceso haya terminado. La herramienta comprueba su ausencia.

No utilices «Forzar detención» de Ajustes para esta prueba: Firebase indica que
en Android la aplicación debe abrirse otra vez después de esa acción para volver
a recibir mensajes. `am kill` y `force-stop` son acciones diferentes.

## Si aparece un error

- Conexión ADB: ejecuta el comando de dispositivos e identifica la dirección
  marcada `device`. La presencia de dos conexiones del mismo Samsung se resuelve
  seleccionando una con su dirección explícita.

```cmd
"%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" devices -l
```

Si cambió, agrega `-DispositivoAdb IP:PUERTO` al comando de PowerShell.

- Identificador debug: abre Nivora y revisa Configurar notificaciones. La lectura
  automática requiere el APK debug que ya instalaste. No usa acceso root.
- Sesión: comprueba suministro y DNI localmente. No compartas ese dato.
- Receptor: abre Nivora, revisa permiso y preferencia y pulsa Comprobar recepción.
- Límite 429: espera los segundos que imprime el programa; no reintenta solo.
- Proceso todavía activo: abre Nivora, vuelve a dejarla preparada y repite el
  procedimiento; no se anuncia como proceso cerrado si `pidof` aún lo encuentra.
- Aceptado por Firebase sin aviso visible: registra ambos hechos por separado
  y comparte el texto de la consola y la captura del panel.

Cada ejecución cierra solamente la sesión temporal que creó en la laptop, incluso
si el envío falla. Mantiene el receptor, la preferencia y la sesión del celular.
Si el servidor no confirma esa baja, lo informa y esa sesión expirará según su
plazo configurado. No guarda DNI ni tokens en archivos ni los imprime.

## Validación de la herramienta

- Sintaxis revisada y ejecución de pruebas en PowerShell 7.4.6 sobre Linux.
- Sintaxis escrita para Windows PowerShell 5.1; su ejecución física se comprueba
  en la laptop del usuario.
- 12 casos con servidor HTTP local real y respuestas controladas: ambos estados,
  proceso todavía activo, UUID inválido, alcance de otra sesión, receptor inactivo,
  límite con Retry-After, rechazo, acceso denegado, respuesta inesperada,
  imposibilidad de consultar el proceso y DNI inválido.
- 4 casos adicionales del adaptador ADB mediante un ejecutable de prueba:
  conexión, lectura del UUID, ausencia de proceso y código de error.
- 6 regresiones HTTP: GET y DELETE sin Body ni ContentType; GET con nulo;
  POST conserva el JSON y `{}`; GET con cuerpo explícito se detiene.
- Sin claves Google, datos reales, dispositivos físicos ni envíos a Firebase en
  estas verificaciones. Las pruebas físicas se completaron después en el Samsung; consulta
  [validacion-recepcion-samsung.md](validacion-recepcion-samsung.md).

Referencias oficiales:

- [Android: comandos del administrador de actividades](https://developer.android.com/tools/adb#am).
- [Firebase: estados de la aplicación y condiciones de recepción](https://firebase.google.com/docs/cloud-messaging/flutter/receive-messages).

## Corrección de compatibilidad con Windows PowerShell

Se corrigió una comprobación del cuerpo HTTP: el parámetro de tipo string
convertía el valor nulo predeterminado en cadena vacía. Comprobarlo solo contra
null agregaba Body y ContentType incluso en GET. Windows PowerShell 5.1 utiliza
HttpWebRequest y puede rechazar esa consulta antes de obtener una respuesta HTTP.
La herramienta ahora incluye cuerpo solo cuando se proporciona uno no vacío y
el método lo admite. GET y DELETE salen sin esos parámetros. Conserva el JSON
necesario para iniciar sesión y enviar el aviso técnico.

El mensaje de error identifica el paso (sesión, receptor o envío) y el código
HTTP cuando existe, sin publicar el DNI, token ni cuerpo de respuesta.

La corrección se verificó con 22 casos: los 16 anteriores y 6 regresiones HTTP.
La reproducción física posterior completó ambos casos en la laptop y el
Samsung; los resultados están en validacion-recepcion-samsung.md.
No hace falta recompilar el backend ni reinstalar el APK. Reemplaza la herramienta
y repite el comando de SegundoPlano con los servicios activos.

Fuentes oficiales sobre el comportamiento corregido:

- [Microsoft: valores nulos y parámetros string](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_functions_advanced_parameters?view=powershell-5.1).
- [PowerShell: limitación del cuerpo en solicitudes GET](https://github.com/PowerShell/PowerShell/issues/2054).
