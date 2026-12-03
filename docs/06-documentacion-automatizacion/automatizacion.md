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
elegido. El JSON registra pasos, versión Git disponible, totales Surefire y LCOV.
La versión Git es el commit base; no acredita ausencia de modificaciones locales.

Antes de cada suite retira sus informes regenerables. Si Maven no produce XML
nuevo o Flutter no produce LCOV válido, no aprueba reutilizando archivos antiguos.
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

El [Jenkinsfile](../../Jenkinsfile) está preparado; su primera construcción real
en el equipo del responsable permanece pendiente de registrar.

1. Mantener la instalación existente de Jenkins, puerto 8080. Requiere los
   plugins **Pipeline**, **Git** y **JUnit** y sus componentes habituales.
2. Asignar la etiqueta `windows` al nodo Windows que ejecutará el trabajo.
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

El job evita ejecuciones simultáneas del mismo trabajo, limita la duración a
60 minutos y conserva diez construcciones. Esperar un nodo `windows` no equivale
a ejecutar o aprobar las pruebas.

Incluso ante fallos se publican los XML Java disponibles y se conservan resumen
y LCOV de esa construcción. La vista JUnit muestra pruebas Java; Flutter se
acredita con el paso, la consola y LCOV, sin inventar un JUnit Flutter. La ausencia
de informes tras un fallo no transforma el trabajo en correcto.

La primera construcción es manual. Después puede habilitarse seguimiento de SCM
si se desea verificar cambios nuevos. No hace falta otra prueba de carga ni
registrar un servicio de avisos externo para ejecutar este pipeline.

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

## Cierre del punto 4

Conservar la preparación real y una construcción Jenkins completa con commit,
estado, contadores Java, análisis/pruebas Flutter y cobertura. Mientras no se
ejecute, registrar **preparado, pendiente de comprobar**, no un `SUCCESS` ficticio.
Los builds opcionales se acreditan solo cuando se eligen y terminan; no son una
instalación de distribución. No se repiten los recorridos físicos de validación.

Referencias oficiales: [Pipeline declarativo](https://www.jenkins.io/doc/book/pipeline/syntax/),
[Jenkinsfile](https://www.jenkins.io/doc/book/pipeline/jenkinsfile/),
[PowerShell y códigos de salida](https://www.jenkins.io/doc/pipeline/steps/workflow-durable-task-step/)
y [archivo de resultados](https://www.jenkins.io/doc/pipeline/steps/core/).
