# Verificación del bloque de acceso

La parte 6 comprueba la integración entre las rutas de acceso, los
adaptadores HTTP y el almacenamiento de sesiones. Usa Nivora en un puerto
local, H2 y respuestas ficticias de la Empresa de Agua y de APIsPERU. El
adaptador de identidad envía una credencial ficticia al servidor de pruebas.

| Caso | Comprobación |
|---|---|
| Suministro y DNI válidos | Nivora consulta ambas rutas HTTP, conserva los ceros iniciales y registra el acceso. El token de APIsPERU viaja en el parametro `token` de la consulta, codificado y sin registrar la URI. |
| Suministro ausente confirmado | HTTP 401. La validación se detiene antes de consultar la identidad. |
| Ruta de suministro incompatible | HTTP 503. El fallo conserva su significado de integración. |
| Credencial, cuota o servicio de identidad indisponible | HTTP 503. La respuesta protege el DNI y el token del proveedor. |
| HTTP 200 de identidad sin un resultado confirmado | HTTP 503 y cero sesiones creadas. |
| Proveedores indisponibles durante un nuevo acceso | HTTP 503. Una sesión existente conserva su vigencia. |
| Permisos por tipo de sesión | Consulta y administración acceden a sus rutas autorizadas. El uso de un token en rutas del otro tipo recibe HTTP 401. |
| Cierre de sesión de consulta | HTTP 204. Un intento posterior con ese token recibe HTTP 401. |

Las pruebas de las partes anteriores cubren formato de entrada, vencimiento,
límite de intentos, operaciones concurrentes y reversión de la escritura
ante un fallo de almacenamiento. La comprobación de la parte 5 con MySQL
8.0.46 incluyó la conservación de una sesión después de reiniciar.

Desde CMD, en `tecnologia\nivora-backend`, ejecuta toda la suite.

```bat
mvnw.cmd clean verify
```

Para ejecutar el conjunto de integración de forma aislada, usa este comando.

```bat
mvnw.cmd -Dtest=AccesoConsultaIntegradoTests test
```

La secuencia esperada en Windows con la Empresa de Agua, MySQL y APIsPERU es
**201 → 200 → 204 → 401**. Debe comprobarse con las credenciales vigentes y el
contrato actualizado de identidad. Se puede repetir con los pasos de
[Sesiones de consulta](sesiones-consulta.md). Las operaciones con una cuenta
administrativa se describen en [Sesiones administrativas](sesiones-administrativas.md).

El conjunto de integración también comprueba los permisos, la paginación
y la entrega de DNI completo solo a la sesión administrativa autorizada en las rutas de
[suministros y registros de acceso](registros-acceso.md).
La comprobación posterior de EQ-06 está en
[despliegue de pruebas con HTTPS](verificacion-https.md).
