# Componentes arquitectónicos de Nivora

**Alcance actualizado:** Android, sobre la base `d4d68ba`; decisión [ADR-006](../decisiones/ADR-006-solo-android.md).

![Componentes de Nivora](../img/componentes-nivora.png)

[SVG](../img/componentes-nivora.svg) · [Fuente PlantUML](../diagramas/componentes-nivora.puml)

El esquema muestra colaboraciones de ejecución entre el cliente Flutter,
el backend modular, su almacenamiento y los proveedores. La organización
interna por capas se explica en [Clean Architecture](enfoque-arquitectonico.md).

| Componente | Implementación actual | Función |
| --- | --- | --- |
| Cliente | `tecnologia/nivora-frontend/`, Flutter/Dart | Consulta y administración en Android. |
| Entrada REST y seguridad | Paquetes `presentacion` y `acceso/infraestructura/seguridad` | Interpretar solicitudes y controlar sesiones Bearer y permisos. |
| Casos de aplicación | Paquetes `aplicacion` del backend | Coordinar acceso, consultas, administración, sincronización y avisos. |
| Reglas y contratos | Paquetes `dominio` | Validar, calcular y declarar operaciones requeridas del exterior. |
| Persistencia | Adaptadores JDBC y transacciones | Conservar suministros, sesiones, lecturas, tarifas, recibos, avisos, receptores, accesos e incidencias. |
| Fuente de agua | Adaptadores HTTP y servicio `empresa-agua` | Verificar suministros y obtener datos paginados, cortes, inventarios, tarifas y recibos. |
| Identidad | `FuenteIdentidadApisPeru` | Consultar DNI mediante APIsPERU y traducir respuestas/errores al contrato. |
| Entrega de avisos | `EmisorFcmHttp`, `EmisorWebPushHttp` | Solicitar entregas y registrar resultados para controlar reintentos. |
| Tareas | Sincronización y despachos del backend | Incorporar datos y procesar avisos sin depender de mantener abierta una pantalla. |

## Colaboraciones

Al acceder, Nivora valida suministro y DNI y crea una sesión de consulta.
El suministro se toma de esa sesión en las consultas posteriores. Las
cuentas administrativas tienen permisos diferenciados.

Las consultas usan MySQL de Nivora. La recuperación obtiene datos mediante
HTTP y confirma lecturas, incidencias y progreso de forma transaccional.
El cálculo conserva la trazabilidad y distingue datos parciales o incompatibles.

Los avisos permanecen en la bandeja interna aunque falle la entrega externa.
El backend despacha por el canal asociado al dispositivo. Aceptación del
proveedor, recepción técnica y aviso visible son hechos distintos; las
evidencias físicas previas se mantienen en su registro original.

- [Componentes C4 y rutas de código](../04-modelo-c4/Nivel3-Diagrama-de-Componentes.md)
- [API y autenticación](../../tecnologia/nivora-backend/documentacion/api.md)
- [Matriz de validación](../05-validacion-final/matriz-validacion-integrada.md)
