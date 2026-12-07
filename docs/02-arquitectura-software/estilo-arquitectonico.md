# Estilo arquitectónico: monolito modular

**Alcance actualizado:** Android, sobre la base `d4d68ba`; decisión [ADR-006](../decisiones/ADR-006-solo-android.md).

El backend propio de Nivora es un monolito modular: una aplicación Java 21,
Spring Boot 4.1.2 y MySQL, desplegada como un JAR. Contiene las funciones de
consulta, administración, sincronización y notificación.

La Empresa de Agua es un servicio simulado separado, también Java/Spring Boot
y MySQL. Representa al proveedor externo de suministros, lecturas, tarifas y
recibos. Tener ese simulador separado no convierte cada módulo de Nivora en
un microservicio. Flutter es el cliente para Android.

| Módulo o apoyo | Paquete Java del backend | Responsabilidad |
| --- | --- | --- |
| Acceso y suministros | `acceso` | Validación, sesiones, cuentas, permisos y registros de acceso. |
| Lecturas, consumo e historial | `lecturas` | Incorporación, recuperación, consumo, historial y estadísticas. |
| Tarifas, costos y proyecciones | `tarifas` | Tarifas y vigencias, costos estimados, comparación y proyección. |
| Alertas y notificaciones | `notificaciones` | Avisos, preferencias, receptores y entrega FCM/Web Push. |
| Recibos | `recibos` | Incorporación, consulta, supervisión y avisos de disponibilidad. |
| Periodos | `periodos` | Calendario utilizado por los cálculos mensuales. |
| Integración y elementos compartidos | `integracion`, `compartido` | Incidencias, reintentos, transporte y coordinación programada. |

Los cinco módulos de negocio del diseño inicial conservan su propósito.
Los paquetes de apoyo expresan responsabilidades que el código actual ya
separó; no representan nuevos procesos desplegables.

## Decisiones que se mantienen

La API concentra las reglas y comprueba sesión y permisos. Las consultas
trabajan con información conservada en `nivora`, mientras las tareas incorporan
datos externos. Un fallo del proveedor no elimina los datos aceptados. El acceso
nuevo puede fallar cuando necesita una comprobación externa no disponible.

Los contratos separan las necesidades del núcleo de JDBC, HTTP y los emisores.
Las sesiones y el estado operativo se persisten mediante repositorios JDBC.
Los importes de costos y proyección son estimaciones; el importe definitivo
proviene del recibo de la empresa.

## Despliegue y validación

| Elemento local | Puerto o destino |
| --- | --- |
| MySQL | 3306; bases `nivora` y `empresa_agua`. |
| Empresa de Agua | 8081. |
| Backend de Nivora | 8082. |
| Jenkins | 8080; herramienta de construcción y pruebas. |

El despliegue local usa HTTP de bucle local; la comunicación pública requiere
la configuración HTTPS documentada. La API de identidad usa APIsPERU como
intermediario, no una conexión directa con RENIEC. Los avisos de Android usan
FCM, con su configuración y permisos.

Las pruebas de carga anteriores conservan su versión, entorno y alcance.
Este cambio documental no acredita otra carga de 5.000 usuarios ni un
nuevo despliegue público. La distribución y el diseño visual siguen en sus
bloques correspondientes.

- [Contenedores C4](../04-modelo-c4/Nivel2-DiagramadeContenedores.md)
- [Clean Architecture](enfoque-arquitectonico.md)
- [ADR-001](../decisiones/ADR-001-monolito-modular.md)
- [ADR-005](../decisiones/ADR-005-stack-java-flutter.md)
