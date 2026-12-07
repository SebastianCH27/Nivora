# Bloque 5: distribución para la presentación

**El Bloque 5 queda cerrado para la presentación con Nivora 1.0.2
(versión Android `1.0.2+3`).** Jenkins aprobó la revisión `99b1854` en la
ejecución **#6**. El responsable confirmó la instalación del APK firmado y
el funcionamiento de Consulta, Administración y el aviso de prueba en Android.
Los resultados se recogen en la [validación de Nivora 1.0.2](validacion-android-99b1854.md).

La distribución del cliente se dirige a Android conforme al
[ajuste Solo Android](ajuste-solo-android.md). La
[validación del primer APK firmado](validacion-android-ed9da2f.md) conserva
las comprobaciones de esa versión. El Bloque 4 permanece cerrado.

## Conexión elegida

El responsable eligió acceso por Internet desde cualquier red, sin servidor ni
dominio propios y con una opción gratuita para una presentación. ngrok publica
HTTPS y reenvía al backend de Nivora en `http://127.0.0.1:8082`.
Empresa de Agua sigue en 8081; la base de datos y Jenkins no se publican por ese
túnel. La conexión entre los dos servicios conserva su configuración local.

Origen comprobado en esta sesión:
`https://gertrude-transformable-unfilially.ngrok-free.dev`.
El responsable compartió salud `UP` de ambos servicios y confirmó la respuesta
de salud pública desde el celular después de la indicación de usar datos móviles.
La salud acredita el acceso al backend. Después se comprobó por separado el
funcionamiento del APK instalado y la recepción visible de avisos, según su
[registro de validación](validacion-android-ed9da2f.md).

La PC, MySQL, Empresa de Agua, el backend y ngrok deben seguir encendidos durante
la presentación. El plan gratuito tiene cuotas de tráfico y peticiones: se usa
para la demostración, sin atribuirle la capacidad de las pruebas locales de carga.
Consulta las [condiciones vigentes del plan](https://ngrok.com/docs/pricing-limits/free-plan-limits).
El token de ngrok queda en la configuración local de su agente; el APK solo
necesita la dirección HTTPS. La firma Android es independiente del certificado
HTTPS de ngrok.

## Preparar los archivos

Conserva `android/app/google-services.json`, que ya configura Firebase en el PC.
El ZIP no lo reemplaza, ni incluye claves de Firebase, WNS, base de datos o ngrok.
El identificador de Android continúa siendo `pe.nivora.nivora_frontend`.

Para crear el APK no es necesario conectar el celular por ADB. Se eligió otro
teléfono para probar una instalación nueva. La configuración Flutter 3.50.0 usa
Android API 24 como mínimo (Android 7.0). Para los avisos FCM se requiere además
un dispositivo compatible con Google Play services. Comprobaremos el modelo y
la versión Android antes de instalar, si hay dudas.

En el PC de 4 GB, cierra Android Studio y el emulador. Si falta memoria, detén
temporalmente los dos servicios Java y Jenkins antes de compilar. No borres sus
datos ni cierres ngrok; después vuelve a iniciar los servicios con la configuración
habitual para hacer la prueba por Internet.

Abre CMD y entra al frontend:

```cmd
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-frontend
```

## Crear la firma una sola vez

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -File herramientas\CrearFirmaAndroid.ps1
```

`keytool` solicita una clave y su confirmación, sin mostrar los caracteres.
La herramienta crea un almacén PKCS12 con clave RSA de 2048 bits y alias `nivora`
en `%USERPROFILE%\Nivora-firmas\nivora-android.p12`. No sobrescribe una firma
anterior y limpia el archivo provisional si la creación falla. Si el archivo
ya existe, se conserva y se pasa a compilar. No vuelvas a generar una firma
distinta para cada versión.

Conserva una copia privada del archivo y su clave: las futuras actualizaciones
deben mantener la identidad de firma. No los envíes por el chat ni los subas a Git.
La clave del almacén no es la clave de MySQL, Firebase ni ngrok.

## Compilar con el origen HTTPS

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -File herramientas\CompilarEntregaAndroid.ps1 -ApiUrl "https://gertrude-transformable-unfilially.ngrok-free.dev"
```

Escribe la clave creada en el paso anterior cuando la solicite. La herramienta:

1. Valida que sea un origen HTTPS sin ruta, credenciales, consulta o fragmento.
2. Exige el almacén fuera del repositorio y la configuración Firebase local.
3. Abre el certificado del almacén con `keytool` antes de ejecutar Flutter.
4. Ejecuta `flutter pub get --enforce-lockfile` y `flutter build apk --release --no-pub`
   con la dirección en `NIVORA_API_URL`.
5. Comprueba el APK con `apksigner verify --verbose --print-certs` y compara la
   huella SHA-256 del firmante con la del certificado del almacén.
6. Copia el APK a una carpeta nueva dentro de
   `tecnologia\resultados\distribucion\android-...` y escribe `resumen.json` con
   URL, huella del APK, huella del certificado y alcance.

La salida correcta termina con **APK DE ENTREGA COMPILADO Y FIRMA VERIFICADA**
y la ruta de `Nivora-android.apk`. Las carpetas de resultados no se versionan.
Cada compilación comprobada conserva su propia carpeta; si otra falla, las
entregas anteriores siguen siendo anteriores y no se presentan como nuevas.
Se elimina el `app-release.apk` de trabajo antes de compilar para no aceptar uno
antiguo si Flutter no genera el esperado.

Las variables `NIVORA_ANDROID_ALMACEN`, `NIVORA_ANDROID_ALIAS` y
`NIVORA_ANDROID_CLAVE` se transmiten al proceso Gradle y se restauran al salir,
también si falla. La clave no se pasa en argumentos, no se escribe en el resumen
ni en `key.properties`. El ayudante desactiva la caché de configuración de Gradle
para esta compilación. La variante `debug` y las comprobaciones CI sin entrega
siguen funcionando sin las variables; `release` exige la firma propia.

Si tu SDK está en otra carpeta, añade `-SdkAndroid "RUTA_REAL_DEL_SDK"` al comando.
También se admiten `ANDROID_HOME` y `ANDROID_SDK_ROOT`; el valor habitual es
`%LOCALAPPDATA%\Android\Sdk`. Hace falta `apksigner` de una versión estable de
Build-Tools. `keytool` debe estar en PATH, como parte del JDK configurado.

## Instalar y comprobar en el otro celular

Después de obtener el APK, cópialo al celular mediante USB o un medio que permita
descargar el archivo original. Abre el APK y permite temporalmente la instalación
desde esa aplicación de archivos cuando Android lo solicite. La firma propia no
implica publicación en Google Play ni elimina las advertencias de instalación
externa. No hace falta habilitar depuración USB para abrir el APK manualmente.

Para una versión anterior firmada con la clave de depuración, Android puede
rechazar una actualización con esta firma nueva. No desinstales automáticamente:
en esta sesión se eligió otro celular. Las actualizaciones posteriores del APK
de entrega deben conservar la firma y aumentar `versionCode` cuando corresponda.

Con los servicios iniciados y ngrok activo, usa Wi-Fi con Internet o datos móviles.
Para acreditar además una red distinta de la del PC, usa datos móviles con el
Wi-Fi apagado o una red Wi-Fi diferente y registra cuál empleaste:

1. Abre Nivora y accede con un suministro/DNI válidos del entorno.
2. Comprueba consumo, historial y una actualización manual.
3. Activa los avisos y concede el permiso si Android lo solicita.
4. Pulsa **Comprobar recepción**. Si no está registrado, pulsa **Registrar
   recepción Android** y vuelve a **Comprobar recepción**: el estado comprobado
   habilita **Enviar aviso de prueba**. Registrar por sí solo no envía un aviso.
5. Pulsa **Enviar aviso de prueba** una sola vez y busca **Nivora: aviso de
   prueba** en el panel de Android. Registra por separado la aceptación del
   servidor y la aparición visual.

Para comprobar el cierre normal sin ADB ni un APK debug:

1. En el navegador del PC abre `http://127.0.0.1:4040` y selecciona el **POST**
   que termina en `/recepcion-android/prueba`, correspondiente a ese celular,
   con respuesta 204. No selecciones el PUT que registra el receptor.
2. Elimina solo el aviso técnico anterior del panel del teléfono y retira Nivora
   de **aplicaciones recientes**. Conserva la sesión; no uses **Forzar detención**.
3. Espera al menos un minuto desde el último envío y pulsa **Replay** una vez
   en el PC. Esa acción repite el aviso técnico registrado hacia el backend.
4. Comprueba el código de la nueva petición y busca un aviso nuevo en el panel
   del teléfono sin abrir Nivora. Un 204 confirma la aceptación por Firebase;
   la aparición se confirma mirando el celular.

Esta prueba acredita el cierre desde Recientes declarado por el responsable,
sin medir la ausencia del proceso. La herramienta histórica
`ProbarRecepcionAndroid.ps1` usa `adb run-as` y requiere el APK debug; no debe
emplearse para identificar automáticamente esta instalación release.
Si Replay devuelve 401, vuelve a abrir Nivora e inicia sesión; genera un nuevo
aviso de prueba y repite el procedimiento con esa petición vigente. Si devuelve
429, espera el intervalo indicado antes de repetir.

El APK usa directamente HTTPS; no depende de `adb reverse`, del cable ni de
la misma red Wi-Fi. Si cambia el origen público, recompila con la dirección
vigente y distribuye el nuevo APK.

## Verificación de las herramientas

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -File herramientas\pruebas\EntregaAndroid.Tests.ps1
```

Estas pruebas usan herramientas falsas y no contienen claves reales. Comprueban
URLs, rutas con espacios, creación sin sobrescritura, fallos de dependencias,
compilación y firma, rechazo de un APK antiguo y restauración del entorno.
No sustituyen la compilación nativa Android ni las comprobaciones en el teléfono.

En la preparación se aprobaron **22 casos** con PowerShell 7.4.6 en Linux.
También se comprobó la creación con `keytool` real de un almacén temporal,
la exportación del certificado DER mediante clave por entorno, su clave RSA de
2048 bits y la correspondencia de su huella SHA-256. Esa firma temporal se
eliminó y no se distribuye. Posteriormente los ayudantes se ejecutaron en el PC
Windows del responsable: crearon la firma y completaron la compilación nativa
con comprobación del APK real. Consulta la
[validación física](validacion-android-ed9da2f.md), que conserva las huellas y
distingue el resumen de compilación de las comprobaciones posteriores.

Referencias: [firma y compilación Flutter](https://docs.flutter.dev/deployment/android),
[keytool de Java 21](https://docs.oracle.com/en/java/javase/21/docs/specs/man/keytool.html)
y [verificación apksigner](https://developer.android.com/tools/apksigner).
Requisitos de avisos: [Firebase Cloud Messaging para Android](https://firebase.google.com/docs/cloud-messaging/android/get-started).
Repetición local: [interfaz de inspección de ngrok](https://ngrok.com/docs/gateway/agent/web-inspection-interface).
