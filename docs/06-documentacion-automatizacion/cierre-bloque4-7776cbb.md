# Cierre del bloque 4: documentación y automatización

Fecha: **5 de diciembre de 2026**, America/Lima. Trabajo:
**Nivora-verificacion**. Revisión verificada:
`7776cbb6923fbb0909b20e488098dba9ddf663eb`.

La publicación del registro documental activó Jenkins mediante seguimiento SCM.
El responsable compartió el encabezado **«Ejecutado porque se detectaron cambios
en el repositorio»**, el final **Finished: SUCCESS** y el resumen de esa revisión.
El orquestador terminó **APROBADO**, componente **Todo**, esquema 2,
`solo_comprobar: false` y ocho pasos aprobados con código 0.

## Tres compromisos comprobados

| Compromiso | Resultado y evidencia |
| --- | --- |
| Documentación y diagramas del stack vigente | Arquitectura, diseño, C4 y fuentes de diagramas actualizados a Java/Spring Boot/MySQL/Flutter en `26eb510`. |
| Pruebas automáticas al publicar cambios | La publicación de `7776cbb` originó una ejecución por SCM que verificó esa misma revisión y terminó SUCCESS. |
| Cobertura del backend Java y publicación | JaCoCo generó la medida Java; el resumen registra el backend y Empresa. La consola acredita publicación JUnit y archivo de artefactos. |

**El bloque 4 queda cerrado en este alcance.** Jenkins comprueba cambios con
`pollSCM('H/5 * * * *')` mientras el controlador y el nodo Windows están activos.
Los cambios publicados entre comprobaciones pueden agruparse en una ejecución
sobre la última revisión detectada. Se mantiene la retención de diez construcciones.

## Resultado de la ejecución automática

| Componente | Verificación | Cobertura de líneas |
| --- | --- | ---: |
| Empresa de Agua | 75 pruebas; sin fallos, errores ni omitidas. | 43,87 % — 519/1.183 |
| Backend de Nivora | 831 pruebas; sin fallos, errores ni omitidas. | 88,71 % — 4.416/4.978 |
| Flutter | Dependencias con lockfile, análisis y pruebas con cobertura aprobados. | 94,58 % — 4.191/4.431; 31 archivos |

El resumen acredita **906 pruebas Java**. Los fragmentos aportados de esta
construcción automática no contienen el contador de casos Flutter; se conserva
la aprobación de su suite sin inventar ese contador. Las **674 pruebas Flutter**
y las **1.580 totales** corresponden a la
[ejecución manual anterior sobre `26eb510`](validacion-jenkins-26eb510.md),
donde sí se compartió la línea `+674: All tests passed!`.

| Cobertura Java | Ramas | Instrucciones |
| --- | ---: | ---: |
| Empresa de Agua | 38,17 % — 184/482 | 44,17 % — 2.563/5.803 |
| Backend de Nivora | 78,57 % — 1.980/2.520 | 91,19 % — 29.199/32.021 |

## Comparación con la ejecución manual

| Dato del backend | Manual: `26eb510` | Automática: `7776cbb` |
| --- | ---: | ---: |
| Líneas cubiertas/medidas | 4.417/4.978 | 4.416/4.978 |
| Cobertura de líneas | 88,73 % | 88,71 % |
| Instrucciones cubiertas | 29.200 | 29.199 |
| Pruebas Java aprobadas del backend | 831 | 831 |

Se conservan ambas medidas con su ejecución. El resumen automático registra una
línea y una instrucción cubiertas menos; los fragmentos disponibles no permiten
identificar la línea ni establecer la causa. Los porcentajes Java y Dart no se
suman ni se promedian. La aprobación de las suites no exige un umbral de cobertura
que no se haya acordado ni acredita ausencia de errores.

## Intervalo y evidencias

El orquestador se ejecutó de **18:20:27.5288872 UTC** a
**18:29:01.3341525 UTC**, aproximadamente **8 min 33,805 s**.
En Lima: **13:20:27–13:29:01** del 5 de diciembre. Es el intervalo del
orquestador, no una medición de toda la construcción Jenkins.

- [Resumen de la ejecución automática](evidencias/jenkins-scm-7776cbb-resumen.json).
- [Encabezado con la causa SCM](evidencias/jenkins-scm-7776cbb-inicio-extracto.txt).
- [Final con SUCCESS y archivo de resultados](evidencias/jenkins-scm-7776cbb-fin-extracto.txt).
- [Procedencia y huellas de los archivos](evidencias/jenkins-scm-7776cbb-registro.json).

Son transcripciones normalizadas de los datos aportados, no copias verificadas
byte a byte de los archivos Windows. Se conservan fragmentos de consola, no la
salida completa. Los informes completos JaCoCo y LCOV quedan en los artefactos
de Jenkins según la retención configurada. Los XML/CSV locales anteriores
mantienen su propia procedencia y no se atribuyen a esta ejecución.

La consola final registra el aviso de Checks API, continúa con el archivo de
artefactos y termina en SUCCESS. No se interpreta ese aviso como una publicación
de checks en GitHub.

## Continuación

El siguiente bloque es **5. Distribución**. **6. Diseño final** conserva logo,
icono definitivo y presentación general. Este cierre no representa nuevos
instaladores, firma, otra carga de usuarios, otra prueba física de avisos ni una
evaluación nueva de usabilidad.

Publicar este registro documental también será detectado por el seguimiento SCM
si Jenkins está activo. La comprobación del disparo y de su resultado completo
ya queda acreditada en `7776cbb`; no se abre una cadena de nuevas validaciones
manuales por actualizar únicamente el registro del cierre.
