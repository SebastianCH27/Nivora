# Actualización: aviso de prueba en Android

Este paquete es incremental sobre Nivora_recepcion_Android_0c443f7.zip ya instalado.
Mantiene el proyecto Firebase y los datos existentes. No requiere volver a crear
Firebase, descargar claves ni vincular el teléfono si ADB sigue conectado.

## 1. Copiar el incremento

1. Cierra Nivora en la laptop y el celular. Detén el backend de Nivora con Ctrl+C
   en su CMD antes de reconstruir el JAR. Puedes detener empresa-agua con Ctrl+C
   para disponer de memoria durante la compilación; MySQL se mantiene disponible.
2. Extrae el ZIP en una carpeta aparte. Copia solamente `tecnologia` dentro de
   `C:\Users\HP\Desktop\Nivora`, combina las carpetas y reemplaza los archivos
   incluidos. No elimines ni sustituyas la carpeta completa de tu proyecto.
3. Conserva `android\app\google-services.json` y
   `C:\Users\HP\nivora-firebase-admin.json`. El paquete no los incluye.

## 2. Base de datos y backend

En la consola donde aparece `mysql>` ejecuta:

```sql
SOURCE C:/Users/HP/Desktop/Nivora/tecnologia/nivora-backend/base-datos/24-pruebas-recepcion-fcm.sql;
SHOW TABLES FROM nivora LIKE 'pruebas_recepcion_fcm';
```

No ejecutes SQL en CMD. Esta tabla solo controla el intervalo entre pruebas.
Después, en **CMD**:

```cmd
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-backend
mvnw.cmd clean verify
```

## 3. Frontend y APK actualizado

Los servidores pueden permanecer detenidos durante estos comandos en **CMD**:

```cmd
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-frontend
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter build apk --debug
```

Comprueba que ADB todavía muestra el teléfono:

```cmd
"%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" devices -l
```

Usa la dirección que aparezca actualmente como `device`. Si sigue siendo
`192.168.18.42:43739`, desde la misma carpeta ejecuta:

```cmd
"%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" -s 192.168.18.42:43739 install -r "build\app\outputs\flutter-apk\app-debug.apk"
"%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" -s 192.168.18.42:43739 reverse tcp:8082 tcp:8082
```

La reinstalación con `-r` conserva la instalación y su configuración. No
compartas códigos de vinculación; si cambió la dirección o el puerto, usa el
actual que muestra la pantalla principal de Depuración inalámbrica.

## 4. Iniciar los servicios

En un **CMD nuevo**, inicia empresa-agua con el procedimiento ya utilizado:

```cmd
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\empresa-agua
powershell -NoProfile -Command "$segura = Read-Host 'Contrasena de empresa_app' -AsSecureString; $env:EMPRESA_DB_CLAVE = [System.Net.NetworkCredential]::new('', $segura).Password; .\mvnw.cmd spring-boot:run"
```

En otro **CMD nuevo**, inicia Nivora con el mismo lanzador de Firebase:

```cmd
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-backend
powershell -NoProfile -STA -ExecutionPolicy Bypass -File herramientas\IniciarConNotificacionesAndroid.ps1
```

Sigue sus solicitudes locales de credenciales como antes. No envíes claves por
el chat. Mantén ambas ventanas abiertas. Verifica en un tercer CMD:

```cmd
curl.exe -i --max-time 20 "http://127.0.0.1:8081/actuator/health"
curl.exe -i --max-time 20 "http://127.0.0.1:8082/actuator/health"
```

Continúa cuando ambos devuelvan 200 y estado UP.

## 5. Comprobar la recepción real

1. Abre Nivora en el Samsung e ingresa con tu suministro y DNI.
2. Ve a Notificaciones → Configurar notificaciones. Comprueba permiso
   **Concedido** y estado guardado **activadas**.
3. Pulsa **Comprobar recepción**. Debe indicar receptor registrado y servicio
   disponible. Si indica que no está registrado, pulsa **Registrar recepción
   Android** y después **Comprobar recepción**.
4. Pulsa **Enviar aviso de prueba** una sola vez. Si Firebase lo acepta, Nivora
   lo dirá sin afirmar que ya apareció en pantalla.
5. Abre el panel de notificaciones del Samsung. Busca **Nivora: aviso de prueba**.
   El contenido indica que no es un recibo ni una alerta de consumo.
6. Conserva una captura del aviso para verificar la recepción. El aviso técnico
   no se añade a la bandeja ni cambia el estado de lectura de un recibo.

Espera al menos 60 segundos entre intentos. Esta primera comprobación valida el
recorrido backend → Firebase → receptor Android → notificación del sistema. No
prueba por sí sola una entrega con el proceso cerrado ni la generación de un
recibo real; esas comprobaciones se realizan por separado después.

## Si no aparece

- Registra el mensaje exacto que mostró Nivora. «Firebase aceptó» y «apareció en
  pantalla» son dos evidencias diferentes.
- 409: revisa preferencia y receptor. 410: vuelve a registrar. 429: espera los
  segundos indicados. 502: comprueba que `google-services.json` y la cuenta de
  servicio son del mismo proyecto Firebase. 503: revisa conexión a Internet,
  servicio habilitado y arranque de Nivora con su lanzador de Firebase.
- El teléfono necesita Internet y Google Play Services. Revisa los permisos y
  el canal **Avisos de Nivora** en los ajustes de Android.
- Si usaste **Forzar detención**, abre Nivora antes de repetir. No se requiere
  navegar a una web ni conceder permisos en el navegador.

La recepción con el proceso de Windows cerrado continúa pendiente. Este
incremento no cambia ese alcance.
