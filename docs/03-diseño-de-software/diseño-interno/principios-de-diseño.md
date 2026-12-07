# Principios de diseño

**Alcance actualizado:** Android, sobre la base `d4d68ba`; decisión [ADR-006](../decisiones/ADR-006-solo-android.md).

![Principios aplicados al módulo de lecturas](../../img/solid-lecturas-nivora.png)

[SVG](../../img/solid-lecturas-nivora.svg) · [Fuente](../../diagramas/solid-lecturas-nivora.puml)

| Principio | Ejemplo real | Límite de la afirmación |
| --- | --- | --- |
| Responsabilidad única | El controlador adapta HTTP; el caso coordina; `ConsumoPeriodo` calcula; JDBC persiste. | Separar carpetas no demuestra que toda clase tenga una sola razón de cambio. |
| Abierto/cerrado | Otro adaptador puede implementar `ConsultaLecturasPeriodo` sin cambiar el cálculo. | Cambiar las operaciones del contrato sí exige revisar consumidores e implementaciones. |
| Sustitución | Un repositorio de prueba o JDBC satisface las operaciones de su interfaz. | Debe preservar semántica, resultados y errores; implementar la interfaz no basta. |
| Segregación de interfaces | `ConsultaLecturasPeriodo`, `FuenteLecturasConCorte` y `RepositorioRecuperacionLecturas` separan necesidades. | Cada caso recibe los contratos que requiere; se revisan al ampliar operaciones. |
| Inversión de dependencias | Aplicación conoce contratos; infraestructura los implementa. | La composición concreta queda en configuraciones externas al núcleo. |

Las reglas de consumo, costos y proyección permanecen en el backend. Flutter
presenta datos y resuelve la interacción de Android. Los parámetros
se validan en las fronteras y los estados parciales o incompatibles se expresan
sin convertir ausencia de datos en consumo cero.

La revisión de importaciones y `DependenciasArquitecturaTests` sustentan la
dirección de dependencias. Las pruebas de dominio, persistencia, contratos y
API comprueban comportamientos distintos. La cobertura cuantifica ejecución;
no prueba por sí sola diseño correcto ni ausencia de errores.

- [Enfoque arquitectónico](../../02-arquitectura-software/enfoque-arquitectonico.md)
- [Patrones](patrones-de-diseño.md)
