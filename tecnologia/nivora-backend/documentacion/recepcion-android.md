# Recepción nativa Android: contrato FCM

El alta y la baja conservan el alcance de la sesión de consulta y el UUID de
instalación. No sustituyen el permiso ni la preferencia existentes. Android
utiliza FCM HTTP v1; el Web Push anterior permanece separado.

| Método | Ruta bajo `/api/v1/acceso/consulta/notificaciones` | Resultado |
|---|---|---|
| GET | `/dispositivos/{id}/recepcion-android` | 200 con `idDispositivo`, `servicioDisponible`, `registrada`, `registradaEn`. Omite token. |
| PUT | `/dispositivos/{id}/recepcion-android` | 204. Cuerpo JSON: solo `token` de FCM. Requiere emisor habilitado y preferencia activa/concedida. |
| POST | `/dispositivos/{id}/recepcion-android/prueba` | 204 si FCM acepta un aviso técnico PRUEBA; cuerpo `{}`. Requiere registro vigente y preferencia activa/concedida. |
| DELETE | `/dispositivos/{id}/recepcion-android` | 204 idempotente, incluso con emisor deshabilitado. Baja solo de ese suministro/UUID. |

Todas requieren Bearer de consulta. `Cache-Control: no-store`. Errores:
400 formato, 401 sesión, 409 preferencia inactiva o token de otro UUID,
413 cuerpo mayor de 4096 bytes, 415 formato no JSON UTF-8 y 503 indisponibilidad.
El OpenAPI incluye las cuatro operaciones y el DTO de respuesta.

Una instalación puede asociar su token a varios suministros. La huella del token
es única en `dispositivos_fcm`, y la pareja suministro/UUID es única en
`receptores_fcm`. Una colisión revierte la transacción y conserva el registro
anterior. La renovación del mismo receptor no mueve su fecha de alta.

La cola aplica los cortes de alta y última activación. La reserva dura 60 s;
seis intentos con espera exponencial desde 30 s, respetando Retry-After hasta
24 horas. Un 404 genérico no expira un token: hace falta `UNREGISTERED` en el
error FCM. La finalización verifica la huella del token para impedir que una
respuesta de un token anterior invalide el reemplazo.

Los mensajes son de datos con prioridad HIGH y TTL de 600 segundos. Android
valida tipo, periodo, suministro e identificador y decide si presenta el aviso.
No contienen DNI, sesión, importes ni lecturas. El texto visible se construye
localmente. ACEPTADA indica que FCM aceptó la solicitud, no entrega al celular.
La deduplicación local y el identificador estable reducen avisos repetidos.

Configuración:

- `NIVORA_FCM_HABILITADO=true` habilita el despachador.
- `NIVORA_FCM_CREDENCIALES` señala un archivo de cuenta de servicio fuera del
  repositorio. La librería oficial Google Auth gestiona acceso OAuth y renovación.
- El archivo de cuenta de servicio debe ser del mismo proyecto que Android.
- `nivora.fcm.intervalo-ms` está configurado en 10000 ms.
- Aplica `base-datos/23-recepcion-fcm.sql` y recompila el backend.

La guía con comandos CMD, Firebase y comprobaciones está en
`../../nivora-frontend/documentacion/recepcion-nativa.md`.

Pruebas agregadas:

- `RecepcionFcmJdbcTests`: idempotencia, aislamiento, varios suministros,
  colisiones, nuevos avisos, baja, reactivación, reserva, rotación y reintentos.
- `EmisorFcmHttpTests`: payload HTTP v1, respuestas FCM, espera, credenciales y
  errores sin exposición de secretos. Servidor HTTP local; no usa Google real.
- `RecepcionAndroidHttpTests`: autorización, contrato, entradas estrictas,
  alcance, consulta sin token y fallos de almacenamiento.
- `DocumentacionApiTests` comprueba que OpenAPI conserva rutas y tipos reales.

## Aviso técnico de prueba

Aplica también `base-datos/24-pruebas-recepcion-fcm.sql`. La tabla independiente
`pruebas_recepcion_fcm` limita los intentos a uno cada 60 segundos por receptor,
incluso tras fallos. La reserva bloquea el receptor en una transacción; dos
solicitudes simultáneas no generan dos envíos. La baja elimina su registro de
límite mediante la clave foránea. No altera lecturas, tarifas, recibos, alertas,
marcas de lectura ni la cola de avisos de negocio.

El POST usa el token guardado del receptor del suministro autenticado. No acepta
token, suministro ni texto en el cuerpo. El emisor utiliza las mismas credenciales,
endpoint HTTP v1 y transporte que los avisos habituales. Envía `tipo=PRUEBA`,
identificador UUID independiente y TTL de 60 segundos. Android valida estos datos
y muestra «Nivora: aviso de prueba» únicamente si la recepción local está activa.
No se añade un tipo PRUEBA al dominio de la bandeja.

Respuestas adicionales: 410 token caducado (registrar otra vez), 429 límite con
Retry-After en segundos, 502 rechazo de Firebase y 503 fallo temporal o servicio
deshabilitado. No hay reintentos automáticos del aviso técnico. 204 confirma
aceptación por Firebase, nunca que haya aparecido en pantalla. La evidencia
visual la proporciona el celular. Esta prueba valida el recorrido de entrega;
la generación de avisos de negocio se comprueba por separado.

Pruebas añadidas: concurrencia y aislamiento en JDBC; autenticación, alcance,
formato y errores HTTP; payload técnico de FCM; controlador y API de Flutter;
parser Kotlin para pruebas, alertas y recibos. El emisor usa un servidor HTTP
local en estas pruebas: no hay envío a Google ni credenciales reales.
