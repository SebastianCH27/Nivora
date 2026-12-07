# Comprobación previa de recepción Windows

> **Alcance actualizado:** Nivora se entrega solo para celulares Android. Los resultados de Windows de este documento son antecedentes de una plataforma retirada; no son instrucciones ni validaciones de la versión actual. Véase [ADR-006](../../../docs/decisiones/ADR-006-solo-android.md).


Estado: autenticación confirmada y receptor aislado comprobado físicamente con
proceso cerrado. La recepción Android parte de `16da9e7`. La integración con
la aplicación Nivora se describe en `recepcion-windows.md`; también se confirmó
posteriormente con la prueba visible `c0a63d3a`. Este verificador solo comprueba
requisitos y autenticación.

## Ejecutar en el PC Windows

Guarda solo el **Valor** del secreto de cliente de Entra ID en
`C:\Users\HP\nivora-wns-secret.txt`. Ese archivo queda fuera del repositorio.
El script no contiene el secreto ni lo imprime; tampoco imprime el token obtenido.

Desde CMD:

```bat
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-backend
powershell -NoProfile -ExecutionPolicy Bypass -File herramientas\ComprobarConfiguracionWindows.ps1
```

No requiere iniciar MySQL, empresa-agua ni nivora-backend. No instala componentes,
no registra receptores, no envía notificaciones, no crea recursos de Azure y no
modifica las preferencias, la sesión ni el registro de notificaciones Android.
Consulta las herramientas C++, Windows SDK, paquetes Windows App Runtime del
usuario y la presencia del comando `dotnet` para decidir cómo compilar el receptor.
La presencia de esos componentes no certifica que WNS sea compatible.

## Identificadores públicos de Nivora Windows

| Identificador | Valor | Uso |
| --- | --- | --- |
| Aplicación (cliente) | `d5dc9335-89d3-415c-95af-83eb505893d3` | Solicitar token del servidor |
| Directorio (inquilino) | `f95774ac-9a23-433b-9872-2515910da8a3` | Endpoint OAuth del directorio |
| Objeto de la aplicación administrada | `6299d068-1204-43be-b70c-cb232584f704` | `CreateChannelAsync` del receptor |

El identificador de objeto del registro de aplicaciones es distinto al de la
aplicación administrada; no se intercambian. Los dos primeros valores son parámetros
del script, para que el proyecto pueda utilizar otro registro de Entra ID sin
cambiar el código. `-ArchivoSecreto` permite indicar otra ruta fuera del repositorio.

## Qué comprueba

El script solicita un token temporal a
`https://login.microsoftonline.com/{inquilino}/oauth2/v2.0/token`, usando
`client_credentials`, formulario codificado y el ámbito
`https://wns.windows.com/.default`. El destino HTTPS es fijo y no sigue redirecciones.
El secreto se lee con detección de BOM, se valida como una sola línea y se envía
únicamente a ese endpoint. No se modifica la validación TLS. Se restaura la
configuración TLS del proceso al terminar.

Un resultado `HTTP de Microsoft: 200` junto con `Autenticacion WNS: CONFIRMADA`
confirma que Microsoft emitió un token Bearer no vacío, con vigencia positiva.
No demuestra que exista un canal, que WNS acepte un aviso o que aparezca en pantalla.
Ante un rechazo se muestra el estado HTTP y, si existe, un código AADSTS numérico;
se omite la descripción cruda del proveedor y cualquier credencial.

## Validación nativa posterior

Comprobar `PushNotificationManager.IsSupported()` en el PC, registrar un receptor
nativo y solicitar un canal con el objeto de la aplicación administrada. Después,
probar un aviso nuevo con el proceso de Nivora realmente ausente antes del envío.
No se puede sustituir esa evidencia por una notificación local o por un proceso
residente que siga ejecutándose tras cerrar la ventana.

La guía actual de Microsoft limita las aplicaciones sin identidad de paquete y
exige identidad para entrega en segundo plano/activación COM. La referencia de API
y el ejemplo oficial sin empaquetar también describen registro y activación de
procesos sin paquete. Esta diferencia requiere una prueba nativa en el equipo;
no se da por resuelta con esta comprobación. Si se necesita MSIX o identidad
externa, hay un trámite de mapeo PFN con Microsoft que aún no se ha realizado.

Fuentes oficiales consultadas el 3 de diciembre de 2026:

- https://learn.microsoft.com/en-us/windows/apps/develop/notifications/push-notifications/push-quickstart
- https://learn.microsoft.com/en-us/windows/windows-app-sdk/api/winrt/microsoft.windows.pushnotifications.pushnotificationmanager.register
- https://github.com/microsoft/WindowsAppSDK-Samples/tree/main/Samples/Notifications/Push/cpp-console-unpackaged
- https://learn.microsoft.com/en-us/entra/identity-platform/v2-oauth2-client-creds-grant-flow

## Validación de esta entrega

Se ejecutaron 40 comprobaciones correctas con PowerShell 7.4.6 en Linux: analizador,
lectura de archivos, exclusión del repositorio, interpretación de respuestas,
transporte HTTP simulado, codificación de caracteres especiales, restauración de
TLS y ausencia de secretos/tokens en los resultados. El script productivo usa
sintaxis y APIs disponibles en Windows PowerShell 5.1; su ejecución en esa versión
se confirmó posteriormente mediante la ejecución compartida por el usuario en
Windows: lectura del archivo local correcta, HTTP 200 y autenticación WNS confirmada.
Se detectaron C++/MSBuild, Windows SDK 10.0.26100.0 y paquetes Framework, Main y
Singleton; el comando `dotnet` no estaba disponible. No se utilizó la credencial
del usuario en el entorno de desarrollo. La revisión 1 del receptor se compiló
posteriormente en el PC y recibió una activación Push nueva con los procesos
cerrados antes del envío; el usuario informó que no vio el aviso. La revisión 2 se compiló después y el usuario mostró el aviso visible de la
prueba `373b3018` (03/12/2026 02:02 Lima, ID 8409). La integración de ese receptor
con Nivora se comprobó por separado: prueba visible `c0a63d3a`, ID 8415,
03/12/2026 03:03 Lima, seguida de apertura por clic y retirada del registro.
