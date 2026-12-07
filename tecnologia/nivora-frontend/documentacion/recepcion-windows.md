# Recepción Windows integrada con Nivora

> **Alcance actualizado:** Nivora se entrega solo para celulares Android. Los resultados de Windows de este documento son antecedentes de una plataforma retirada; no son instrucciones ni validaciones de la versión actual. Véase [ADR-006](../../../docs/decisiones/ADR-006-solo-android.md).


Entrega de código para la base `16da9e7`. El receptor aislado ya apareció en el
panel Win+A del PC del usuario (prueba **373b3018**, ID **8409**). Esta integración
une Flutter, la API autenticada y el receptor nativo. Su compilación Windows y la
recepción de una prueba técnica con la app cerrada se confirmaron después en ese
PC: código `c0a63d3a`, ID 8415, 03/12/2026 03:03 Lima. La apertura por clic y la retirada se confirmaron después; la
evidencia y el
alcance de estas pruebas figuran en `validacion-recepcion-windows.md`.

## 1. Copiar la entrega

Cierra la aplicación Windows y conserva detenidos los servicios mientras copias.
Extrae el ZIP y copia su carpeta **tecnologia** dentro de
`C:\Users\HP\Desktop\Nivora`. Acepta reemplazar los archivos coincidentes.
El ZIP contiene fuentes incrementales; no sustituye el repositorio completo.
No incluye credenciales, JAR, APK ni binarios Windows.

## 2. Agregar las tablas

Abre MySQL desde CMD (contraseña solo en tu equipo):

```bat
"C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe" -u root -p
```

Dentro de `mysql>`:

```sql
SOURCE C:/Users/HP/Desktop/Nivora/tecnologia/nivora-backend/base-datos/25-recepcion-wns.sql;
SHOW TABLES FROM nivora LIKE '%wns%';
```

Deben aparecer `dispositivos_wns`, `receptores_wns`, `entregas_wns` y
`pruebas_recepcion_wns`. El script es incremental y requiere las tablas de
preferencias y avisos ya preparadas en el proyecto.

## 3. Compilar el backend

En CMD, fuera de `mysql>`:

```bat
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-backend
mvnw.cmd clean verify
```

Resultado esperado: 830 pruebas correctas y `BUILD SUCCESS`.

## 4. Compilar la aplicación Windows

Usa CMD normal, sin «Ejecutar como administrador». El runtime 1.8 completo ya se
instaló para la prueba aislada. Esta entrega reutiliza esa instalación, C++ v143,
SDK 10.0.26100.0 y los paquetes NuGet fijados; no requiere `dotnet`.

```bat
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-frontend
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter build windows --debug
```

Se esperan 594 pruebas Flutter correctas. La compilación Windows también compila
`nivora_wns_receptor.exe` con MSBuild y copia sus dependencias junto a la app.
La primera restauración necesita acceso a NuGet. Si falla, comparte el primer
error de MSBuild. Los tests Dart no sustituyen esta compilación nativa.

El bundle esperado está en `build\windows\x64\runner\Debug`. Conserva la carpeta
completa: `nivora_frontend.exe`, receptor, DLL y `data` deben viajar juntos.

## 5. Iniciar los servicios

Inicia MySQL y **empresa-agua en 8081** como en la ejecución anterior, con su
variable `EMPRESA_DB_CLAVE` en la ventana correspondiente. No hace falta
recompilar empresa-agua por esta entrega.

En otra CMD, inicia el backend con el ayudante nuevo:

```bat
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-backend
powershell -NoProfile -STA -ExecutionPolicy Bypass -File herramientas\IniciarConNotificacionesWindows.ps1
```

Este ayudante usa los archivos locales ya preparados:
`C:\Users\HP\nivora-wns-secret.txt` y
`C:\Users\HP\nivora-firebase-admin.json`. Habilita WNS y conserva FCM Android.
Continúa con el token de APIsPERU, DNI de comprobación y contraseña de `nivora_app`
que solicita el flujo habitual, siempre localmente. Mantén abierta esa ventana.

Comprueba desde otra CMD:

```bat
curl.exe -i --max-time 20 "http://127.0.0.1:8081/actuator/health"
curl.exe -i --max-time 20 "http://127.0.0.1:8082/actuator/health"
```

Ambas respuestas deben ser HTTP 200 con `status: UP`.

## 6. Registrar este Windows

Abre la versión recién compilada:

```bat
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-frontend
start "" "build\windows\x64\runner\Debug\nivora_frontend.exe"
```

1. Ingresa con tu suministro y DNI.
2. En **Notificaciones → Configurar notificaciones**, comprueba permiso concedido
   y activa este suministro. Si procede, usa **Solicitar permiso** y **Actualizar
   configuración**, como en la versión anterior.
3. En **Recepción en este equipo Windows**, pulsa **Registrar recepción Windows**.
   Puede tardar hasta 90 segundos al solicitar el canal.
4. Pulsa **Comprobar recepción**. Debe indicar receptor registrado y servicio
   disponible. Esto habilita **Enviar aviso de prueba**.

El receptor se compila en la misma entrega, pero su registro se hace únicamente
al activar la recepción. Su acceso de Inicio abre Nivora. No se incorpora una
tarea de inicio automático ni un proceso propio residente.

## 7. Comprobar con la app cerrada

Desde otra CMD:

```bat
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-backend
powershell -NoProfile -ExecutionPolicy Bypass -File herramientas\ProbarRecepcionNivoraWindows.ps1
```

Escribe el DNI oculto. El programa usa una sesión temporal independiente y conserva
la de la app. Cuando lo solicite, elimina solo el aviso de prueba anterior y
cierra Nivora con la X. Pulsa Enter en CMD. La herramienta impide el envío si aún
están activos `nivora_frontend` o `nivora_wns_receptor`.

Después de HTTP 204 espera una recepción nueva hasta 30 segundos. Si la encuentra,
muestra un código y el ID de Windows. Pulsa **Win+A** y comprueba el aviso nuevo
**Nivora: aviso de prueba** con ese mismo código. Comparte la salida y si apareció.
Un HTTP 204 o un ID asignado no bastan para confirmar la presentación visual.
El script cierra únicamente su propia sesión temporal al terminar.

Para otro suministro usa `-CodigoSuministro` con su código. La herramienta anterior
`ProbarRecepcionWindows.ps1` sigue siendo la prueba **aislada**, no esta integración.

## Comportamiento de la integración

- Nuevas alertas de consumo y nuevos avisos de recibo pasan por una cola WNS
  independiente. No se vuelven a enviar los avisos antiguos al registrar el equipo.
- La configuración sigue siendo por instalación y suministro. Otro dispositivo
  conserva sus preferencias. El canal se renueva al volver a ingresar si la
  recepción ya estaba activada en este Windows.
- **Retirar recepción** apaga primero la presentación local y retira el receptor
  del suministro en el servidor. La bandeja permanece disponible.
- La presentación usa textos fijos sin DNI, nombres ni importes. Al pulsar el aviso
  se abre Nivora; el detalle se consulta después de validar el acceso.
- Una respuesta aceptada por WNS indica aceptación de transporte, no lectura ni
  entrega visual garantizada. El sistema operativo controla la presentación.

Los archivos locales están en `%LOCALAPPDATA%\Nivora\RecepcionWindows`, fuera del
repositorio. No compartas `configuracion.json` ni el canal privado. El diagnóstico
`ultima-recepcion.json` contiene identificadores técnicos de la última presentación
solicitada. La configuración no guarda DNI, credenciales WNS ni token de sesión.

La validación de esta entrega figura en `validacion-recepcion-windows.md`. La
firma, instalación MSIX/identidad de paquete y distribución final siguen siendo
parte del trabajo de distribución; esta prueba se limita al equipo Windows 10
x64 del usuario y al bundle de desarrollo.
