# API y despacho Windows por WNS

> **Alcance actualizado:** Nivora se entrega solo para celulares Android. Los resultados de Windows de este documento son antecedentes de una plataforma retirada; no son instrucciones ni validaciones de la versión actual. Véase [ADR-006](../../../docs/decisiones/ADR-006-solo-android.md).


La integración entrega avisos nuevos de consumo y recibos a Windows mediante un
receptor nativo separado de la interfaz Flutter. La prueba aislada ya fue visible
en el PC del usuario; el bundle integrado se compiló después en Windows y mostró la prueba
`c0a63d3a` con ambos procesos cerrados antes del envío. El usuario también confirmó la apertura por clic y mostró la baja
del receptor
consultada desde la aplicación. Los pasos completos están en
[recepcion-windows.md](../../nivora-frontend/documentacion/recepcion-windows.md).

## Contrato autenticado

Ruta base: `/api/v1/acceso/consulta/notificaciones/dispositivos/{id}/recepcion-windows`.
El suministro procede de la sesión de consulta; el UUID canónico identifica la
instalación. La sesión administrativa no habilita estas operaciones.

| Método | Cuerpo | Resultado |
| --- | --- | --- |
| GET | Sin cuerpo | Estado, disponibilidad del emisor y fecha de registro; nunca devuelve el canal |
| PUT | Objeto con solo `canal` | 204 al registrar con preferencia activa y permiso concedido |
| DELETE | Sin cuerpo | 204; retira solo el receptor de este suministro e instalación |
| POST `/prueba` | `{}` | 204 si Microsoft WNS acepta una prueba nueva; máximo un intento cada 60 segundos |

Se rechazan cuerpos duplicados/adicionales, formatos inválidos y destinos ajenos.
El canal debe ser HTTPS de un subdominio `notify.windows.com`, sin credenciales,
fragmento ni puerto distinto de 443; necesita consulta no vacía. La validación
se hace antes de persistir o usar el destino. El cliente HTTP no sigue redirecciones.
El lector JSON tiene límite de 4096 bytes. El contrato completo está en `openapi.json`.

Los estados 409 indican configuración incompatible; 410, canal vencido; 429 incluye
`Retry-After`; 502 indica rechazo WNS; 503, falta de configuración o disponibilidad.
La prueba no crea avisos de negocio, recibos, lecturas ni filas en la bandeja.

## Persistencia y concurrencia

Aplicar `base-datos/25-recepcion-wns.sql` sobre la base existente. Agrega cuatro
tablas: `dispositivos_wns`, `receptores_wns`, `entregas_wns` y
`pruebas_recepcion_wns`. No modifica tablas FCM ni preferencias existentes.

La huella del canal es única: otro UUID no puede apropiárselo. Un mismo UUID puede
recibir para varios suministros que haya habilitado. La renovación preserva el
corte de registro. Solo se encolan avisos creados después de registrar y habilitar
esa preferencia; el historial anterior continúa consultándose en la bandeja.

El despachador reserva con transacción, token de reserva y vencimiento. Antes de
enviar comprueba preferencia, permiso, receptor y huella actuales. Una respuesta
lenta de un canal anterior no invalida el reemplazo. Los errores temporales se
reintentan de forma acotada; 404/410 vencen el receptor. WNS 200 significa aceptación,
no entrega visual ni lectura. No existe confirmación de lectura del sistema.

## Configuración de servidor

| Variable | Valor |
| --- | --- |
| `NIVORA_WNS_HABILITADO` | `true` para habilitar; por defecto `false` |
| `NIVORA_WNS_SECRETO` | Ruta del archivo local que contiene solo el Valor del secreto |
| `NIVORA_WNS_CLIENTE` | ID público de aplicación; por defecto el registro Nivora Windows |
| `NIVORA_WNS_INQUILINO` | ID público del directorio; por defecto el directorio configurado |

`herramientas/IniciarConNotificacionesWindows.ps1` comprueba la ruta fuera del
repositorio y encadena el arranque habitual con identidad, FCM y WNS. Usa los
archivos locales existentes; restaura sus variables WNS al finalizar. No incluye
secretos en los argumentos, el ZIP, el código o los mensajes de diagnóstico.

El emisor solicita OAuth a Microsoft con formulario codificado, ámbito WNS
`.default`, token Bearer temporal y caché en memoria. Los datos raw llevan versión,
identificador, suministro, tipo, periodo y fecha UTC. No llevan DNI, nombres,
importes ni credenciales. La prueba usa UUID propio y TTL de 60 segundos; los avisos
de negocio usan TTL de 600 segundos. Una aceptación de prueba no dispara reintentos.

El ID del objeto **administrado** usado por el receptor nativo está fijado en
`windows/wns_receptor/receptor.cpp`. Cambiar el registro Entra requiere coordinar
ese ID con cliente/directorio del servidor y recompilar; los identificadores no
son intercambiables.

## Pruebas

Esta entrega pasó `mvnw package` con **830 pruebas**, sin fallos ni omisiones,
en Linux con JDK 21.0.13.1. Incluye 34 casos nuevos de WNS: transporte HTTP local,
contrato autenticado y almacenamiento/concurrencia. Los tests JDBC usan el motor
de pruebas del proyecto; la migración de las cuatro tablas y la ejecución con MySQL se comprobaron
posteriormente en el PC mediante las salidas compartidas por el usuario. No se utilizaron credenciales Microsoft del usuario.
