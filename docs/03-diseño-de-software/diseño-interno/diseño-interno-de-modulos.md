# Diseño interno de los módulos

**Alcance actualizado:** Android, sobre la base `d4d68ba`; decisión [ADR-006](../decisiones/ADR-006-solo-android.md).

El código de producción se encuentra en `tecnologia/nivora-backend/`,
`tecnologia/empresa-agua/` y `tecnologia/nivora-frontend/`. Los archivos del
boilerplate son antecedentes y no describen la implementación vigente.

## Organización del backend Java

La raíz de paquetes es `pe.nivora.backend`. Acceso, lecturas, tarifas,
notificaciones, recibos y periodos separan dominio, aplicación, presentación
e infraestructura. Integración y compartido reúnen apoyos comunes.

![Paquetes y dependencias](../../img/paquetes-lecturas-nivora.png)

| Capa | Ejemplos reales | Dependencias |
| --- | --- | --- |
| Dominio | `CodigoSuministro`, `Lectura`, `ConsumoPeriodo`, `VersionTarifaria` | Java y tipos/contratos del núcleo. |
| Aplicación | `ConsultarConsumoActual`, `RecuperarLecturasConCorte`, `ConsultarCostosConsumo`, `DespacharFcm` | Dominio, contratos y colaboradores inyectados. |
| Infraestructura | `ConsultaLecturasPeriodoJdbc`, `RepositorioRecuperacionLecturasJdbc`, `FuenteLecturasConCorteHttp` | Contratos y mecanismos JDBC/HTTP/Spring. |
| Presentación | `ConsumoActualController`, `SupervisionLecturasController` | Casos de uso y mecanismos REST/seguridad. |

Las clases de configuración conectan implementaciones concretas. Las tareas
programadas llaman casos de uso; no trasladan los cálculos a Flutter.

## Lecturas y recuperación

`Lectura` es una interfaz sellada. `LecturaAcumulada` y `LecturaIntervalo`
son sus implementaciones. `ConsumoPeriodo` calcula el consumo y expresa
`SIN_DATOS`, `PARCIAL`, `COMPLETO` o `INCOMPATIBLE`, con su motivo.

`RecuperarLecturasConCorte` obtiene el contexto de la fuente y recorre páginas
hasta el límite configurado. `RepositorioRecuperacionLecturas.confirmar()`
incorpora lecturas, incidencias y avance dentro de una transacción. El acceso
HTTP sucede fuera de la escritura transaccional.

Un duplicado idéntico no incrementa el consumo. Un conflicto o una lectura
inválida no sustituye una medición aceptada. El estado y el progreso quedan
persistidos para supervisar fallos y continuar la recuperación.

![Clases de recuperación](../../img/clases-lecturas-nivora.png)

[Fuente PlantUML](../../diagramas/clases-lecturas-nivora.puml)

## Consulta de consumo

`ConsumoActualController` obtiene el suministro de la sesión. El caso
`ConsultarConsumoActual` usa `ConsultaLecturasPeriodo`, el calendario mensual
y un `Clock` inyectado. El adaptador JDBC consulta la información local.
`ConsumoPeriodo.calcular()` produce el resultado con cobertura del periodo.

![Secuencia de consulta](../../img/secuencia-consultar-panel-nivora.png)

El nombre del archivo de imagen se conserva para mantener los enlaces; la
secuencia corresponde al endpoint real de consumo actual, no a una clase
Java llamada `ConsultarPanel`.

## Otros módulos

| Módulo | Casos o tipos existentes | Responsabilidad |
| --- | --- | --- |
| Acceso | Sesiones de consulta y administrativas; `CodigoSuministro`, `Dni` | Validación, cuentas, permisos y registro de accesos. |
| Tarifas | `ConsultarCostosConsumo`, `ConsultarProyeccionMensual`, `ConsultarComparacionCostos` | Cálculos centralizados con tarifas y periodos identificados. |
| Recibos | `IncorporarRecibos`, `SincronizarRecibos`, `ConsultarRecibos` | Conservar y mostrar recibos proporcionados por la empresa. |
| Notificaciones | `EvaluarAlertaConsumo`, `GenerarAvisosRecibo`, `DespacharFcm`, `DespacharWebPush` | Generación, preferencias, bandeja, receptores y entrega con reintentos. |
| Integración/periodos | `ConsultarIncidenciasIntegracion`, `GestionarPeriodosMensuales` | Supervisión y configuración del calendario. |

## Fronteras de datos y pruebas

MySQL conserva el estado de producción. Las pruebas usan H2, servidores HTTP
controlados y emisores de prueba según el caso. La API pública se mantiene en
[OpenAPI](../../../tecnologia/nivora-backend/documentacion/openapi.json).
La aplicación usa sesiones Bearer opacas; no se documentan cookies del
prototipo como si fueran el mecanismo vigente.

`DependenciasArquitecturaTests` controla importaciones. Las pruebas de dominio,
repositorios, contratos y API cubren fronteras distintas. JaCoCo informa
cobertura de líneas, ramas e instrucciones Java; LCOV mantiene la medida Dart
separada. Los resultados se registran por ejecución y no se suman sus porcentajes.

- [Patrones](patrones-de-diseño.md)
- [Principios](principios-de-diseño.md)
- [C4, nivel 4](../../04-modelo-c4/Nivel4-DiagramadeCodigo.md)
- [Automatización](../../06-documentacion-automatizacion/automatizacion.md)
