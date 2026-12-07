# Patrones de diseño presentes en Nivora

**Alcance actualizado:** Android, sobre la base `d4d68ba`; decisión [ADR-006](../decisiones/ADR-006-solo-android.md).

Se describen mecanismos observables en el código Java. La estructura general
es un monolito modular organizado con Clean Architecture; estas dos decisiones
no se confunden con patrones de objetos.

| Patrón o mecanismo | Correspondencia real | Utilidad |
| --- | --- | --- |
| Adapter | `FuenteLecturasConCorteHttp` implementa `FuenteLecturasConCorte`; `FuenteIdentidadApisPeru` implementa `FuenteIdentidad`. | Transformar protocolos, formatos y errores externos en operaciones del núcleo. |
| Repository | `RepositorioLecturas`, `RepositorioRecuperacionLecturas`, `RepositorioTarifas` y sus adaptadores JDBC. | Expresar operaciones de persistencia específicas sin SQL en los casos de uso. |
| Inyección por constructor | `ConsultarConsumoActual` recibe consulta, periodos y reloj. | Seleccionar colaboradores y sustituirlos por dobles en pruebas. Es un mecanismo de composición. |
| Separación entre consulta y actualización | Consultas locales y tareas de sincronización independientes. | Responder con datos conservados sin exigir otra llamada al proveedor. No se afirma un CQRS completo. |
| Reintento controlado | `ReintentoExponencial` y estados/reservas persistidos de sincronización y entrega. | Programar nuevos intentos conservando datos, límites y trazabilidad. |

`ConsumoActualConfiguracion` muestra la composición con métodos `@Bean`.
La aplicación depende de contratos; Spring selecciona las implementaciones
en infraestructura. No se requiere herencia entre casos de uso.

La notificación se conserva y despacha mediante repositorios y tareas. No se
atribuye Observer ni un bus de eventos a una colaboración que el código
implementa con llamadas explícitas y colas persistidas.

Las clases de recuperación confirman lotes y progreso transaccionalmente.
Un reintento no debe duplicar lecturas ni generar otra vez el mismo aviso.
La sustitución de un adaptador exige conservar errores, resultados, límites
y condiciones del contrato, además de su firma Java.

- [Código de recuperación](../../../tecnologia/nivora-backend/src/main/java/pe/nivora/backend/lecturas/aplicacion/RecuperarLecturasConCorte.java)
- [Contrato de repositorio](../../../tecnologia/nivora-backend/src/main/java/pe/nivora/backend/lecturas/dominio/contratos/RepositorioRecuperacionLecturas.java)
- [Principios de diseño](principios-de-diseño.md)
