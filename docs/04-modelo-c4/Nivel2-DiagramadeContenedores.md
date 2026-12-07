# Nivel 2 · Contenedores

**Alcance actualizado:** Android, sobre la base `d4d68ba`; decisión [ADR-006](../decisiones/ADR-006-solo-android.md).

![Contenedores de Nivora](../img/nivel2-contenedores-nivora.png)

[SVG](../img/nivel2-contenedores-nivora.svg) · [Fuente PlantUML](../diagramas/nivel2-contenedores-nivora.puml)

Un contenedor C4 es una aplicación o un almacén de datos. La representación
no presupone Docker ni varias máquinas físicas.

| Contenedor propio | Tecnología y ubicación | Responsabilidad |
| --- | --- | --- |
| Cliente Android | Flutter/Dart, `tecnologia/nivora-frontend/` | Presentar consulta y administración; integrarse con las capacidades del dispositivo. |
| Backend | Java 21, Spring Boot 4.1.2, `tecnologia/nivora-backend/`, puerto 8082 | API REST, sesiones, reglas, sincronización y avisos. |
| Datos Nivora | MySQL, base `nivora`, puerto 3306 local | Persistir el estado operativo y las sesiones mediante adaptadores JDBC. |

| Sistema externo al límite de Nivora | Tecnología o mecanismo |
| --- | --- |
| Empresa de Agua simulada | Java 21/Spring Boot, puerto 8081, MySQL `empresa_agua`. Aplicación separada en este repositorio. |
| APIsPERU | HTTPS/JSON desde el backend. |
| FCM/Web Push | HTTPS desde los emisores del backend; entrega a receptores admitidos. |

## Comunicaciones

Flutter utiliza REST/JSON y sesiones `Authorization: Bearer` opacas. Las
sesiones de consulta y administración tienen alcances diferentes. Los
permisos se comprueban en el backend.

El backend accede a MySQL mediante JDBC. Los adaptadores HTTP consultan
suministros, lecturas paginadas, cortes, inventarios, tarifas y recibos de la
Empresa de Agua. Las consultas habituales leen MySQL de Nivora; no necesitan
una petición nueva a la empresa en cada consulta.

Durante el desarrollo, Android puede acceder por el puente ADB. Para la
presentación, el APK utiliza HTTPS público de ngrok, que reenvía al puerto
8082 del PC. MySQL y ambos servicios siguen en ese PC. La validación previa
del APK conserva su versión; el APK ajustado requiere una nueva comprobación.

El backend envía a FCM para Android. También conserva
el adaptador Web Push; no existe un cliente web de producción equivalente
al Flutter por el hecho de conservar el boilerplate.

Jenkins verifica el código como herramienta de desarrollo. No es un
contenedor funcional necesario para abrir Nivora.

- [Nivel 1](Nivel1-DiagramadeContextodelSistema.md)
- [Nivel 3](Nivel3-Diagrama-de-Componentes.md)
- [API y sesiones](../../tecnologia/nivora-backend/documentacion/api.md)
- [Guía local](../06-documentacion-automatizacion/guia-ejecucion.md)
