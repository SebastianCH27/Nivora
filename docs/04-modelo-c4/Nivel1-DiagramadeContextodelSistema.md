# Nivel 1 · Contexto del sistema

**Alcance actualizado:** Android, sobre la base `d4d68ba`; decisión [ADR-006](../decisiones/ADR-006-solo-android.md).

![Contexto de Nivora](../img/nivel1-contexto-nivora.png)

[SVG](../img/nivel1-contexto-nivora.svg) · [Fuente PlantUML](../diagramas/nivel1-contexto-nivora.puml)

Nivora permite monitorear consumo de agua, consultar estimaciones y recibos,
y recibir avisos. La vista de contexto presenta el sistema completo y sus
relaciones con personas y proveedores. No detalla clases ni despliegues.

| Participante | Relación con Nivora |
| --- | --- |
| Usuario de consulta | Accede con suministro y DNI; consulta consumo, historial, costos, proyección, estadísticas, comparación, recibos y notificaciones. |
| Administrador | Gestiona y supervisa según los permisos de su cuenta. |
| Empresa de Agua | Fuente simulada de suministros, lecturas, tarifas y recibos. |
| APIsPERU | Consulta de DNI a través del adaptador de identidad. No es conexión directa de Nivora con RENIEC. |
| FCM y servicio Web Push | Proveedores externos de entrega; las reglas de generación de avisos pertenecen a Nivora. |

El DNI válido no exige titularidad del suministro ni prueba quién lo introdujo
físicamente. El nuevo acceso requiere las validaciones externas. Las consultas
de una sesión vigente utilizan información conservada y muestran su estado.

El cliente actual es Flutter para Android. La recepción física
anterior se conserva como evidencia de su versión en la
[matriz de validación](../05-validacion-final/matriz-validacion-integrada.md).
No se atribuye una prueba física de navegador a la existencia del adaptador
Web Push. Los medidores y el procesamiento de pagos quedan fuera del alcance.

- [Nivel 2: contenedores](Nivel2-DiagramadeContenedores.md)
- [Caso de estudio](../01-analisis-de-sistema/00-caso-de-estudio.md)
