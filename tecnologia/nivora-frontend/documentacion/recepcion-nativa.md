# Recepción nativa: Android / Firebase Cloud Messaging

Base: `0c443f7`. Este incremento incorpora el receptor Android dentro de Nivora.
No utiliza navegador. Windows conserva sus permisos y bandeja; la recepción con
el proceso de Windows cerrado queda pendiente de WNS/Windows App SDK y del
registro de identidad en Azure. No se anuncia como implementada.

## Especificación antes de implementar

- RN-01: alta, consulta y baja requieren sesión de consulta y se limitan al
  suministro de esa sesión y al UUID de instalación. Nunca reciben DNI.
- RN-02: el alta requiere preferencia habilitada y permiso concedido. Conceder
  permiso no activa ni registra automáticamente una instalación nueva.
- RN-03: el token FCM identifica una instalación; no es una sesión. No aparece
  en consultas, registros de aplicación, mensajes de error ni capturas.
- RN-04: una instalación puede recibir para varios suministros con preferencias
  independientes. Un token no puede apropiarse de otro UUID.
- RN-05: únicamente se encolan avisos nuevos desde el alta y última activación.
  La baja elimina la cola del suministro; desactivar impide nuevos envíos.
- RN-06: reserva de 60 segundos, seis intentos y espera exponencial. Un token
  no registrado se invalida; una respuesta de un token antiguo no invalida el
  token que lo reemplazó. Aceptación por FCM no significa entrega visual.
- RN-07: Android muestra notificación nativa con texto genérico, sin DNI,
  consumo ni importes en la pantalla de bloqueo. Pulsarla abre Nivora; no
  concede acceso ni marca un aviso como leído.
- RN-08: el receptor conserva solo activación local y identificadores de deduplicación,
  sin token de sesión ni DNI. Rechaza avisos de suministros no vinculados.
- RN-09: sin proyecto Firebase la app sigue funcionando y explica que falta la
  configuración. No inventa un token ni registra una recepción exitosa.
- RN-10: respuestas tardías tras salir, vencer o disponer el controlador no
  abren ni activan una sesión nueva. Cambiar de ventana conserva la pantalla.

## Alcance de la comprobación

Las pruebas automáticas verifican contrato HTTP, aislamiento por suministro,
cola y reintentos, solicitudes del frontend, estados y puente nativo. La
recepción real con Google Play Services se verifica en el Samsung después de
configurar Firebase. Forzar detención en Ajustes bloquea FCM hasta reabrir la
app; cerrar la actividad normalmente y forzar detención son casos distintos.

## Preparar Firebase, paso a paso

1. Abre https://console.firebase.google.com/ con tu cuenta Google y crea un
   proyecto llamado **Nivora**. Google Analytics no es necesario para este
   incremento: puedes dejarlo desactivado.
2. Agrega una aplicación **Android**. El nombre del paquete debe ser exactamente
   `pe.nivora.nivora_frontend`. No cambies el identificador para hacer coincidir
   otro nombre. El apodo puede ser «Nivora Android»; SHA-1 no es necesario para
   FCM en este bloque.
3. Descarga `google-services.json` y colócalo en
   `tecnologia/nivora-frontend/android/app/google-services.json`.
   Esa ubicación queda excluida de Git. No edites el JSON a mano.
4. En Configuración del proyecto → Cuentas de servicio → SDK de Firebase Admin,
   genera la clave privada para el backend. Conserva el archivo **fuera del
   repositorio**, por ejemplo `C:\Users\HP\nivora-firebase-admin.json`.
   No envíes esa clave por el chat ni la incluyas en ZIP, capturas o commits.
5. La aplicación Android y la cuenta de servicio deben pertenecer al **mismo
   proyecto**. Comprueba en Configuración del proyecto → Cloud Messaging que
   Firebase Cloud Messaging API (HTTP v1) está habilitada.

Referencias oficiales consultadas:
- https://firebase.google.com/docs/cloud-messaging/android/get-started
- https://firebase.google.com/docs/cloud-messaging/auth-server
- https://firebase.google.com/docs/cloud-messaging/android/receive

## Instalar los cambios en tu PC

El ZIP está preparado para `main` en `0c443f7`. Conserva una copia de tus cambios
si tienes trabajo posterior; no sustituyas archivos de una versión más reciente
sin compararlos. Copia la carpeta `tecnologia` del ZIP dentro de tu carpeta
`C:\Users\HP\Desktop\Nivora`, combinando las carpetas y reemplazando los archivos
incluidos. No se entrega `.git`, un APK configurado, claves ni una base de datos.

Cierra la aplicación Nivora y detén su backend con Ctrl+C antes de reconstruir
los binarios. Los cambios nativos requieren una compilación completa; recargar
la pantalla no incorpora Firebase al APK.

Primero verifica el frontend en **CMD**:

```cmd
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-frontend
flutter pub get --enforce-lockfile
flutter analyze
flutter test
```

La aplicación Windows continúa utilizando su configuración y bandeja actuales:

```cmd
flutter run -d windows
```

## Preparar el backend

Se modifica el backend porque su contrato anterior únicamente admitía receptores
Web Push. El nuevo receptor Android se registra con un token FCM, sin endpoint
Web Push ni claves VAPID. No necesitas configurar VAPID para Android.

En CMD:

```cmd
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-backend
mvnw.cmd clean verify
```

Aplica `base-datos/23-recepcion-fcm.sql` con tu administrador MySQL, después de
las migraciones existentes. En el cliente `mysql>`:

```sql
SOURCE C:/Users/HP/Desktop/Nivora/tecnologia/nivora-backend/base-datos/23-recepcion-fcm.sql;
SHOW TABLES FROM nivora LIKE '%fcm%';
```

El script crea `dispositivos_fcm`, `receptores_fcm` y `entregas_fcm`. No elimina
preferencias ni suscripciones existentes. No basta con copiar el archivo SQL:
debes ejecutarlo. Usa las credenciales de administración que ya tienes.

Mantén Empresa de Agua en 8081 e inicia Nivora en 8082 desde CMD:

```cmd
powershell -NoProfile -STA -File herramientas\IniciarConNotificacionesAndroid.ps1
```

El asistente usa la cuenta de servicio ubicada en tu carpeta de usuario y
continúa con el arranque habitual de identidad y MySQL. Para otra ubicación:

```cmd
powershell -NoProfile -STA -File herramientas\IniciarConNotificacionesAndroid.ps1 -Credenciales "C:\ruta-fuera-del-repositorio\cuenta-firebase.json"
```

Sin ese arranque, `NIVORA_FCM_HABILITADO` permanece desactivado por defecto.
Puedes seguir usando Nivora y su bandeja, pero el registro Android devolverá
un mensaje de servicio no habilitado.

## Instalar en el Samsung y comprobar

Compila después de colocar `google-services.json`. Si la laptop tiene poca
memoria, puedes detener temporalmente los servicios Java para compilar el APK,
y volver a iniciarlos para la prueba.

En CMD, desde `nivora-frontend`:

```cmd
flutter build apk --debug
"%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" devices -l
```

Usa el identificador que aparezca **ahora**; el puerto inalámbrico de noviembre
puede haber cambiado. Sustituye `ID_DEL_SAMSUNG` en estos comandos:

```cmd
"%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" -s ID_DEL_SAMSUNG install -r "build\app\outputs\flutter-apk\app-debug.apk"
"%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" -s ID_DEL_SAMSUNG reverse tcp:8082 tcp:8082
```

Con el APK debug predeterminado, el puente ADB permite consultar el backend
local. Conserva conexión de red en el Samsung para acceder a Google Play
Services/FCM. El puente ADB conecta con el backend; no sustituye Internet para
FCM. En un despliegue real se configurará una dirección HTTPS del backend.

1. Ingresa en Nivora. En Notificaciones, abre Configurar notificaciones.
2. Concede el permiso si hace falta y activa el interruptor del suministro.
3. Pulsa **Registrar recepción Android**. Solo entonces se solicita el token FCM
   y se envía al backend. El permiso por sí mismo no registra el receptor.
4. Pulsa **Comprobar recepción**. Debe aparecer un registro del servidor.
5. La recepción real se comprueba con **un aviso de consumo o recibo nuevo**,
   registrado después del alta. No se reenvía toda la bandeja histórica. En
   esta entrega no hay un botón que fabrique avisos de consumo de prueba.
6. Prueba primero con Nivora abierta, después en segundo plano y luego cerrando
   su actividad normalmente. Al tocar el aviso se abre la aplicación y se
   mantiene el control de acceso. No se marca como leído automáticamente.
7. Desactiva el interruptor: se detienen los nuevos envíos y se desactiva la
   presentación local del suministro cuando Nivora confirma la configuración.
   Después de reactivarlo, pulsa Registrar recepción Android nuevamente.
8. **Retirar recepción** detiene la presentación local y elimina la asociación
   del servidor. Si falla la red, la baja del servidor no queda confirmada y
   puedes repetirla; la bandeja sigue disponible.

El token se obtiene otra vez al registrar. Una recepción local ya activada se
renueva al volver a ingresar, para sincronizar cambios de token del SDK. No se
guardan sesiones ni DNI para hacer solicitudes en segundo plano.

## Límites de este incremento

- Firebase/Android pueden demorar o no entregar mensajes por conectividad,
  ahorro de batería, cuota o caducidad. El aviso se solicita con prioridad alta
  y una vida máxima de diez minutos. La bandeja sigue siendo la consulta
  persistente de todos los avisos.
- Forzar detención desde Ajustes impide la recepción hasta reabrir la aplicación.
- El cierre de sesión no elimina la preferencia persistente. El aviso del
  sistema utiliza texto genérico y abrirlo requiere el acceso habitual.
- Los envíos que ya salieron hacia FCM pueden llegar después de una desactivación
  remota. Desactivar en esta instalación también bloquea su presentación local.
- El registro no demuestra entrega visual. Debe verificarse en el Samsung con
  el proyecto Firebase real. No se declara como ejecutada una prueba de entrega
  a Google que todavía no se hizo.
- La recepción con el proceso Windows cerrado requiere un bloque separado de
  WNS/Windows App SDK, identidad y registro Azure. No usa el navegador.

## Incremento: enviar un aviso de prueba

- RN-11: solo un receptor comprobado, vigente y con preferencia activa/concedida
  habilita «Enviar aviso de prueba». Un envío simultáneo no duplica la solicitud.
- RN-12: el aviso se identifica como prueba y no crea recibos, lecturas o alertas.
  Máximo un intento cada 60 segundos por receptor; 204 solo confirma que Firebase
  aceptó la solicitud. La presentación se comprueba mirando el celular.
- RN-13: respuestas tardías después de salir no muestran mensajes en otra sesión;
  un 401 termina la sesión y los errores no se presentan como entregas exitosas.

Para actualizar una instalación que ya recibió el ZIP de recepción Android,
consulta [prueba-recepcion-android.md](prueba-recepcion-android.md). Conserva los
dos archivos de configuración Firebase existentes y reinstala el APK con `-r`;
no desinstales la app para aplicar este incremento.
