# Punto 4: documentación y automatización

Base: `3fc398f668a5237dc7ac13b977d2570994dad319`, 3 de diciembre de 2026.

| Bloque de la secuencia acordada | Estado de este corte |
| --- | --- |
| 1. Recepción de notificaciones | Comprobada según sus registros Android y Windows. |
| 2. Interfaz de administración | Implementada y comprobada. |
| 3. Validación final | Cerrada en el alcance acordado; commit `3fc398f`. |
| 4. Documentación y automatización | Guías y automatización preparadas; ejecución real Windows/Jenkins pendiente de comprobar. |
| 5. Distribución | Etapa posterior. |
| 6. Diseño final | Etapa posterior: logo, icono definitivo y presentación general. |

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
| [Evidencia de preparación](evidencias/preparacion-3fc398f.json) | Controles ejecutados y límites de lo comprobado. |

## Estado verificable

Las pruebas del orquestador en Linux no sustituyen un trabajo real de Jenkins o
una compilación Windows. La regresión funcional anterior sigue siendo 75 pruebas
de Empresa, 831 del backend y 674 Flutter, en el [cierre de validación](../05-validacion-final/revision-796ce4e.md).
Las herramientas falsas no acreditan otra ejecución de esas 1.580 pruebas.

El punto 4 se podrá registrar como cerrado al recibir la comprobación real del
orquestador/Jenkins en el equipo del responsable. No requiere repetir las
pruebas manuales de cuentas, tarifas, notificaciones o navegación.

Este incremento no cambia reglas de negocio, contratos HTTP, bases, dependencias,
iconos ni recursos gráficos. Firma, instaladores y distribución siguen en su
bloque posterior. Los builds opcionales de esta herramienta son de desarrollo.

## Referencias conservadas

- [Arquitectura](../02-arquitectura-software/enfoque-arquitectonico.md) y [decisiones](../decisiones/ADR-001-monolito-modular.md).
- [API y autenticación](../../tecnologia/nivora-backend/documentacion/api.md) y [OpenAPI](../../tecnologia/nivora-backend/documentacion/openapi.json).
- [Matriz RF/EQ/RC](../05-validacion-final/matriz-validacion-integrada.md).
- [Empresa](../../tecnologia/empresa-agua/README.md), [backend](../../tecnologia/nivora-backend/README.md) y [Flutter](../../tecnologia/nivora-frontend/README.md).
