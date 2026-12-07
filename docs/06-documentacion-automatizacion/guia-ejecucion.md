# Ejecutar Nivora para Android

El cliente se usa en celulares Android. La PC Windows ejecuta los servicios.
Esta guía utiliza las bases existentes; no repite migraciones.

## Verificar

Se requieren Git, JDK 21, Flutter 3.50.x/Dart 3.14, Android SDK y PowerShell.
No se requiere Visual Studio C++ ni Inno Setup para la entrega Android.
Desde la raíz, con ambos servicios Java detenidos para liberar memoria:

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -File tecnologia\herramientas\VerificarProyecto.ps1
```

El orquestador ejecuta las suites reales y no inicia servicios ni modifica MySQL.
Jenkins sirve para automatización; no es necesario para abrir el APK.

## Iniciar servicios

Mantener MySQL encendido. En una CMD ejecutar cada línea por separado:

```cmd
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\empresa-agua
set /p "EMPRESA_DB_CLAVE=Contrasena de empresa_app: "
java -jar target\empresa-agua-0.0.1-SNAPSHOT.jar
```

La entrada de `set /p` es visible: introducirla localmente, sin compartir pantalla.
En otra CMD iniciar el backend con Firebase Android:

```cmd
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-backend
powershell -NoProfile -STA -ExecutionPolicy Bypass -File herramientas\IniciarConNotificacionesAndroid.ps1
```

Conservar `%USERPROFILE%\nivora-firebase-admin.json` fuera del repositorio.
Seguir las indicaciones locales de identidad y contraseña de la base. No
compartirlas. Los JAR deben corresponder a la verificación actual. No abrir
otra instancia si el puerto ya está ocupado.

Comprobar desde otra CMD:

```cmd
curl.exe -sS --max-time 20 http://127.0.0.1:8081/actuator/health
curl.exe -sS --max-time 20 http://127.0.0.1:8082/actuator/health
```

Ambos deben indicar `UP`; esto no acredita el ingreso ni un aviso visible.

## Presentación por Internet

Mantener el túnel existente de ngrok hacia `http://127.0.0.1:8082`. El APK utiliza
el origen HTTPS incluido al compilar. Si cambia el origen, recompilar con el nuevo.
No publicar MySQL, Empresa de Agua ni Jenkins.

Abrir el APK instalado en el celular con Wi-Fi o datos. No necesita ADB ni
compartir la red del PC. Sí necesita que el PC, MySQL, ambos servicios y ngrok
estén disponibles. Ver [distribución Android](../07-distribucion/README.md).

## Desarrollo con ADB

Para un APK debug local puede utilizarse el puente ADB al puerto 8082.
Desde el frontend, pasar el identificador USB o la IP y puerto actual:

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -File herramientas\IniciarCelular.ps1 -Dispositivo IP:PUERTO
```

El puerto de conexión difiere del de emparejamiento. La firma debug no permite
actualizar el APK firmado de entrega. Ver [recepción Android](../../tecnologia/nivora-frontend/documentacion/recepcion-nativa.md).

## Detener y diagnosticar

Detener Java y ngrok con `Ctrl+C` en sus consolas. Los datos quedan en MySQL.
Al terminar el proceso Android se requiere ingresar de nuevo.

| Síntoma | Revisión |
| --- | --- |
| Sin conexión | Backend 8082, ngrok y origen incluido en el APK. |
| Salud `DOWN` | MySQL, usuario/base y contraseña de la consola. |
| Acceso no confirmado | Configuración y cuota de identidad, suministro y documento. |
| Sin aviso | Permiso, preferencia, receptor FCM y configuración del backend. |
| Jenkins esperando | Nodo activo `windows`, ejecutor y herramientas. |

La etiqueta `windows` de Jenkins describe el PC servidor de pruebas.
