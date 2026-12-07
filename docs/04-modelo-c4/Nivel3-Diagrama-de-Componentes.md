# Nivel 3 · Componentes del backend

**Alcance actualizado:** Android, sobre la base `d4d68ba`; decisión [ADR-006](../decisiones/ADR-006-solo-android.md).

![Componentes del backend Java](../img/nivel3-componentes-nivora.png)

[SVG](../img/nivel3-componentes-nivora.svg) · [Fuente PlantUML](../diagramas/nivel3-componentes-nivora.puml)

La frontera contiene un backend Java/Spring Boot. Los componentes agrupan
responsabilidades del código; no son servicios desplegables independientes.
Las flechas representan colaboraciones de ejecución, no todas las
importaciones de Clean Architecture.

Las rutas siguientes parten de
`tecnologia/nivora-backend/src/main/java/pe/nivora/backend/`.

| Componente | Correspondencia con el código | Colaboración |
| --- | --- | --- |
| Entrada y seguridad | `*/presentacion`, `acceso/infraestructura/seguridad` | Recibir solicitudes y comprobar sesiones y permisos. |
| Acceso y suministros | `acceso/aplicacion`, contratos del módulo | Validar acceso, gestionar cuentas/sesiones y registrar accesos. |
| Consumo e historial | `lecturas/aplicacion`, `ConsumoPeriodo` | Consultar datos locales y calcular resultados. |
| Tarifas y proyección | `tarifas/aplicacion`, `tarifas/dominio` | Estimar y comparar costos con versiones tarifarias. |
| Recibos | `recibos/aplicacion` | Incorporar, supervisar y consultar recibos. |
| Alertas y bandeja | `notificaciones/aplicacion` | Generar avisos, gestionar preferencias y consultar la bandeja. |
| Recuperación y tareas | `RecuperarLecturasConCorte`, `SincronizarLecturas`, infraestructura programada | Recorrer fuentes y confirmar datos/progreso con reintentos. |
| Repositorios JDBC | Adaptadores `*Jdbc` en infraestructura | Implementar contratos de datos y transacciones. |
| Adaptadores externos | HTTP de agua e identidad; emisores FCM/Web Push | Transformar solicitudes/respuestas y conservar el significado de los contratos. |

La presentación llama casos de uso. Estos utilizan contratos y reglas del
núcleo. La composición Spring conecta repositorios, fuentes, reloj y casos.
Las tareas de sincronización y entrega se ejecutan en el mismo backend.

La implementación de consulta de consumo es `ConsultaLecturasPeriodoJdbc`;
la recuperación con corte usa `FuenteLecturasConCorteHttp` y
`RepositorioRecuperacionLecturasJdbc`. La base de datos propia conserva los
datos aceptados y los estados. Los fallos externos no sustituyen información
conservada por datos inventados.

- [Nivel 2](Nivel2-DiagramadeContenedores.md)
- [Nivel 4](Nivel4-DiagramadeCodigo.md)
- [Diseño interno](../03-diseño-de-software/diseño-interno/diseño-interno-de-modulos.md)
