# Nivel 4 · Código del módulo de lecturas

**Alcance actualizado:** Android, sobre la base `d4d68ba`; decisión [ADR-006](../decisiones/ADR-006-solo-android.md).

Se detalla la recuperación con corte y la consulta del consumo actual. Todos
los tipos nombrados existen en el backend Java. Se seleccionan miembros
relevantes; no es el inventario de todas las clases del sistema.

## Recuperación: clases y contratos

![Clases de recuperación](../img/nivel4-clases-nivora.png)

[SVG](../img/nivel4-clases-nivora.svg) · [Fuente PlantUML](../diagramas/nivel4-clases-nivora.puml)

| Tipo | Capa y responsabilidad |
| --- | --- |
| `RecuperarLecturasConCorte` | Aplicación; obtiene contexto, recorre páginas y coordina su confirmación. |
| `FuenteLecturasConCorte` | Contrato del dominio para contexto y páginas. |
| `FuenteLecturasConCorteHttp` | Infraestructura; implementa la comunicación con la fuente. |
| `RepositorioRecuperacionLecturas` | Contrato para progreso, contexto, confirmación y fallos. |
| `RepositorioRecuperacionLecturasJdbc` | Infraestructura; confirma el lote y avance transaccionalmente. |
| `ContextoLecturas`, `LoteLecturas`, `ProgresoRecuperacion` | Tipos de dominio con datos de la operación. |
| `Lectura`, `LecturaAcumulada`, `LecturaIntervalo` | Interfaz sellada y sus dos implementaciones. |

Las realizaciones se representan con triángulo hueco y trazo discontinuo.
Las dependencias de uso no añaden cardinalidades de entidades que este
esquema de colaboradores no necesita. El lote conserva cero o más lecturas
mediante una copia de su lista; se representa como asociación, sin atribuirle
un ciclo de vida de composición que el código no impone.

## Secuencia de recuperación

![Recuperación con corte](../img/nivel4-secuencia-nivora.png)

[SVG](../img/nivel4-secuencia-nivora.svg) · [Fuente PlantUML](../diagramas/nivel4-secuencia-nivora.puml)

1. El caso consulta el progreso. Si está bloqueado, devuelve el resultado sin
   recorrer páginas; si estaba completo, reinicia el recorrido conservando datos.
2. Si falta contexto, obtiene el corte/inventario y lo valida. Lo persiste
   antes de empezar las páginas.
3. Consulta una página con el cursor, límite y contexto conservados.
4. `confirmar()` incorpora lecturas, incidencias y avance en una transacción.
5. Repite hasta alcanzar el límite de páginas, completar el recorrido o quedar
   bloqueado. Devuelve los contadores y el progreso.
6. Un fallo de fuente se registra y propaga; una ausencia confirmada registra
   el estado correspondiente. Los datos aceptados previamente se conservan.

Las llamadas HTTP están fuera de la transacción de escritura. La secuencia
resume el flujo principal y las alternativas indicadas; no representa un
callback JavaScript ni el estado global del prototipo.

## Consulta de consumo actual

![Consulta del consumo actual](../img/secuencia-consultar-panel-nivora.png)

[Fuente PlantUML](../diagramas/secuencia-consultar-panel-nivora.puml)

Después de autenticar la sesión, `ConsumoActualController.actual()` invoca
`ConsultarConsumoActual.ejecutar()`. El calendario y `Clock` fijan el periodo.
`ConsultaLecturasPeriodoJdbc` obtiene las lecturas locales mediante su contrato.
`ConsumoPeriodo.calcular()` determina litros, cobertura y motivo. La API
adapta el resultado a JSON con `Cache-Control: no-store`.

Este flujo no consulta la Empresa de Agua. Si falta el suministro local o la
persistencia no está disponible, el controlador traduce las excepciones
previstas a una respuesta de error.

## Código y pruebas

- [RecuperarLecturasConCorte](../../tecnologia/nivora-backend/src/main/java/pe/nivora/backend/lecturas/aplicacion/RecuperarLecturasConCorte.java)
- [Contrato de recuperación](../../tecnologia/nivora-backend/src/main/java/pe/nivora/backend/lecturas/dominio/contratos/RepositorioRecuperacionLecturas.java)
- [Consulta actual](../../tecnologia/nivora-backend/src/main/java/pe/nivora/backend/lecturas/aplicacion/ConsultarConsumoActual.java)
- [Pruebas de lecturas](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/lecturas/)

`RecuperacionConCorteTests`, `RepositorioRecuperacionLecturasJdbcTests`,
`ConsumoPeriodoTests`, `ConsumoIntervalosTests` y `AccesoConsultaIntegradoTests`
comprueban fronteras diferentes de estos flujos.
