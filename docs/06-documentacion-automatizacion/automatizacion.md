# Verificación local y Jenkins

Reúne las comprobaciones técnicas de Empresa, backend y Flutter, con los wrappers
y lockfile actuales. No inicia servicios, carga bases, cambia datos, envía avisos
ni publica versiones. El [workflow manual de carga](../../.github/workflows/nivora-carga.yml)
se conserva por separado; aquí no se repite la carga de 5.000 usuarios.

## Primer control breve

Desde cualquier CMD, en una sola línea:

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -File "C:\Users\HP\Desktop\Nivora\tecnologia\herramientas\VerificarProyecto.ps1" -SoloComprobar
```

No requiere MySQL, Empresa, backend o Jenkins activos. Comprueba herramientas y
archivos y muestra las versiones para revisar JDK 21 y Flutter/Dart 3.14. Su
estado `PREPARACION_COMPROBADA` no acredita pruebas: no ejecuta Maven, descarga,
análisis, suites o compilaciones.

El resumen se guarda en `tecnologia/resultados/verificacion/resumen.json`,
ignorado por Git. No copiarlo por encima de las evidencias históricas ni cambiar
sus contadores para conservar una cifra anterior.

## Verificación completa

Desde la raíz del repositorio:

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -File tecnologia\herramientas\VerificarProyecto.ps1
```

| Orden | Comprobación |
| --- | --- |
| 1 | Git, Java/javac, wrappers, Flutter y lockfile. |
| 2 | Empresa: `mvnw.cmd -B -ntp clean verify`. |
| 3 | Backend: `mvnw.cmd -B -ntp clean verify`. |
| 4 | Flutter: `pub get --enforce-lockfile`. |
| 5 | Flutter: `analyze --no-pub`. |
| 6 | Flutter: `test --no-pub --coverage`. |
| 7 | Solo si se solicita: APK y/o bundle Windows debug. |

Ejecución consecutiva para reducir memoria. Ante un comando fallido se detiene,
conserva su código y sale con código 1. `APROBADO` requiere completar todo lo
elegido. El JSON (esquema 2) registra pasos, versión Git disponible, totales Surefire,
`cobertura_java` de JaCoCo y `cobertura_dart` de LCOV.
La versión Git es el commit base; no acredita ausencia de modificaciones locales.

Antes de cada suite retira sus informes regenerables. Si Maven no produce XML
nuevo, falta JaCoCo o Flutter no produce LCOV válido, no aprueba reutilizando
archivos antiguos. También retira `target/site/jacoco` y `target/jacoco.exec`
antes de cada verificación Java. JaCoCo produce HTML, XML y CSV durante
`verify`; no se excluyen paquetes de producción para elevar el porcentaje.
No actualiza dependencias ni omite pruebas automáticamente. La cobertura mide
solo las líneas y archivos incluidos en LCOV.

| Opción | Efecto |
| --- | --- |
| `-Componente Empresa` | Preparación Java y pruebas de Empresa. |
| `-Componente Backend` | Preparación Java y pruebas del backend. |
| `-Componente Frontend` | Preparación Flutter, análisis y pruebas. |
| `-GenerarApk` | Añade `flutter build apk --debug --no-pub`. |
| `-GenerarWindows` | Añade `flutter build windows --debug --no-pub`; requiere Windows/C++. |
| `-SoloComprobar` | Preparación sin suites ni compilaciones. |

La compilación requiere selección `Todo` o `Frontend`. Con `-SoloComprobar` no
se compila aunque se elijan esas opciones. Los JAR quedan en `target` y Flutter
conserva sus carpetas habituales. Firma e instaladores son del bloque posterior.

## Jenkins en Windows

El [Jenkinsfile](../../Jenkinsfile) se comprobó en el equipo del responsable:
**Nivora-verificacion #1**, revisión `35c690d`, terminó con **SUCCESS** el
3 de diciembre de 2026. El [registro de cierre](cierre-jenkins-35c690d.md)
conserva los resultados y su alcance. La configuración utilizada fue:

1. Mantener la instalación existente de Jenkins, puerto 8080. Requiere los
   plugins **Pipeline**, **Git** y **JUnit** y sus componentes habituales.
2. Asignar la etiqueta `windows` al nodo Windows que ejecutará el trabajo.
   En el equipo del responsable se configuró un ejecutor.
   Debe estar activo y tener ejecutor disponible. Su usuario necesita Git,
   JDK 21 y Flutter en PATH; para builds opcionales, Android SDK y/o Visual
   Studio C++. Windows PowerShell 5.1 basta.
3. Crear un trabajo **Pipeline**, por ejemplo `Nivora-verificacion`.
4. Elegir **Pipeline script from SCM**, SCM **Git**, repositorio
   `https://github.com/SebastianCH27/Nivora.git`, rama `*/main` y **Script Path**
   `Jenkinsfile`. El responsable debe guardar el archivo en esa rama antes
   de esta primera construcción.
5. Conservar el workspace que asigna Jenkins. No configurarlo sobre
   `C:\Users\HP\Desktop\Nivora`: el pipeline limpia informes de su propio
   workspace para no publicar resultados viejos.
6. Guardar y ejecutar la primera construcción con `GENERAR_APK` y
   `GENERAR_WINDOWS` desactivados. Revisar **Obtener código**, **Comprobar
   herramientas**, **Verificar proyecto**, consola y estado final.

Usa el mismo script que la CMD. Los booleanos se leen como variables de proceso;
no interpola texto libre dentro de comandos. Las pruebas controladas no necesitan
contraseñas MySQL, token de identidad ni secretos FCM/WNS; no registrarlos en
este trabajo. El usuario/PATH de Jenkins puede diferir del de la CMD personal.

### Configuración del nodo del responsable

Jenkins 2.568.1 se ejecutó como servicio Windows con cuenta LocalSystem.
En las propiedades del nodo se configuraron estas variables con las rutas
existentes del equipo, sin comillas en sus valores:

| Nombre | Valor utilizado |
| --- | --- |
| `JAVA_HOME` | `C:\Program Files\Eclipse Adoptium\jdk-21.0.11.10-hotspot` |
| `PATH+NIVORA` | `C:\Program Files\Git\cmd;C:\Program Files\Eclipse Adoptium\jdk-21.0.11.10-hotspot\bin;C:\Users\HP\develop\flutter\bin` |
| `GIT_CONFIG_COUNT` | `1` |
| `GIT_CONFIG_KEY_0` | `safe.directory` |
| `GIT_CONFIG_VALUE_0` | `C:/Users/HP/develop/flutter` |

`PATH+NIVORA` añade las rutas al PATH heredado. La excepción Git se limita
al SDK Flutter compartido con el servicio. En otro equipo se ajustan las
rutas a su instalación real. La etiqueta se introduce literalmente como
`windows`, aunque la traducción del navegador pueda mostrar «ventanas».

Para ejecutar este trabajo basta Jenkins activo y acceso a las dependencias
de construcción. No se necesitan los servicios de MySQL, Empresa o backend.
El primer lanzamiento se hizo desde **Construir ahora** y su progreso se
revisó en **#1 → Salida de consola**.


El job evita ejecuciones simultáneas del mismo trabajo, limita la duración a
60 minutos y conserva diez construcciones. Esperar un nodo `windows` no equivale
a ejecutar o aprobar las pruebas.

Incluso ante fallos se publican los XML Java disponibles y se conservan resumen
y LCOV de esa construcción, junto con los informes JaCoCo HTML/XML/CSV
de ambos servicios Java. Están en **Artefactos**; para ver HTML localmente
descargar el directorio completo y abrir `index.html`. No requiere instalar
un publicador HTML ni un plugin de cobertura de Jenkins. La vista JUnit muestra pruebas Java; Flutter se
acredita con el paso, la consola y LCOV, sin inventar un JUnit Flutter. La ausencia
de informes tras un fallo no transforma el trabajo en correcto.

### Seguimiento automático de cambios en main

El Jenkinsfile añade `triggers { pollSCM('H/5 * * * *') }`. Tras publicar
esta entrega, ejecutar una vez **Construir ahora** para que el trabajo cargue
el Jenkinsfile y registre el seguimiento. Mantener las opciones de APK y Windows
desactivadas en esta comprobación. En el equipo del responsable esta carga
ya se realizó: la [ejecución sobre `26eb510`](validacion-jenkins-26eb510.md)
terminó SUCCESS con esquema 2, cobertura Java/Dart y 1.580 pruebas.
La [comprobación del disparo por SCM](cierre-bloque4-7776cbb.md) también se
completó: Jenkins detectó `7776cbb` y terminó SUCCESS sobre esa revisión.

Jenkins comprueba cambios de `main` aproximadamente cada cinco minutos y lanza
la verificación cuando detecta una revisión nueva. Requiere Jenkins y su nodo
Windows activos, conectividad y un ejecutor disponible. No expone el Jenkins
local a Internet ni requiere un webhook entrante. Si se publican varios commits
entre dos comprobaciones, se construye la última revisión detectada; no se
promete una construcción distinta por cada push.

Revisar **Configuración → Disparadores de ejecución → Consultar SCM** y su
expresión `H/5 * * * *`. Para acreditar el disparo automático, publicar el
siguiente cambio real y comprobar que la nueva ejecución indique cambios SCM
como causa, además de `SUCCESS` y la revisión correspondiente. La ejecución
manual que registra el trigger no acredita por sí sola ese disparo.

No hace falta otra prueba de carga ni registrar un servicio de avisos externo
para verificar este pipeline. El Jenkins #1 histórico se inició manualmente;
no se utiliza como evidencia del seguimiento ni de JaCoCo.

## Pruebas del orquestador

Desde la raíz:

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -File tecnologia\herramientas\pruebas\VerificarProyecto.Tests.ps1
```

Crean un proyecto temporal con rutas que contienen espacios y herramientas
falsas. Comprueban selección, corte ante fallos, códigos nativos, preparación
sin suites e informes antiguos/inválidos. No compilan Nivora ni usan proveedores.
Linux incluye el rechazo de build Windows: por eso su total de casos difiere
del ejecutado en Windows.

## Cierre inicial del punto 4 (histórico)

La construcción real #1 aprobó los dos `clean verify` Java, las dependencias
Flutter con lockfile, el análisis y las pruebas con cobertura. Resultado:
**75 Empresa + 831 backend + 674 Flutter = 1.580 pruebas**, cobertura Dart
**94,58 %** (4.191/4.431), estado del orquestador **APROBADO** y Jenkins
**SUCCESS**. Queda cerrado el punto 4 con el
[informe de ejecución](cierre-jenkins-35c690d.md),
[resumen aportado](evidencias/jenkins-35c690d-resumen.json) y
[fragmento final de consola](evidencias/jenkins-35c690d-consola.txt).

El resumen y LCOV completos quedan como artefactos de esa construcción en
Jenkins, sujetos a la retención configurada. La copia JSON de este repositorio
conserva los valores aportados con formato normalizado; la consola guardada
es un extracto. Las cifras anteriores permanecen como evidencia histórica.

Los builds Flutter opcionales estaban desactivados. La distribución, firma
y los instaladores corresponden al **punto 5**. El logo y el icono definitivos
y la presentación general corresponden al **punto 6, diseño final**.
No se repiten recorridos físicos para registrar este cierre documental.

Referencias oficiales: [Pipeline declarativo](https://www.jenkins.io/doc/book/pipeline/syntax/),
[Jenkinsfile](https://www.jenkins.io/doc/book/pipeline/jenkinsfile/),
[PowerShell y códigos de salida](https://www.jenkins.io/doc/pipeline/steps/workflow-durable-task-step/)
y [archivo de resultados](https://www.jenkins.io/doc/pipeline/steps/core/).

## Ampliación del 5 de diciembre

Los [tres pendientes adicionales](complemento-bloque4.md) actualizan arquitectura
y diagramas y añaden seguimiento SCM y cobertura Java. La procedencia de la
medición local está en [cobertura Java](cobertura-java.md). Las cifras del
Jenkins #1 permanecen asociadas a esa ejecución; no se les atribuye JaCoCo.

Referencia técnica: [JaCoCo para Maven](https://www.jacoco.org/jacoco/trunk/doc/maven.html).

## Cierre de la ampliación

El [registro de cierre sobre `7776cbb`](cierre-bloque4-7776cbb.md) acredita el
arranque por SCM, ocho pasos aprobados, cobertura y publicación de resultados.
La cobertura de líneas del backend en esa ejecución fue 88,71 %, frente al
88,73 % de la ejecución manual anterior. El bloque 4 queda cerrado.
