# Validación del complemento en Jenkins Windows

Fecha: **5 de diciembre de 2026**, America/Lima. Trabajo:
**Nivora-verificacion**. Revisión verificada:
`26eb51045a5de6b1edfa96cb6be0287f6ed14aae`.

El responsable inició la ejecución desde Jenkins y compartió su resumen y las
últimas líneas de consola. Finalizó con **Finished: SUCCESS**. El orquestador
registró **APROBADO**, componente **Todo**, `solo_comprobar: false`, esquema 2
y ocho pasos aprobados con código 0.

| Componente | Pruebas aprobadas | Cobertura de líneas |
| --- | ---: | ---: |
| Empresa de Agua | 75 | 43,87 % — 519/1.183 |
| Backend de Nivora | 831 | 88,73 % — 4.417/4.978 |
| Flutter | 674 | 94,58 % — 4.191/4.431; 31 archivos |
| Total de pruebas | **1.580** | Medidas de cobertura separadas por componente. |

Las suites Java no registraron fallos, errores ni omitidas. Flutter completó
las dependencias con lockfile, el análisis y las pruebas con cobertura.
Las 674 pruebas se acreditan también con `All tests passed!` en la consola.

| Cobertura Java | Ramas | Instrucciones |
| --- | ---: | ---: |
| Empresa de Agua | 38,17 % — 184/482 | 44,17 % — 2.563/5.803 |
| Backend de Nivora | 78,57 % — 1.980/2.520 | 91,19 % — 29.200/32.021 |

La cobertura mide ejecución de código y no constituye una garantía de ausencia
de errores. No se ha acordado un umbral mínimo que cambie la aprobación de
estas suites. Los porcentajes Java y Dart no se suman ni se promedian.

## Intervalo y publicación de resultados

El resumen comienza a las **17:56:47.0316337 UTC** y finaliza a las
**18:06:44.9803636 UTC**: aproximadamente **9 min 57,949 s** del orquestador.
En Lima corresponde a **12:56:47–13:06:44** del 5 de diciembre. Este intervalo
no se presenta como la duración total de toda la construcción Jenkins.

La consola confirma publicación JUnit, archivo de artefactos y `SUCCESS`.
El Jenkinsfile de la revisión verificada archiva el resumen, LCOV y los
informes JaCoCo HTML/XML/CSV de ambos servicios. Los reportes completos quedan
en los artefactos de Jenkins, sujetos a su retención. Aquí se conservan el
resumen aportado y el fragmento de consola; los XML/CSV locales anteriores
mantienen su propia procedencia y no se atribuyen a esta ejecución Windows.

El mensaje `[Checks API] No suitable checks publisher found.` no impidió la
publicación observada ni el resultado `SUCCESS`. No se utiliza como evidencia
de publicación de checks en GitHub.

## Evidencias

- [Resumen aportado](evidencias/jenkins-26eb510-resumen.json).
- [Fragmento final de consola](evidencias/jenkins-26eb510-consola-extracto.txt).
- [Procedencia y huellas](evidencias/jenkins-26eb510-registro.json).

El JSON conserva los campos y valores compartidos, con sangría normalizada.
El fragmento de consola no contiene el encabezado ni toda la salida del trabajo;
por eso este registro identifica la revisión y el trabajo sin inventar otros
metadatos de ejecución.

## Seguimiento posterior: disparo por SCM

Esta ejecución manual confirma la ampliación y cargó el Jenkinsfile con
`pollSCM('H/5 * * * *')`. En este corte manual todavía faltaba observar una
construcción iniciada por SCM a partir de una publicación posterior.

La publicación de este registro fue el cambio documental utilizado para
comprobar ese seguimiento. Con Jenkins y el nodo activos, la detección SCM
inició la ejecución de `7776cbb`, cuyo resultado y resumen se conservan
en el registro de cierre enlazado abajo.

Las compilaciones Flutter opcionales quedaron desactivadas. Se conserva el
alcance previo de pruebas físicas, carga y usabilidad. La distribución y el
diseño final siguen en los bloques 5 y 6. La publicación de este registro
produjo `7776cbb`, cuya [ejecución automática](cierre-bloque4-7776cbb.md)
acreditó después el disparo SCM y SUCCESS. Con esa evidencia posterior queda
cerrada la ampliación del bloque 4.
