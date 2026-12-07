# Prueba aislada WNS en Windows

> **Alcance actualizado:** Nivora se entrega solo para celulares Android. Los resultados de Windows de este documento son antecedentes de una plataforma retirada; no son instrucciones ni validaciones de la versión actual. Véase [ADR-006](../../../docs/decisiones/ADR-006-solo-android.md).


Esta entrega es un receptor de diagnóstico previo a la integración con Flutter.
No se presenta como recepción terminada de Nivora: faltan enlazar el receptor con
las preferencias/suministros, la API y la cola de avisos reales del backend.
Android permanece sin cambios.

## Preparación confirmada en el PC

El usuario ejecutó la comprobación previa y compartió:

- Windows 10, compilación 19045, proceso de 64 bits.
- Herramientas C++ y MSBuild disponibles; Windows SDK 10.0.26100.0.
- Frameworks Windows App Runtime 1.8 y otros, Main y Singleton instalados.
- Comando `dotnet` no detectado. Se usa MSBuild C++, no se requiere la CLI .NET.
- Archivo de secreto leído y HTTP 200 de Microsoft para el ámbito WNS.

El secreto permanece en `C:\Users\HP\nivora-wns-secret.txt`, fuera del repositorio.
Ni el ejecutable C++ ni la entrega contienen ese valor. Solo el script de servidor
lo lee localmente para obtener un token y enviar la prueba.

## Ejecutar

1. Copiar la carpeta `tecnologia` del ZIP dentro de la carpeta Nivora existente.
2. Cerrar la aplicación Nivora de Windows. El celular y los servicios empresa-agua
   y nivora-backend no se necesitan para esta prueba técnica.
3. Abrir CMD normalmente, **sin** Ejecutar como administrador.
4. Ejecutar:

```bat
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-backend
powershell -NoProfile -ExecutionPolicy Bypass -File herramientas\ProbarRecepcionWindows.ps1
```

La primera compilación descarga paquetes NuGet oficiales. Puede demorar varios
minutos; las siguientes reutilizan la caché. No se instala un servicio residente,
no se pide una suscripción de pago, no se modifica la base de datos y no se escribe
en los permisos del sistema. El SDK registra la identidad local del receptor de
prueba y su activación; utiliza los runtimes que ya están instalados, con la
instalación automática de dependencias deshabilitada.

El script compila `nivora_wns_prueba.exe`, lo ejecuta para solicitar un canal WNS y
espera a que termine. Comprueba que estén ausentes tanto ese proceso como
`nivora_frontend` antes de enviar un aviso raw nuevo con UUID. La ausencia se revisa
otra vez inmediatamente antes del POST WNS. No mata procesos ni mantiene Nivora
oculta para simular cierre.

El receptor valida que el UUID corresponda al aviso esperado y no esté repetido;
el permiso de notificaciones debe estar habilitado para su identidad de prueba.
Solicita al sistema una notificación con título **Nivora: aviso de prueba Windows**.
El texto incluye los primeros ocho caracteres del UUID para identificar el aviso
nuevo. Tras la entrega vuelve a terminar. Puede aparecer brevemente una consola
del receptor al activarse: es una herramienta de diagnóstico, no la interfaz final.

La revisión 2 fija la identidad de presentación `pe.nivora.PruebaWns` antes de
crear el notificador. Después de `Register()`, consulta el `CustomActivator` que
el SDK registró para esa identidad y crea o verifica el acceso
`Nivora - prueba WNS.lnk` del menú Inicio del usuario. El acceso lleva esa misma
AppUserModelID y el ToastActivatorCLSID del SDK. Se reabre el archivo guardado y
se comprueban destino y propiedades. La retirada elimina ese acceso únicamente
si corresponde al ejecutable, identidad y activador de esta prueba.

En Windows 10 se abre el panel de notificaciones con **Win+A**. La aceptación por
WNS y el registro nativo no certifican por sí solos que el aviso sea visible:
se necesita la observación del usuario.

## Interpretar el resultado

| Salida | Qué acredita |
| --- | --- |
| Receptor aislado Windows: COMPILADO | MSBuild generó el ejecutable en el PC |
| API WNS nativa: COMPATIBLE SEGUN IsSupported | La API considera compatible este entorno, no demuestra entrega |
| Canal WNS: REGISTRADO | El receptor obtuvo y guardó un canal |
| Procesos: NO PRESENTE | El script no encontró Nivora ni el receptor en ese instante |
| HTTP de Microsoft: 200 | Emisión del token de servidor |
| HTTP de WNS: 200 | WNS aceptó el aviso técnico |
| Activacion del receptor: Push | El receptor registró el UUID nuevo en una activación push |
| Identificador asignado por Windows | El ID no nulo que devolvió la plataforma al publicar el aviso |
| Estado de presentacion del Shell | Consulta `SHQueryUserNotificationState`; es orientativa, no certifica la visibilidad ni todas las reglas de concentración |
| Aviso en historial propio | Resultado de buscar el ID con `GetAllAsync` en el notificador de la prueba; no se consultan avisos de otras aplicaciones |
| Resultado visual: PENDIENTE | Hay que comprobar el aviso nuevo en pantalla |

Si aparece `Evento` se informa ese resultado real; no se cambia por `Push`. Si no
hay un registro nuevo en 30 segundos, no se da por comprobada la activación. El
script puede mostrar una etapa fija y HRESULT, sin el contenido de excepciones,
credenciales o del canal. No hay reintentos automáticos de envío; se limita a un
intento por minuto. No repetir inmediatamente ante un rechazo.

Para compilar sin registrar ni enviar:

```bat
powershell -NoProfile -ExecutionPolicy Bypass -File herramientas\ProbarRecepcionWindows.ps1 -SoloCompilar
```

## Archivos locales y retirada

Se guardan fuera del repositorio, en `%LOCALAPPDATA%\Nivora\WnsPrueba`:

- `canal.json`: dirección privada del canal, ejecutable y caducidad. **No compartir.**
- `esperada.json`: UUID de la prueba y vencimiento máximo de dos minutos.
- `intento.json`: control local de la separación entre intentos.
- `recepcion.json`: UUID recibido, activación, fecha UTC, PID e ID de notificación.
  El estado `SOLICITADA_AL_SISTEMA` no significa confirmación visual.
  La revisión 2 añade identidad Shell, estado de presentación y consulta del historial.
- `error.json`: únicamente etapa fija, HRESULT y fecha UTC.

El ejecutable queda en `nivora-frontend\build\wns-prueba\bin`, ignorado por Git.
No moverlo después de registrar: la ruta forma parte de la activación.
Para retirar exclusivamente este registro técnico, desde `nivora-frontend`:

```bat
build\wns-prueba\bin\nivora_wns_prueba.exe --retirar
```

Esta retirada no modifica la identidad `pe.nivora.Consulta`, sus preferencias,
la sesión de Flutter ni la recepción Android. Se conserva la evidencia local.

## Decisión de compatibilidad pendiente

La guía actual exige identidad de paquete para la entrega en segundo plano/COM y
califica el caso sin empaquetar como limitado. El código fuente y el ejemplo
oficial de Microsoft también implementan activación del proceso sin empaquetar
mediante el broker del sistema. Esta herramienta prueba ese caso en el equipo;
no convierte esa diferencia documental en una garantía de soporte.

Si no funciona, la siguiente vía es evaluar identidad de paquete/MSIX y el mapeo
PFN con Microsoft. Ese trámite externo no se ha enviado ni completado; esta entrega
no publica una aplicación ni sustituye el WNS nativo por navegador o sondeo.
Que un prototipo funcione tampoco sustituye la validación de distribución soportada.

Dependencias fijadas del proyecto C++ (rama estable 1.8):

- Microsoft.WindowsAppSDK.Foundation 1.8.260803002.
- Microsoft.WindowsAppSDK.Runtime 1.8.260921001.
- Microsoft.Windows.CppWinRT 2.0.250303.1.

Se usan Foundation y Runtime para evitar los componentes WinUI/IA/ML que la prueba
no necesita. Las referencias y sus metadatos se consultaron en el repositorio
oficial NuGet; MSBuild resuelve sus dependencias transitivas desde nuget.org.

## Validación de desarrollo y límites

Comprobados en Linux: 63 casos del transporte WNS simulado (incluyen destinos,
cabeceras, codificación, redirecciones, fallos de OAuth/WNS, procesos activos y
ocultación de credenciales), 11 casos C++ de UUID y deduplicación, sintaxis PowerShell
y XML del proyecto. Se conservan las 40 comprobaciones del verificador previo.
Las pruebas PowerShell se ejecutaron con 7.4.6; los scripts usan sintaxis/APIs de
Windows PowerShell 5.1, cuya ejecución requiere el PC.

No se dispone de compilador nativo Windows en el entorno de desarrollo. La revisión
1 sí se compiló y ejecutó posteriormente en el PC del usuario, como se detalla más
abajo. La revisión 2 se compiló y confirmó visualmente en el PC, como se registra al final.
El receptor aislado no configura el puente Flutter ni la API de avisos reales.
La integración posterior se documenta por separado en `recepcion-windows.md`.

### Primer intento de compilación en el PC

La restauración NuGet terminó correctamente en 22,36 segundos con MSBuild/C++ v143
y Windows SDK 10.0.26100.0. La compilación del receptor se detuvo con C3779 al
usar `JsonObject::Insert` y C2668 al convertir el HRESULT a texto. El error C2660
de esa misma llamada era consecuencia de la conversión ambigua.

Se corrigió la inclusión explícita de `winrt/Windows.Foundation.Collections.h`
para disponer de las definiciones de `IMap`, y se usa `std::uint32_t` con
`winrt::to_hstring` para preservar los 32 bits del HRESULT sin ambigüedad entre
sobrecargas. No se cambian versiones de paquetes ni credenciales. Repetir el
mismo comando; MSBuild reutiliza los paquetes ya restaurados. La compilación
completa se confirmó después en el PC para esa revisión.

### Revisión 1: transporte y activación confirmados, aviso no visible

Después de completar los componentes del runtime 1.8 en el PC, el usuario compartió
una compilación correcta, soporte WNS, canal registrado y ambos procesos ausentes
antes del envío del 3 de diciembre de 2026 a las 01:41:29, hora de Lima. Microsoft
y WNS devolvieron HTTP 200. La recepción nueva quedó registrada a las
`2026-12-03T06:41:34.709Z`, con activación `Push`, UUID
`e95314fb-5c2d-454e-9203-5a4fafaa95a9` e ID de notificación `8402`.

El usuario confirmó que **no apareció el aviso**. Por tanto, no se da por validada
la presentación, y tampoco la recepción final de la aplicación Nivora.

### Revisión 2: prueba de identidad y acceso de Inicio

Se añade la identidad fija y el acceso con CLSID descritos arriba. La documentación
Win32 explica la función del acceso de Inicio en las notificaciones de escritorio;
el reporte reproducible #6821 del repositorio de Microsoft describe un síntoma
similar con AppNotificationManager y una mejora al agregar esas propiedades.
Ese reporte corresponde a otro equipo y versión de Windows: sirve para orientar
esta prueba, no demuestra que sea la causa en el PC del usuario.

Se conserva la evidencia de transporte anterior y se añade diagnóstico del historial
propio y de `SHQueryUserNotificationState`. No se escriben permisos, políticas o
reglas del asistente de concentración. No se añaden paquetes NuGet ni se cambian
las credenciales. Se revisan sintaxis PowerShell, XML, referencias de compilación
y correspondencia con las APIs documentadas. La nueva compilación MSVC, el
comportamiento del acceso y la presentación se deben comprobar en Windows.

Fuentes primarias consultadas el 3 de diciembre de 2026:

- https://learn.microsoft.com/en-us/windows/apps/develop/notifications/push-notifications/push-quickstart
- https://learn.microsoft.com/en-us/windows/windows-app-sdk/api/winrt/microsoft.windows.pushnotifications.pushnotificationmanager.register
- https://learn.microsoft.com/en-us/windows/windows-app-sdk/api/winrt/microsoft.windows.appnotifications.appnotificationmanager.register
- https://github.com/microsoft/WindowsAppSDK-Samples/tree/main/Samples/Notifications/Push/cpp-console-unpackaged
- https://github.com/microsoft/WindowsAppSDK/blob/main/dev/PushNotifications/PushNotificationManager.cpp
- https://www.nuget.org/packages/Microsoft.WindowsAppSDK/1.8.260921001
- https://learn.microsoft.com/en-us/windows/win32/shell/enable-desktop-toast-with-appusermodelid
- https://learn.microsoft.com/en-us/windows/win32/api/propvarutil/nf-propvarutil-initpropvariantfromclsid
- https://learn.microsoft.com/en-us/windows/win32/api/shellapi/nf-shellapi-shqueryusernotificationstate
- https://github.com/microsoft/WindowsAppSDK/issues/6821

### Revisión 2: evidencia física confirmada

El 3 de diciembre de 2026 a las **02:01:58 (Lima)**, el usuario ejecutó la revisión
2 con MSBuild v143 y SDK 10.0.26100.0. Antes del envío no estaban presentes
`nivora_frontend` ni `nivora_wns_prueba`. Microsoft y WNS respondieron HTTP 200.
La activación fue `Push`, con ID de notificación **8409**, estado Shell
`ACEPTA_NOTIFICACIONES` e historial propio `ENCONTRADA`. La captura de Win+A
confirma un aviso visible «Nivora: aviso de prueba Windows», **Prueba 373b3018**,
a las 02:02. Quedan comprobadas la activación desde proceso ausente y la
presentación de este receptor aislado en ese equipo.

Esta evidencia no se traslada automáticamente al ejecutable integrado ni a
la distribución final. Su prueba propia figura en `recepcion-windows.md`.
