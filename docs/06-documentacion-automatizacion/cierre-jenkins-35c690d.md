# Cierre del punto 4: Jenkins en Windows

Fecha local: **3 de diciembre de 2026**, zona **America/Lima**.
Trabajo: **Nivora-verificacion**, ejecución **#1**.
Revisión verificada: `35c690d65f9a5853d9e893321545411445283517`.

El responsable ejecutó el pipeline en su equipo Windows. La consola finaliza
con **Finished: SUCCESS** y el orquestador registra **APROBADO**, componente
**Todo**, con `solo_comprobar: false`. Con esta evidencia queda cerrado el
punto 4, documentación y automatización, en el alcance técnico acordado.

## Resultados de esta ejecución

| Componente | Pruebas aprobadas | Evidencia |
| --- | ---: | --- |
| Empresa de Agua | 75 | Surefire resumido en JSON; 7 clases, sin fallos, errores ni omitidas. |
| Backend de Nivora | 831 | Surefire resumido en JSON; 47 clases, sin fallos, errores ni omitidas. |
| Flutter | 674 | Consola: `+674: All tests passed!`. |
| Total | **1.580** | 906 Java y 674 Flutter. |

Flutter completó dependencias con lockfile, análisis estático y pruebas con
cobertura. Los ocho pasos del resumen tienen código 0 y estado APROBADO.

| Cobertura de líneas Dart | Resultado |
| --- | ---: |
| Archivos incluidos en LCOV | 31 |
| Líneas incluidas | 4.431 |
| Líneas cubiertas | 4.191 |
| Líneas sin cubrir | 240 |
| Porcentaje | **94,58 %** |

La [revisión integrada anterior](../05-validacion-final/revision-796ce4e.md)
registró 4.189/4.431, 94,54 %, en su entorno. Se conserva ese resultado como
histórico. Este informe registra dos líneas cubiertas adicionales en Windows;
la diferencia no se atribuye a un cambio de código de producción. La cobertura
solo describe los archivos y líneas incluidos en el LCOV correspondiente.

## Tiempos y entorno

| Dato | Valor |
| --- | --- |
| Inicio UTC del orquestador | 2026-12-04T00:15:13.1350682Z |
| Fin UTC del orquestador | 2026-12-04T00:26:57.3299180Z |
| Inicio en Lima | 03/12/2026 19:15:13 |
| Fin en Lima | 03/12/2026 19:26:57 |
| Duración aproximada del orquestador | 11 min 44,195 s |
| Jenkins | 2.568.1; servicio Windows con cuenta LocalSystem. |
| Nodo | Integrado, etiqueta literal `windows`, un ejecutor. |
| Git | 2.52.0.windows.1 |
| Java y javac | Temurin 21.0.11; javac 21.0.11. |
| Flutter / Dart | Flutter 3.50.0 stable / Dart 3.14.0. |
| Flutter framework | ab2912035e |

El intervalo procede del resumen del orquestador, no de una medición de toda
la construcción Jenkins. La consola confirma la obtención del código,
comprobación de herramientas, verificación y publicación de resultados.
La configuración de rutas utilizada está en la [guía de automatización](automatizacion.md#configuración-del-nodo-del-responsable).

El trabajo obtiene el `Jenkinsfile` desde Git, rama `*/main`, y utiliza su
workspace de Jenkins, separado de `C:\Users\HP\Desktop\Nivora`. La primera
ejecución se lanzó manualmente. No se configuró seguimiento SCM o webhook
como condición del cierre.

## Evidencias conservadas

- [Resumen del orquestador](evidencias/jenkins-35c690d-resumen.json): JSON
  compartido por el responsable, conservando sus campos y valores. Se
  normalizó la sangría; no se afirma identidad de bytes con el archivo original.
- [Fragmento final de consola](evidencias/jenkins-35c690d-consola.txt): extracto
  compartido por el responsable, con 674 pruebas Flutter y `Finished: SUCCESS`.
  No representa la consola completa.
- [Registro consolidado](evidencias/jenkins-35c690d.json): procedencia,
  resultados, alcance y huellas de las dos copias anteriores.
- [Preparación anterior](evidencias/preparacion-3fc398f.json): controles con
  herramientas falsas y preparación Windows, anteriores a este cierre.

La consola registra publicación JUnit y archivo de artefactos. JUnit informa
las pruebas Java; las pruebas Flutter se acreditan con su consola y paso
aprobado. Jenkins conserva los informes Java, el resumen y el LCOV según la
retención configurada de diez construcciones. El LCOV completo de esta
ejecución permanece como artefacto de Jenkins; aquí se conservan sus contadores
desde el JSON aportado, sin sustituirlo por un LCOV de otro corte.

El aviso `[Checks API] No suitable checks publisher found.` aparece durante
la publicación; esta ejecución completó el archivo de artefactos y terminó
con SUCCESS. No se usa el aviso como evidencia de publicación de checks en GitHub.

## Alcance del cierre y secuencia siguiente

La verificación técnica pasó con las pruebas controladas de los tres
componentes. No requirió iniciar los servicios de aplicación ni cargar datos
en MySQL. Las compilaciones Flutter opcionales quedaron desactivadas; Maven
sí realizó `clean verify` de los dos proyectos Java.

Se conservan las pruebas físicas de notificaciones y administración ya
documentadas; esta ejecución no las repitió. Tampoco realizó otra carga de
5.000 usuarios, evaluación con cinco participantes, distribución, firma,
instaladores o rediseño visual.

El punto siguiente es **5. Distribución**. **6. Diseño final** sigue separado:
allí se aplicarán el logo y el icono definitivos y se revisará la presentación
general. Guardar este cierre en Git registra el resultado obtenido; no exige
repetir la ejecución #1 por tratarse de una actualización documental.
