# Guía de ejecución del entorno local

Esta guía reúne el arranque del equipo ya preparado. No ejecuta migraciones ni
cargas iniciales. Una base vacía requiere el procedimiento de los README de
[Empresa](../../tecnologia/empresa-agua/README.md) y [backend](../../tecnologia/nivora-backend/README.md);
ese procedimiento no se repite sobre la instalación comprobada.

## Requisitos y servicios

| Herramienta | Uso |
| --- | --- |
| Git | Fuentes y revisión de cambios. |
| JDK 21; `java` y `javac` en PATH | Maven Wrapper, compilación y servicios. |
| Flutter 3.50.x con Dart 3.14 | Análisis, pruebas y cliente; conservar `pubspec.lock`. |
| MySQL 8.0 | Bases `empresa_agua` y `nivora`, para el uso funcional. |
| Android SDK y ADB | Compilar Android y conectar el Samsung. |
| Visual Studio con C++ y SDK Windows | Compilar Windows, ya comprobado en el PC. |
| Windows PowerShell 5.1 | Ayudantes de ejecución y verificación. |
| Jenkins | Solo para el pipeline; no es requisito para usar la aplicación. |

| Actividad | Servicios necesarios |
| --- | --- |
| Verificación con `-SoloComprobar` | Ninguno de MySQL, Empresa, backend o Jenkins. |
| Pruebas y compilaciones del orquestador | No requieren MySQL ni servicios de negocio; las descargas iniciales necesitan red. |
| Uso funcional de Nivora | MySQL 3306, Empresa de Agua 8081 y backend 8082. |
| Pipeline | Jenkins 8080 y nodo Windows; pruebas con fuentes/datos controlados. |
| Recepción de notificaciones | Backend configurado, receptor vigente, permiso, preferencia activa y conexión. |

En el PC de 4 GB conviene verificar y compilar con los dos servicios Java
detenidos. Antes de usar la aplicación deben volver a estar activos. No iniciar
otra instancia si el servicio correspondiente ya ocupa su puerto.

## Arranque habitual

Mantener MySQL disponible con las bases existentes. En una CMD para la Empresa,
ejecutar cada comando por separado:

```cmd
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\empresa-agua
```

```cmd
set /p "EMPRESA_DB_CLAVE=Contrasena de empresa_app: "
```

```cmd
java -jar target\empresa-agua-0.0.1-SNAPSHOT.jar
```

El JAR se obtiene con la verificación del proyecto o `mvnw.cmd clean verify` en
ese módulo. La variable pertenece a esa consola. No compartir capturas de las
claves introducidas ni guardarlas dentro del repositorio.

En otra CMD, iniciar el backend con el ayudante que conserva Android y Windows:

```cmd
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-backend
```

```cmd
powershell -NoProfile -STA -ExecutionPolicy Bypass -File herramientas\IniciarConNotificacionesWindows.ps1
```

El ayudante utiliza los archivos externos de FCM/WNS ya preparados y continúa
con identidad: copiar el token desde APIsPERU cuando lo solicite, introducir
localmente el DNI y la clave de `nivora_app`. No introducir esos datos en Flutter
ni compartirlos en el chat. El JAR del backend debe haberse generado previamente.
Mantener las dos ventanas abiertas mientras se usa la aplicación.

Desde otra CMD, comprobar la salud:

```cmd
curl.exe -sS --max-time 20 http://127.0.0.1:8081/actuator/health
```

```cmd
curl.exe -sS --max-time 20 http://127.0.0.1:8082/actuator/health
```

`UP` comprueba salud/conexión de datos; no acredita por sí solo la credencial de
identidad, el receptor o una presentación de notificación.

## Abrir Windows

Con los servicios activos y el bundle local ya compilado:

```cmd
start "" "C:\Users\HP\Desktop\Nivora\tecnologia\nivora-frontend\build\windows\x64\runner\Debug\nivora_frontend.exe"
```

Es la salida de desarrollo del equipo. No copiar solo el EXE fuera de su bundle.
El empaquetado para otros equipos corresponde a distribución.

## Abrir el Samsung ya instalado

MySQL, Empresa y backend deben seguir activos. No hace falta reinstalar el APK
para aplicar estos documentos y scripts. Consultar el destino actual en
Depuración inalámbrica: el puerto de conexión difiere del de emparejamiento.

```cmd
set /p "NIVORA_ADB_DISPOSITIVO=IP:puerto o identificador ADB actual: "
```

En conexión inalámbrica, conectar primero; para USB autorizado omitir este paso:

```cmd
"%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" connect "%NIVORA_ADB_DISPOSITIVO%"
```

Crear el puente al backend y después abrir Nivora desde el teléfono:

```cmd
"%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" -s "%NIVORA_ADB_DISPOSITIVO%" reverse tcp:8082 tcp:8082
```

No se fija una IP antigua. Tras reiniciar o reconectar puede ser necesario repetir
el puente. Para recarga Flutter usar el [ayudante existente](../../tecnologia/nivora-frontend/herramientas/IniciarCelular.ps1)
con el destino ADB actual desde la carpeta del frontend.

## Detención y problemas frecuentes

Cerrar Nivora y detener cada servicio Java con `Ctrl + C` en su consola. Los datos
confirmados permanecen en MySQL. Terminar el proceso de la aplicación requiere
ingresar de nuevo al abrirla; conservar sesión al retroceder no equivale a
persistirla después de salir.

| Síntoma | Revisión |
| --- | --- |
| Sin conexión | Puerto 8082; en Android, ADB autorizado y puente 8082. |
| Salud `DOWN` por base | MySQL, base/usuario y contraseña de esa consola. |
| Identidad rechazada | Ayudante existente: credencial, cuota y documento. |
| No aparece aviso | Receptor, permiso y preferencia; registro no equivale a presentación. |
| Java sin `javac` | Configurar JDK 21 en PATH. |
| Jenkins sin Flutter/SDK | Usuario y PATH del nodo, que pueden diferir de la CMD personal. |
| Job esperando agente | Nodo activo con etiqueta `windows`. |

Las guías de [Android](../../tecnologia/nivora-frontend/documentacion/recepcion-nativa.md)
y [Windows](../../tecnologia/nivora-frontend/documentacion/recepcion-windows.md)
conservan los detalles de configuración y diagnóstico.
