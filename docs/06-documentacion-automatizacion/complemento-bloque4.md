# Complemento del bloque 4: tres compromisos completados

Fecha: **5 de diciembre de 2026**, America/Lima. Base: `b3a0df5`.

El Jenkins #1 sobre `35c690d` comprobó las suites y la cobertura Dart.
El presente complemento desarrolla los tres puntos adicionales acordados.
La evidencia original se conserva sin atribuirle seguimiento SCM ni JaCoCo.
La [validación Windows sobre `26eb510`](validacion-jenkins-26eb510.md) ya aprobó
la ampliación con 1.580 pruebas. La
[ejecución automática sobre `7776cbb`](cierre-bloque4-7776cbb.md) confirmó después
el disparo SCM y terminó SUCCESS. Los tres compromisos quedan completados.

| Compromiso | Implementación | Comprobación de cierre |
| --- | --- | --- |
| Documentación y diagramas del stack vigente | Arquitectura, diseño interno, C4 y correspondencia de ADR actualizados a Java/Spring Boot/MySQL/Flutter. Diez fuentes PlantUML y sus PNG/SVG. | Revisión contra las rutas y tipos existentes; renderizado y revisión de imágenes/enlaces. |
| Pruebas automáticas al publicar cambios | `pollSCM('H/5 * * * *')` en el Jenkinsfile existente. | Jenkins cargó el Jenkinsfile sobre `26eb510`; la publicación de `7776cbb` causó una ejecución por SCM que terminó SUCCESS. |
| Cobertura del backend Java | JaCoCo en ambos POM, resumen PowerShell y archivo de informes en Jenkins. | Medición local y manual Windows: backend 88,73 %. Ejecución automática Windows: 88,71 %. Cada medida conserva su revisión; la consola acredita publicación y archivo de resultados. |

## Aplicar la entrega

El paquete se preparó sobre `b3a0df55e46a988a59bcdb9496adfcd149746c51`.
No incluye el repositorio completo ni reemplaza bases de datos o configuración
local. Antes de copiar, revisar en la raíz del repositorio:

```cmd
git status --short
git log -1 --oneline
```

Si hay cambios locales en los archivos afectados o la revisión base es otra,
compararlos con el manifiesto del ZIP antes de sobrescribir. La carpeta
`Nivora` del paquete contiene únicamente archivos nuevos/modificados. Copiar
su contenido a `C:\Users\HP\Desktop\Nivora`, combinando `docs` y `tecnologia`,
y reemplazando los archivos correspondientes. Copiar también `Jenkinsfile`
y `README.md`. No borrar las carpetas existentes.

Para revisar los cambios:

```cmd
git diff --check
git diff --stat
```

La nueva medición Java se puede ejecutar sin MySQL ni servicios de negocio:

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -File tecnologia\herramientas\VerificarProyecto.ps1 -Componente Backend
```

El procedimiento de Jenkins ejecuta también Empresa y Flutter. Para utilizar
solo ese procedimiento basta publicar los cambios y lanzar la construcción
inicial de esta ampliación, sin repetir primero todas las suites en la CMD.

## Publicar y cargar el Jenkinsfile

Desde la raíz y con los cambios revisados:

```cmd
git add README.md Jenkinsfile docs tecnologia/empresa-agua/pom.xml tecnologia/nivora-backend/pom.xml tecnologia/herramientas/VerificarProyecto.ps1 tecnologia/herramientas/pruebas/VerificarProyecto.Tests.ps1
git commit -m "chore(bloque4): actualizar arquitectura y automatizar cobertura Java"
git push origin main
```

En `Nivora-verificacion`, ejecutar **Construir ahora**, con APK y Windows
sin seleccionar. Esperar **SUCCESS** y comprobar:

- `resumen.json`: `estado: APROBADO`, `esquema: 2`, pruebas de ambos servicios,
  `cobertura_java` y `cobertura_dart` de esa ejecución.
- **Artefactos**: informes `target/site/jacoco` de cada servicio, resumen y LCOV.
- **Configuración → Disparadores de ejecución → Consultar SCM**: `H/5 * * * *`.

Conservar el JSON y la revisión de esta construcción. En el siguiente cambio
real publicado en main, comprobar una nueva ejecución cuya causa sea SCM y
cuyo resultado sea **SUCCESS**. Jenkins y el nodo deben estar activos.
Varios pushes entre comprobaciones pueden reunirse en una sola construcción.

## Alcance

El [informe de cobertura Java](cobertura-java.md) conserva la medición local
y su entorno. La [ejecución en Jenkins Windows](validacion-jenkins-26eb510.md)
confirma las suites y los contadores de cobertura de la ampliación. El
[cierre sobre `7776cbb`](cierre-bloque4-7776cbb.md) acredita además el disparo
automático y SUCCESS. El bloque 4 queda cerrado; sigue **5. Distribución**.
**6. Diseño final** conserva su alcance de logo, icono y presentación general.

Las instrucciones anteriores describen la carga inicial, ya realizada sobre
`26eb510`. La publicación de su registro fue `7776cbb`, detectada por SCM y
verificada automáticamente. Las instrucciones de carga y comprobación quedan
como procedimiento reproducible; no son un pendiente adicional de este cierre.
