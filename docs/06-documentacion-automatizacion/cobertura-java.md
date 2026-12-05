# Cobertura Java: medición del complemento del bloque 4

Fecha: **5 de diciembre de 2026**, America/Lima. Código base: `b3a0df5`.
Se midieron los dos servicios Java con sus pruebas existentes y JaCoCo 0.8.16.
Ambos `clean verify` y las ejecuciones del orquestador terminaron **APROBADO**.

| Componente | Pruebas aprobadas | Líneas cubiertas/medidas | Cobertura de líneas | Ramas | Instrucciones |
| --- | ---: | ---: | ---: | ---: | ---: |
| nivora-backend | 831 | 4417/4978 | 88,73 % | 78,57 % | 91,19 % |
| empresa-agua | 75 | 519/1183 | 43,87 % | 38,17 % | 44,17 % |

Son **906 pruebas Java reales**, sin fallos, errores ni omitidas. Las 23
comprobaciones adicionales del orquestador usan herramientas falsas para
verificar su flujo y el rechazo de informes inválidos; no se suman a las
pruebas funcionales del producto. Flutter no se volvió a ejecutar en este
complemento: su cobertura anterior conserva su fecha y entorno.

## Cómo se obtiene y se publica

Los POM ejecutan `prepare-agent` antes de las pruebas y `report` en `verify`.
`target/site/jacoco/` contiene HTML, XML y CSV. El orquestador lee los contadores
**globales** de líneas, ramas e instrucciones del XML y los registra en
`cobertura_java` del resumen de esquema 2. El campo `clases` cuenta los elementos
de clase presentes en el XML, incluidos tipos sin instrucciones medibles.
No debe confundirse con el contador de clases ejecutables de JaCoCo.

Antes de Maven se retiran los informes previos y `jacoco.exec`. Un reporte
inexistente, malformado, sin clases/líneas o con contadores incoherentes impide
aprobar la verificación. El lector XML ignora la DTD y desactiva la resolución
externa. No se excluyen paquetes de producción para elevar la medida.
Se mantienen los filtros normales de código generado que aplica JaCoCo.

El Jenkinsfile archiva los reportes completos de ambos servicios, el resumen
y LCOV. En Jenkins se encuentran en **Artefactos**. Para abrir el HTML fuera
de Jenkins se descarga el directorio completo y se abre `index.html`.
Esta publicación no necesita un plugin adicional de cobertura.

## Procedencia y límites de la ejecución local

Se utilizó Linux, OpenJDK Debian **21.0.13.1**, Maven Wrapper **3.10.0**,
PowerShell **7.4.6** y JaCoCo **0.8.16**. El núcleo de producción y las suites
Java no se modificaron para estas mediciones.

La imagen conserva `jdk.compiler`, pero carece del lanzador `javac` y de
`ct.sym`. Se invocó el compilador real de ese módulo mediante un lanzador local,
y se fijaron `source=21` y `target=21`, dejando `maven.compiler.release` vacío
solo en el comando de verificación. Mockito **5.23.0** se inició como agente
explícito porque el entorno no admite su auto-attach. Maven utilizó las
dependencias preparadas en caché. Estos ajustes del entorno local no se
incluyen en los POM, el script de verificación o el Jenkinsfile entregados.

El Jenkins del responsable utiliza su JDK 21 completo y su comando habitual.
Su nueva ejecución debe registrar sus propios resultados. No se presenta esta
medición como una construcción Windows ni se exige que dos entornos produzcan
el mismo porcentaje. La cobertura depende del bytecode, compilador y ejecución.

## Evidencias conservadas

- [Registro consolidado y huellas](evidencias/cobertura-java-b3a0df5/registro.json).
- [Backend: resumen original del orquestador](evidencias/cobertura-java-b3a0df5/backend-resumen.json),
  [XML JaCoCo](evidencias/cobertura-java-b3a0df5/backend-jacoco.xml),
  [CSV](evidencias/cobertura-java-b3a0df5/backend-jacoco.csv) y
  [extracto de consola](evidencias/cobertura-java-b3a0df5/backend-consola-extracto.txt).
- [Empresa: resumen original del orquestador](evidencias/cobertura-java-b3a0df5/empresa-resumen.json),
  [XML JaCoCo](evidencias/cobertura-java-b3a0df5/empresa-jacoco.xml),
  [CSV](evidencias/cobertura-java-b3a0df5/empresa-jacoco.csv) y
  [extracto de consola](evidencias/cobertura-java-b3a0df5/empresa-consola-extracto.txt).

Los resúmenes conservan sus campos y valores; se normalizó su sangría.
Los fragmentos de consola no se presentan como registros completos.
La cobertura de líneas Java y la de líneas Dart son medidas distintas y
no se suman ni se promedian. No se impone un umbral de aprobación que no se
haya acordado; ejecutar código no acredita ausencia de errores.

La [validación posterior en Jenkins Windows](validacion-jenkins-26eb510.md)
aprobó la revisión `26eb510` con los mismos contadores Java y 674 pruebas
Flutter, 1.580 en total. El resumen Windows es una evidencia independiente;
los XML/CSV de este documento siguen asociados a la medición local original.
La [ejecución automática por SCM sobre `7776cbb`](cierre-bloque4-7776cbb.md)
completó después la verificación con SUCCESS: 4.416/4.978 líneas del backend,
88,71 %, y 94,58 % de Flutter. Conserva una línea cubierta menos que la
corrida manual; se registran ambas medidas sin atribuir una causa no comprobada.
Los tres compromisos del [bloque 4](complemento-bloque4.md) quedan completados.

Referencia: [JaCoCo para Maven](https://www.jacoco.org/jacoco/trunk/doc/maven.html).
