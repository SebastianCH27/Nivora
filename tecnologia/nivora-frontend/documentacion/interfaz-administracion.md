# Interfaz administrativa de Nivora

Base: `fd390b4`. La aplicación Flutter incorpora acceso administrativo para
Windows y Android, usando los endpoints existentes. El acceso de consulta conserva
su recorrido con suministro y DNI. No se agrega registro público de administradores.

## Instalar esta entrega

Si ya instalaste el APK corregido y comprobaste Atrás, el cierre posterior solo
actualiza documentación: copia los archivos sin volver a compilar ni instalar.

El cierre documental de la revisión 3 quedó incluido en `6f869a9`. La actualización
posterior corrige el botón Atrás y sí requiere recompilar Flutter para la plataforma
que se vaya a utilizar. Sobre `6f869a9` no requiere compilar ni reiniciar el backend;
para Android se genera un APK nuevo. Consulta
[correccion-boton-atras.md](correccion-boton-atras.md).
Para una primera instalación, aplica también el backend indicado en
[dni-administrativo.md](dni-administrativo.md); después compila Flutter:

1. Cierra la aplicación Nivora. Copia la carpeta **tecnologia** del ZIP dentro de
   `C:\Users\HP\Desktop\Nivora` y acepta reemplazar los archivos coincidentes.
2. Empresa-agua y el backend pueden seguir detenidos mientras compilas.
3. En CMD normal, ejecuta uno por uno:

```bat
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-frontend
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter build windows --debug
```

El análisis de desarrollo quedó sin observaciones y pasaron **674 pruebas**.
La revisión 3 se ejecutó en Windows y su recorrido está registrado en
[validacion-interfaz-administracion.md](validacion-interfaz-administracion.md).

El backend actualizado pasó **831 pruebas** también en el PC. La revisión 2 cambió
la respuesta de accesos para entregar el DNI completo al administrador autorizado;
la ruta y su permiso se conservan. No se agregan migraciones. La integración
WNS/FCM de `fd390b4` y el receptor nativo del bundle Windows se conservan.

Para Android se genera `flutter build apk --debug` y se reinstala con el flujo ADB
ya usado. El recorrido breve de administración se confirmó en el Samsung. Tras
instalar el ajuste posterior, el usuario confirmó que Atrás mantiene la sesión.
Las pruebas de 320 px complementan esa confirmación y no sustituyen la ejecución
física de otros recorridos no comprobados.

## Arrancar y abrir

Inicia empresa-agua y Nivora como en la validación anterior, manteniendo abiertas
sus ventanas. El ayudante existente del backend conserva WNS y FCM:

```bat
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-backend
powershell -NoProfile -STA -ExecutionPolicy Bypass -File herramientas\IniciarConNotificacionesWindows.ps1
```

Consulta los dos servicios desde otra CMD:

```bat
curl.exe -i --max-time 20 "http://127.0.0.1:8081/actuator/health"
curl.exe -i --max-time 20 "http://127.0.0.1:8082/actuator/health"
```

Con ambos disponibles, abre la aplicación compilada:

```bat
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-frontend
start "" "build\windows\x64\runner\Debug\nivora_frontend.exe"
```

En el acceso inicial aparece **Acceso de administración**. Usa el usuario y clave
de la cuenta administrativa existente, que son distintos del suministro y DNI.
La inicialización del backend ya realizada se conserva. Si no recuerdas el usuario,
esta consulta MySQL muestra solo datos de las cuentas, sin claves ni hashes:

```sql
SELECT usuario, nombre, activa, gestionar_administradores, cambio_clave_requerido
FROM nivora.administradores ORDER BY usuario;
```

## Opciones de la interfaz

| Sección | Funciones |
| --- | --- |
| Inicio | Identidad de la cuenta, accesos a secciones y actualización de sesión/permisos |
| Administradores | Listado paginado, consulta, alta, estado, permiso de gestión, restablecimiento y auditoría paginada |
| Suministros y accesos | Listado paginado de suministros verificados y accesos con DNI completo para administradores con CONSULTAR_ACCESOS |
| Supervisión | Estado de lecturas/recibos, incidencias paginadas y programación de reintentos |
| Tarifas | Historial importado/publicado, consulta de revisión y publicación con editor de tramos |
| Calendario mensual | Reglas y periodo actual; publicación desde un mes futuro |
| Alertas de consumo | Consulta y cambio de habilitación de las evaluaciones |
| Mi clave | Cambio de clave propia con cierre de las sesiones anteriores |

En escritorio hay un menú lateral. En pantalla estrecha, un selector de sección.
Los listados muestran una página de hasta 20 entradas; **Siguiente página** utiliza
el cursor devuelto por el servidor. **Listar** vuelve al inicio del listado.
Los detalles de tarifas y supervisión se presentan con etiquetas legibles, sin
pedir al usuario que escriba JSON.

## Sesiones y permisos

- La sesión administrativa usa su propio token. Los datos de consulta y sus
  credenciales no se reutilizan para administrar.
- El token se mantiene en memoria; no se escribe en archivos, preferencias o
  argumentos de procesos. Cerrar la app requiere ingresar nuevamente.
- Si hay cambio de clave obligatorio, únicamente se ofrecen cambio propio y cierre.
  Después de guardarlo, se debe ingresar con la clave nueva.
- Las opciones dependen de los permisos recibidos. Una cuenta sin gestión de
  administradores conserva las otras secciones autorizadas.
- El cliente comprueba la sesión antes de cada consulta/cambio. El backend vuelve
  a autorizar cada petición. Un 401 limpia el acceso local; un 403 actualiza los
  permisos y retira los datos de la consulta que ya no está autorizada.
- El vencimiento absoluto o por inactividad devuelve al acceso. No se envían
  consultas de mantenimiento para prolongar una sesión sin actividad.
- Cerrar sesión limpia la pantalla. Si falla la revocación remota, el mensaje
  distingue ese fallo del cierre local; la sesión del servidor conserva su plazo.

## Confirmar un cambio

Los formularios presentan campos propios de cada operación. **Revisar cambio**
valida los datos y muestra un resumen sin claves. Debes marcar la confirmación
antes de pulsar **Confirmar cambio**. Las claves no se recortan y se ocultan al
escribir. Se limpian después de un intento y al cerrar el formulario.

Las operaciones sobre cuentas piden la clave actual de quien actúa, tal como
exige el backend. Las claves iniciales/temporales/nuevas necesitan 15-128 caracteres;
la confirmación de una clave antigua conserva la compatibilidad de la cuenta
existente. El formulario pide repetir la clave nueva para evitar errores.

Tarifas y calendario utilizan la revisión obtenida por su consulta previa, sin
hacerla editable. Un conflicto requiere actualizar la consulta. En tarifas los
importes usan punto decimal, sin separadores de miles: cargo fijo hasta dos
decimales; cantidades hasta tres; precios e IGV hasta cuatro. Los tramos empiezan
en cero, deben ser continuos y el último queda sin tope. El backend conserva las
validaciones de vigencia, continuidad, revisiones y último gestor utilizable.

Las escrituras no se reintentan automáticamente. Si se pierde la respuesta, se
pide consultar el estado antes de repetir. Un reintento de integración aceptado
significa **programado**, no sincronización terminada. Los límites 429 muestran
el plazo de espera del servidor y bloquean nuevos intentos durante ese plazo.

## Botón Atrás

En administración, Atrás cierra el formulario sin guardar; otro retroceso vuelve
al inicio. Mi clave vuelve directamente al inicio, salvo si su cambio es obligatorio.
En ese caso no se permite saltar el requisito. En el inicio se pregunta si se desea
salir: **Seguir en Nivora** conserva la sesión; **Salir** cierra la aplicación.
Mientras se procesa una operación administrativa, Atrás espera su resultado.
En la consulta de suministro, Atrás vuelve a Consumo actual antes de ofrecer salir.
El acceso administrativo sin sesión permite volver al acceso de suministro.
No se almacenan claves ni tokens para conseguir ese comportamiento.

## Comprobación en el PC

Primero verifica acceso, secciones, listados y cierre con tu cuenta existente.
Las operaciones de cuentas se pueden recorrer con una cuenta de prueba creada
desde el panel: alta sin gestión, primer acceso, cambio obligatorio, nuevo acceso,
restablecimiento y desactivación al terminar. Los eventos quedan en la auditoría.

Tarifas, calendario y alertas actúan sobre la configuración real del servidor:
revisa el suministro, las fechas y el resumen de la operación antes de confirmar.
La prueba completa de publicaciones y sincronización corresponde a la validación
funcional con los datos del proyecto; las pruebas automatizadas no se presentan
como esa evidencia física.

La matriz de pruebas y límites está en `validacion-interfaz-administracion.md`.

## Mantenimiento del contrato

`lib/src/contrato_administracion.dart` conserva los esquemas y permisos de OpenAPI
necesarios para las 24 operaciones. Incluye la huella del documento de origen.
`modelos_administracion.dart` valida tipos, fechas UTC, decimales, identidad de
sesión y alcance del suministro/cuenta antes de presentar la respuesta.

Si cambia el contrato del backend, regenera y revisa las pruebas:

```bat
python herramientas\GenerarContratoAdministracion.py
```

El generador usa Python estándar y no se ejecuta al iniciar la app. Las clases
nuevas se separan en transporte/modelos, controlador, formulario y presentación.

## Revisión 1 de la entrega

La auditoría admite el evento histórico de creación inicial sin usuario actor.
Las solicitudes ajenas a un suministro no conservan su código en los rótulos.
Consulta [correccion-auditoria-administrativa.md](correccion-auditoria-administrativa.md)
para la causa, las pruebas de regresión y la aplicación de esta revisión.

La revisión 3 corrige el botón de consulta de incidencias y conserva el recurso
de los reintentos de lecturas y recibos. Consulta
[la corrección de Supervisión](correccion-consulta-incidencias.md).
