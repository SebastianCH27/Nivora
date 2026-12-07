# Punto 4: documentación y automatización

Base de preparación: `3fc398f668a5237dc7ac13b977d2570994dad319`.
Automatización inicial verificada: `35c690d65f9a5853d9e893321545411445283517`.
Cierre vigente por SCM: `7776cbb6923fbb0909b20e488098dba9ddf663eb`, SUCCESS.
Cierre inicial: **3 de diciembre de 2026**, America/Lima, Jenkins **#1 SUCCESS**.

Actualización del 5 de diciembre: los tres pendientes adicionales se
implementaron y la [ejecución Jenkins Windows sobre `26eb510`](validacion-jenkins-26eb510.md)
aprobó 1.580 pruebas, cobertura Java y Dart y publicación de resultados.
La ejecución inicial se conserva como antecedente. El
[cierre sobre `7776cbb`](cierre-bloque4-7776cbb.md) acredita la ejecución
automática causada por SCM y terminada en SUCCESS. El bloque 4 queda cerrado.

| Bloque de la secuencia acordada | Estado de este corte |
| --- | --- |
| 1. Recepción de notificaciones | Comprobada según sus registros Android y Windows. |
| 2. Interfaz de administración | Implementada y comprobada. |
| 3. Validación final | Cerrada en el alcance acordado; commit `3fc398f`. |
| 4. Documentación y automatización | Cerrado: documentación vigente, cobertura Java/Dart y disparo automático SCM comprobado sobre `7776cbb`, con resultado SUCCESS. |
| 5. Distribución | Etapa posterior. |
| 6. Diseño final | Etapa posterior: logo, icono definitivo y presentación general. |

La aplicación de entrega pasa a ser solo Android según [ADR-006](../decisiones/ADR-006-solo-android.md).
La etiqueta `windows` de Jenkins identifica el PC servidor de pruebas.
Los resultados anteriores conservan su corte y no validan este reajuste.

## Qué se aprovecha y qué se completa

La base revisada ya tenía README de los tres componentes, OpenAPI, arquitectura,
pruebas, ayudantes de identidad/notificaciones y un workflow manual de carga en
GitHub. Se conservan. No había un `Jenkinsfile` ni un comando común para verificar
los tres componentes.

| Documento o archivo | Uso |
| --- | --- |
| [Guía de ejecución](guia-ejecucion.md) | Requisitos, servicios, arranque habitual y problemas frecuentes. |
| [Manual de uso](manual-usuario.md) | Consulta y administración con los permisos existentes. |
| [Automatización](automatizacion.md) | Comando local, resultados y configuración de Jenkins. |
| [VerificarProyecto.ps1](../../tecnologia/herramientas/VerificarProyecto.ps1) | Análisis, pruebas y builds debug opcionales. |
| [Jenkinsfile](../../Jenkinsfile) | Usa el mismo orquestador en un nodo Windows. |
| [Pruebas de la herramienta](../../tecnologia/herramientas/pruebas/VerificarProyecto.Tests.ps1) | Flujo, errores y rechazo de informes antiguos con herramientas falsas. |
| [Evidencia de preparación](evidencias/preparacion-3fc398f.json) | Registro histórico del primer corte y preparación Windows. |
| [Cierre de Jenkins](cierre-jenkins-35c690d.md) | Ejecución real #1, resultados, cobertura y alcance. |
| [Evidencia consolidada](evidencias/jenkins-35c690d.json) | Procedencia y huellas del resumen y fragmento de consola. |

## Estado verificable

La preparación local `-SoloComprobar` pasó en Windows con Java/javac 21.0.11,
Flutter 3.50.0 y Dart 3.14.0. Después, el responsable ejecutó el trabajo
**Nivora-verificacion #1** en Jenkins 2.568.1 y compartió su consola y resumen.
La ejecución terminó con **SUCCESS**, estado del orquestador **APROBADO**,
componente **Todo**, con los ocho pasos aprobados y `solo_comprobar: false`.

| Resultado real Jenkins #1 | Valor |
| --- | ---: |
| Empresa de Agua | 75 pruebas; sin fallos, errores ni omitidas. |
| Backend de Nivora | 831 pruebas; sin fallos, errores ni omitidas. |
| Flutter | 674 pruebas aprobadas; análisis correcto. |
| Total | **1.580 pruebas** |
| Cobertura de líneas Dart | **94,58 %**, 4.191 de 4.431; 31 archivos. |

El [cierre de Jenkins](cierre-jenkins-35c690d.md) conserva los tiempos, entorno,
fuentes y límites. La duración del orquestador fue aproximadamente 11 min
44,195 s, entre las 19:15:13 y 19:26:57 del 3 de diciembre en Lima. Las
compilaciones Flutter opcionales quedaron desactivadas.

La [regresión anterior](../05-validacion-final/revision-796ce4e.md) se mantiene
como evidencia histórica, incluida su cobertura 94,54 %. Las 17 pruebas históricas del
orquestador con herramientas falsas son otro control, separado de las 1.580
pruebas reales. El alcance inicial quedó **cerrado**; la ampliación del 5 de diciembre se
controla por separado y no requiere repetir los recorridos
manuales de cuentas, tarifas, notificaciones o navegación.

Este cierre actualiza documentación y evidencias. Distribución y diseño final
continúan en sus bloques separados. El pipeline no acredita firma,
instaladores, nueva recepción física, carga o evaluación formal de usabilidad.

## Referencias conservadas

- [Arquitectura](../02-arquitectura-software/enfoque-arquitectonico.md) y [decisiones](../decisiones/ADR-001-monolito-modular.md).
- [API y autenticación](../../tecnologia/nivora-backend/documentacion/api.md) y [OpenAPI](../../tecnologia/nivora-backend/documentacion/openapi.json).
- [Matriz RF/EQ/RC](../05-validacion-final/matriz-validacion-integrada.md).
- [Empresa](../../tecnologia/empresa-agua/README.md), [backend](../../tecnologia/nivora-backend/README.md) y [Flutter](../../tecnologia/nivora-frontend/README.md).

## Ampliación vigente

- [Tres pendientes del bloque 4](complemento-bloque4.md).
- [Cobertura Java y procedencia](cobertura-java.md).
- [Fuentes de diagramas](../diagramas/README.md).

## Verificación local del complemento

Las suites Java de esta ampliación aprobaron **831 pruebas del backend y 75
de Empresa de Agua**. La cobertura de líneas del backend fue **88,73 %**
(4.417/4.978). Los [resultados y ajustes del entorno](cobertura-java.md) quedan
registrados. La [ampliación también pasó en Jenkins Windows](validacion-jenkins-26eb510.md),
con los mismos contadores de cobertura y 1.580 pruebas de los tres componentes.
La [comprobación automática sobre `7776cbb`](cierre-bloque4-7776cbb.md)
también terminó SUCCESS. Su cobertura del backend fue 88,71 %; la corrida
manual conserva el 88,73 % indicado arriba.

- [Validación vigente en Jenkins Windows](validacion-jenkins-26eb510.md).

- [Cierre vigente: ejecución automática por SCM](cierre-bloque4-7776cbb.md).
