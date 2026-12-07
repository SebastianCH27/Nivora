# Enfoque arquitectónico: Clean Architecture

**Alcance actualizado:** Android, sobre la base `d4d68ba`; decisión [ADR-006](../decisiones/ADR-006-solo-android.md).

Nivora organiza su backend Java por módulos y, dentro de ellos, por dominio,
aplicación, infraestructura y presentación. El cliente Flutter es otra
aplicación que consume la API REST. El prototipo inicial se conserva en
`tecnologia/nivora-boilerplate/` como antecedente de los laboratorios.

| Capa del backend | Responsabilidad | Ejemplo real del módulo de lecturas |
| --- | --- | --- |
| Presentación | Recibir parámetros, usar la sesión autenticada y convertir resultados y errores a HTTP. | `ConsumoActualController` |
| Aplicación | Coordinar consultas y reglas mediante contratos inyectados. | `ConsultarConsumoActual` |
| Dominio y contratos | Calcular el consumo y expresar qué datos necesita el caso de uso. | `ConsumoPeriodo`, `ConsultaLecturasPeriodo` |
| Infraestructura | Implementar persistencia, comunicación y composición de objetos. | `ConsultaLecturasPeriodoJdbc`, `ConsumoActualConfiguracion` |

## Dependencias del código

![Dependencias internas del backend](../img/paquetes-lecturas-nivora.png)

[SVG](../img/paquetes-lecturas-nivora.svg) · [Fuente PlantUML](../diagramas/paquetes-lecturas-nivora.puml)

Las flechas de este diagrama indican dependencias del código. Presentación
utiliza aplicación; aplicación utiliza dominio y contratos; infraestructura
implementa contratos del dominio. Las clases de configuración de Spring
construyen los casos de uso e inyectan sus colaboradores.

Dominio y aplicación no importan Spring, JDBC ni controladores. Utilizan Java,
sus tipos y contratos del núcleo. La infraestructura puede usar Spring JDBC,
transacciones, clientes HTTP y bibliotecas de notificaciones.

## Ejemplo de consulta

`ConsumoActualController.actual()` recibe el suministro de la sesión y llama
a `ConsultarConsumoActual.ejecutar()`. El caso obtiene el calendario y las
lecturas mediante `RepositorioPeriodosMensuales` y `ConsultaLecturasPeriodo`,
y calcula el resultado con `ConsumoPeriodo.calcular()`.

`ConsultaLecturasPeriodoJdbc` implementa la consulta local con `JdbcTemplate`.
El caso de uso no contiene SQL ni consulta la Empresa de Agua para responder.
La respuesta distingue consumo completo, parcial, incompatible y sin datos,
además del estado de actualización de las lecturas.

## Sincronización y entrega

La recuperación utiliza `RecuperarLecturasConCorte`, sus contratos y los
adaptadores HTTP/JDBC. La confirmación persiste lecturas, incidencias y avance
del cursor dentro de una transacción. Las tareas programadas y la entrega
FCM o Web Push pertenecen al mismo backend desplegable.

Flutter presenta los resultados y administra la interacción con el dispositivo.
Las reglas de consumo, tarifas, proyección y generación de avisos permanecen
en el backend. El código nativo Android gestiona sus capacidades
de plataforma; no cambia esa dirección de dependencias del backend.

## Evidencia y documentos relacionados

`DependenciasArquitecturaTests` comprueba los límites de importación.
La revisión de este corte identificó 143 archivos Java en dominio/aplicación
sin importaciones de Spring, JDBC, Jakarta, presentación o infraestructura.
Este control no sustituye las pruebas funcionales y de los adaptadores.

- [Estilo arquitectónico](estilo-arquitectonico.md)
- [Diseño interno](../03-diseño-de-software/diseño-interno/diseño-interno-de-modulos.md)
- [ADR-005: tecnología vigente](../decisiones/ADR-005-stack-java-flutter.md)
- [Código del ejemplo](../../tecnologia/nivora-backend/src/main/java/pe/nivora/backend/lecturas/)
