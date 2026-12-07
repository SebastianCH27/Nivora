# Matriz de validación integrada de Nivora

> **Alcance actualizado:** Nivora se entrega solo para celulares Android. Los resultados de Windows de este documento son antecedentes de una plataforma retirada; no son instrucciones ni validaciones de la versión actual. Véase [ADR-006](../decisiones/ADR-006-solo-android.md).


Corte: 3 de diciembre de 2026, `America/Lima`. Versión revisada: `796ce4ed13fecac54c93d6f9c1a0119608810744`.
Esta matriz reúne la implementación vigente y sus evidencias. No sustituye ni
modifica los requisitos originales: [RF01–RF39](../01-analisis-de-sistema/03-requisitos-funcionales.md),
[EQ-01–EQ-10](../01-analisis-de-sistema/08-escenarios-atributos-calidad.md) y
[RC01–RC10](../01-analisis-de-sistema/05-restricciones.md).

## Criterios de lectura

- **Implementado y probado**: hay código y casos automatizados aprobados en el
  alcance referenciado; no significa que cada caso se haya repetido físicamente.
- **Comprobación física**: captura o confirmación expresa del responsable, con
  dispositivo y recorrido identificados. Una aceptación HTTP no equivale a entrega visual.
- **Parcial o pendiente**: la implementación existe, pero falta el recorrido indicado.
- **Evidencia histórica**: acredita su versión y entorno; no se presenta como una
  medición nueva de rendimiento ni como una prueba de esta regresión.

La regresión nueva aprobó **75 pruebas de Empresa de Agua, 831 del backend y 674
Flutter: 1.580 en total**, sin fallos. El análisis Flutter quedó limpio. El resumen
reproducible y las clases Java están en [la evidencia estructurada](evidencias/regresion-796ce4e.json).
Los entornos y límites se explican en [el balance de la revisión](revision-796ce4e.md).

## Requisitos funcionales

| ID | Función | Estado | Alcance y reserva | Evidencia |
| --- | --- | --- | --- | --- |
| RF01 | Entrada de suministro y DNI | Implementado y probado | Formato y mensajes de ambos campos; acceso funcional revisado. | B-ACCESO, F-ACCESO |
| RF02 | Validación externa | Implementado y probado | Distingue inexistencia, datos incompatibles y fallos de fuente. Ejecución local con identidad configurada. | B-ACCESO, B-CONTRATOS, F-ACCESO |
| RF03 | Sesión y cierre | Implementado y probado | Aislamiento, vencimiento, cierre, respuestas tardías y Atrás sin salida accidental. | B-ACCESO, F-ACCESO, F-ATRAS |
| RF04 | Registro de accesos | Implementado y probado | DNI y fecha conservados; DNI completo solo para el administrador autorizado. | B-ACCESO, F-ADMIN |
| RF05 | Obtención automática de lecturas | Implementado y probado | Planificador y recuperación independientes de las consultas. | B-LECTURAS, P-ADMIN |
| RF06 | Registro y procedencia de lecturas | Implementado y probado | Fuente, medidor, unidad, extremos y recepción persistidos. | B-LECTURAS |
| RF07 | Validación e incidencias | Implementado y probado | Rechazos y conflictos conservan los datos aceptados. | B-LECTURAS, B-CONTRATOS |
| RF08 | Duplicados | Implementado y probado | Repetición y concurrencia no duplican mediciones. | B-LECTURAS |
| RF09 | Recuperación tras fallos | Implementado y probado | Cursores, reanudación y continuidad con fuentes controladas. | B-LECTURAS, B-ADMIN |
| RF10 | Acumuladas e intervalos | Implementado y probado | Diferencias, suma, huecos, mezcla y superposiciones. | B-CALCULO |
| RF11 | Litros y m³ | Implementado y probado | Ambas unidades visibles; no se recalcula el consumo en Flutter. | B-CALCULO, F-CONSUMO |
| RF12 | Acumulado y límites mensuales | Implementado y probado | Fechas del calendario del servidor y tramo medido. | B-CALCULO, F-CONSUMO |
| RF13 | Información insuficiente o incompatible | Implementado y probado | Distingue cero, parcial, sin datos y lecturas en revisión. | B-CALCULO, F-CONSUMO, F-ESTADISTICAS |
| RF14 | Última lectura y actualización | Implementado y probado | Fechas y estados de los datos disponibles aun ante fallos. | B-LECTURAS, F-CONSUMO, P-ADMIN |
| RF15 | Costo acumulado | Implementado y probado | Vigencia y versión tarifaria aplicables al consumo del periodo. | B-TARIFAS, F-COSTOS |
| RF16 | Desglose del costo | Implementado y probado | Separa total, subtotal conocido y conceptos ausentes. | B-TARIFAS, F-COSTOS |
| RF17 | Proyección mensual | Implementado y probado | Ritmo observado, duración y tarifa; insuficiencia explícita. | B-TARIFAS, F-PROYECCION |
| RF18 | Supuestos de proyección | Implementado y probado | Fecha, tramo, ritmo constante y estados no calculables visibles. | F-PROYECCION |
| RF19 | Meses anteriores | Implementado y probado | Rangos, paginación temporal, costos y cobertura. | F-CONSUMO, F-COSTOS |
| RF20 | Comparación de periodos | Implementado y probado | Mes base/comparado, signo, fechas, litros, m³ y costos. | B-TARIFAS, F-COMPARACION |
| RF21 | Gráficos y estadísticas | Implementado y probado | Columnas, escala, ceros, parciales y huecos; revisión funcional del responsable. | F-ESTADISTICAS |
| RF22 | Alerta por superar el mes anterior | Implementado y probado | Regla y unicidad probadas. VF-01 corresponde a recibo disponible; no se atribuye a una alerta de consumo otra presentación física. | B-AVISOS |
| RF23 | Preferencia y dispositivo | Implementado y probado | Permiso, activación, UUID y registro FCM/WNS; bajas y renovaciones. | B-AVISOS, F-AVISOS, P-ANDROID, P-WINDOWS |
| RF24 | Persistencia y unicidad de avisos | Implementado y probado | Bandeja, idempotencia, reintentos y reservas de colas. | B-AVISOS, F-AVISOS |
| RF25 | Consulta y lectura de avisos | Implementado y probado | Filtros y marca confirmada por servidor; fecha persistida. | B-AVISOS, F-AVISOS |
| RF26 | Entrega con la app cerrada | Implementado y probado | Recepción técnica con procesos ausentes en Samsung/Windows; recibo automático visible en Windows a las 15:27. El nuevo evento no repitió la lista de procesos. | B-AVISOS, P-ANDROID, P-WINDOWS, P-AUTO-WINDOWS |
| RF27 | Importación de recibos | Implementado y probado | Disponibilidad, importe emitido, periodo e idempotencia. | B-RECIBOS, F-RECIBOS |
| RF28 | Consulta de recibos y vencimiento | Implementado y probado | Importe definitivo separado de estimaciones y plazo de pago. | B-RECIBOS, F-RECIBOS |
| RF29 | Aviso de recibo disponible | Implementado y probado | Recibo DEMO almacenado: aviso generado automáticamente, WNS aceptada en un intento y presentación Windows confirmada; limpieza completada. No se repitió importación de la fuente. | B-RECIBOS, B-AVISOS, F-AVISOS, P-AUTO-WINDOWS |
| RF30 | Acceso administrativo | Implementado y probado | Permisos, cambio obligatorio, restablecimiento, revocación y ciclo físico de cuenta. | B-ADMIN, F-ADMIN, P-ADMIN, F-ATRAS |
| RF31 | Suministros y accesos | Implementado y probado | Listados, paginación y DNI completo bajo CONSULTAR_ACCESOS. | B-ADMIN, F-ADMIN, P-ADMIN |
| RF32 | Periodos mensuales | Implementado y probado | Regla futura 2099-01 publicada; periodo actual conservado. | B-ADMIN, P-ADMIN |
| RF33 | Tarifas versionadas | Implementado y probado | Tramos, revisiones, vigencias e histórico; publicación DEMO-ADMIN confirmada. | B-TARIFAS, F-ADMIN, P-ADMIN |
| RF34 | Evaluación de alertas | Implementado y probado | Desactivación y restauración físicas; estado final habilitada/efectiva. | B-ADMIN, P-ADMIN |
| RF35 | Supervisión | Implementado y probado | Lecturas, recibos, reservas e intentos por suministro visibles. | B-ADMIN, F-ADMIN, P-ADMIN |
| RF36 | Incidencias | Implementado y probado | Origen, fechas, motivo y estado; consulta corregida verificada en PC y Samsung. | B-ADMIN, F-ADMIN, P-ADMIN |
| RF37 | Reintento administrativo | Implementado y probado | Pruebas integradas de ejecución/recuperación aprobadas y programación manual confirmada. No se repitió la captura correlacionada del ciclo manual; se conserva ese límite documental. | B-ADMIN, F-ADMIN, P-ADMIN |
| RF38 | Empresa de agua simulada | Implementado y probado | Servicio independiente con 75 pruebas; no depende de medidores reales. | B-EMPRESA, B-CONTRATOS |
| RF39 | Escenarios de prueba | Implementado y probado | Fuentes, relojes y datos controlados cubren errores, huecos, duplicados, avisos y recibos. | B-CONTRATOS, B-LECTURAS, B-AVISOS, F-ACCESO |

## Escenarios de calidad

| ID | Atributo | Estado | Alcance y reserva | Evidencia |
| --- | --- | --- | --- | --- |
| EQ-01 | Rendimiento | Evidencia histórica en entorno | 5000 usuarios/1800 s, p95 1953–1998 ms y 0 errores en el montaje del 19/11. No es una nueva carga de 796ce4e. | H-CARGA |
| EQ-02 | Escalabilidad | Evidencia histórica controlada | Comparación de CPU con mismo JAR/datos de ese corte; no garantiza la capacidad de otro despliegue. | H-CARGA |
| EQ-03 | Exactitud e integridad | Comprobado en casos | Regresión vigente de acumuladas, intervalos, cobertura, tarifas y proyección. | B-CALCULO, B-TARIFAS |
| EQ-04 | Continuidad | Comprobado en casos | HTTP y emisores controlados, persistencia y reintentos. La programación manual conserva su confirmación; no se pidió otro ciclo físico. | B-LECTURAS, B-AVISOS, B-ADMIN |
| EQ-05 | Actualidad y trazabilidad | Comprobado en casos | Fechas, versiones, cobertura y procedencia en API y vistas; sin inventar datos faltantes. | B-CALCULO, F-CONSUMO, F-COSTOS |
| EQ-06 | Seguridad | Comprobado en alcance de pruebas | Sesiones y permisos en la regresión vigente; HTTPS validado en entorno. No certifica un despliegue público aún no definido. | B-ACCESO, B-ADMIN, B-CONTRATOS |
| EQ-07 | Interoperabilidad | Comprobado en contratos | 50 operaciones OpenAPI; transportes de agua, identidad, Web Push, FCM y WNS con HTTP controlado. Recepción técnica física documentada y recibo automático visible en Windows. | B-CONTRATOS, B-AVISOS, P-ANDROID, P-WINDOWS, P-AUTO-WINDOWS |
| EQ-08 | Usabilidad | Revisión funcional del responsable | Se verificó funcionamiento en PC y Samsung. La evaluación propuesta con cinco participantes no se realizó; el criterio 4/5 no queda acreditado. | F-CONSUMO, F-ADMIN, P-ADMIN |
| EQ-09 | Consistencia entre dispositivos | Parcial con evidencia histórica | API equivalente probada; los registros de Windows y S22 coinciden en octubre de 2026: 5637 L (5,637 m³). Otros valores cruzados no están consolidados; el cierre conserva este límite sin pedir repetir el cotejo. | B-CONTRATOS, P-ADMIN |
| EQ-10 | Mantenibilidad | Comprobado en alcance documentado | Reglas de arquitectura vigentes y sustitución controlada de adaptadores ya documentada. | B-CONTRATOS |

## Restricciones

| ID | Condición | Estado | Alcance |
| --- | --- | --- | --- |
| RC01 | Interfaces adaptables | Implementadas y probadas | Widgets de 320/1200 px y uso del responsable en Windows/Samsung; no prueba formal con participantes. |
| RC02 | Git y GitHub | Comprobado por el responsable | main sincronizada en 796ce4e y árbol limpio antes de iniciar esta auditoría; commit/push de documentos lo realiza el usuario. |
| RC03 | API REST propia | Implementada y probada | Flutter comparte el backend; 38 rutas/50 operaciones documentadas y control de deriva aprobado. |
| RC04 | Empresa simulada | Respetada | Fuente Java/MySQL ficticia; no conexión con medidores reales. |
| RC05 | API de identidad | Implementada y probada | Adaptador APIsPERU configurable; pruebas usan HTTP local. Configuración y credenciales externas quedan fuera del ZIP. |
| RC06 | Código y DNI | Implementada y probada | No exige ser el titular; ocho dígitos y código validado; sesión por suministro. |
| RC07 | Entrega compatible | Comprobada en los equipos descritos | FCM en Samsung y WNS en Windows comprobados con PRUEBA; recibo automático presentado en Windows a las 15:27. No garantiza entrega en cualquier dispositivo o política del sistema. |
| RC08 | Actualización según fuente | Implementada y probada | Consultas sobre datos almacenados, con última medición/estado; no generación de consumo desde consultas. |
| RC09 | Recibos de la fuente | Implementada y probada | Importe definitivo importado y vencimiento de demostración a siete días; sin procesamiento de pagos. |
| RC10 | Separación externa | Respetada | El proyecto representa proveedor y medidores por simulación; no implementa infraestructura física de la empresa. |

## Trabajos P01–P08 del balance anterior

| Trabajo | Estado actualizado |
| --- | --- |
| P01: intervalos | Implementación y pruebas conservadas. |
| P02: comparación de costos | Implementación y pruebas conservadas. |
| P03: interfaces, gráficos y usabilidad | Interfaces y gráficos implementados, con pruebas y revisión funcional. Evaluación propuesta de cinco participantes no realizada, por decisión del responsable. |
| P04: HTTPS | Evidencia en entorno de pruebas; configuración del despliegue final depende de su destino. |
| P05: escalabilidad | Evidencia histórica controlada; no nueva medición de este binario. |
| P06: contratos externos | Regresión vigente incluye agua, identidad, Web Push, FCM y WNS. |
| P07: sustitución de adaptadores | Evidencia controlada y reglas de arquitectura conservadas. |
| P08: dispositivos y recepción | Recepción técnica, uso funcional y recibo automático Windows confirmados. La equivalencia mantiene la evidencia histórica y las reservas de EQ-09. |

El responsable decidió continuar con la revisión funcional efectuada en su PC y
Samsung. La evaluación propuesta de cinco participantes no se realizó; no se
registra una tasa 4/5 ni un estudio de usabilidad completado.

## Evidencias de referencia

Los códigos B y F identifican clases o archivos incluidos en la regresión vigente.
Los códigos P identifican registros de comprobación física con su fecha. Los H
conservan mediciones anteriores con el alcance que declaran sus documentos.

| Código | Referencia |
| --- | --- |
| B-ACCESO | [SesionesConsultaApiTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/acceso/sesiones/SesionesConsultaApiTests.java), [AccesoConsultaIntegradoTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/acceso/infraestructura/identidad/AccesoConsultaIntegradoTests.java) |
| B-LECTURAS | [RecuperacionConCorteTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/lecturas/aplicacion/RecuperacionConCorteTests.java), [RepositorioLecturasJdbcTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/lecturas/infraestructura/persistencia/RepositorioLecturasJdbcTests.java), [FuenteLecturasHttpTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/lecturas/infraestructura/empresaagua/FuenteLecturasHttpTests.java) |
| B-CALCULO | [ConsumoPeriodoTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/lecturas/dominio/ConsumoPeriodoTests.java), [ConsumoIntervalosTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/lecturas/dominio/ConsumoIntervalosTests.java) |
| B-TARIFAS | [TarifasIntegracionTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/tarifas/TarifasIntegracionTests.java), [ComparacionCostosTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/tarifas/ComparacionCostosTests.java), [ProyeccionMensualTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/tarifas/ProyeccionMensualTests.java) |
| B-RECIBOS | [AlmacenamientoRecibosTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/recibos/infraestructura/AlmacenamientoRecibosTests.java), [FuenteRecibosHttpTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/recibos/infraestructura/FuenteRecibosHttpTests.java) |
| B-AVISOS | [RecepcionFcmJdbcTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/notificaciones/infraestructura/RecepcionFcmJdbcTests.java), [RecepcionWnsJdbcTests.java](https://github.com/SebastianCH27/Nivora/blob/d4d68ba0c5bc3b24cbbf3a9bf8e1e9c762139b64/tecnologia/nivora-backend/src/test/java/pe/nivora/backend/notificaciones/infraestructura/RecepcionWnsJdbcTests.java), [EmisorFcmHttpTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/notificaciones/infraestructura/EmisorFcmHttpTests.java), [EmisorWnsHttpTests.java](https://github.com/SebastianCH27/Nivora/blob/d4d68ba0c5bc3b24cbbf3a9bf8e1e9c762139b64/tecnologia/nivora-backend/src/test/java/pe/nivora/backend/notificaciones/infraestructura/EmisorWnsHttpTests.java), [ColaWebPushTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/notificaciones/infraestructura/ColaWebPushTests.java) |
| B-ADMIN | [GestionAdministradoresApiTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/acceso/administradores/GestionAdministradoresApiTests.java), [SupervisionLecturasApiTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/lecturas/supervision/SupervisionLecturasApiTests.java), [AccesoConsultaIntegradoTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/acceso/infraestructura/identidad/AccesoConsultaIntegradoTests.java) |
| B-CONTRATOS | [DocumentacionApiTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/documentacion/DocumentacionApiTests.java), [ContratosEmpresaAguaTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/integracion/contratos/ContratosEmpresaAguaTests.java), [DependenciasArquitecturaTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/integracion/contratos/DependenciasArquitecturaTests.java), [TransporteHttpsTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/acceso/infraestructura/identidad/TransporteHttpsTests.java), [SustitucionAdaptadoresTests.java](../../tecnologia/nivora-backend/src/test/java/pe/nivora/backend/acceso/infraestructura/identidad/SustitucionAdaptadoresTests.java) |
| B-EMPRESA | [Empresa de Agua](../../tecnologia/empresa-agua/README.md) |
| F-ACCESO | [widget_test.dart](../../tecnologia/nivora-frontend/test/widget_test.dart), [controlador_consulta_test.dart](../../tecnologia/nivora-frontend/test/controlador_consulta_test.dart) |
| F-CONSUMO | [widget_test.dart](../../tecnologia/nivora-frontend/test/widget_test.dart), [historial_widget_test.dart](../../tecnologia/nivora-frontend/test/historial_widget_test.dart) |
| F-COSTOS | [costos_widget_test.dart](../../tecnologia/nivora-frontend/test/costos_widget_test.dart) |
| F-PROYECCION | [proyeccion_widget_test.dart](../../tecnologia/nivora-frontend/test/proyeccion_widget_test.dart) |
| F-COMPARACION | [comparacion_widget_test.dart](../../tecnologia/nivora-frontend/test/comparacion_widget_test.dart) |
| F-ESTADISTICAS | [estadisticas_widget_test.dart](../../tecnologia/nivora-frontend/test/estadisticas_widget_test.dart) |
| F-RECIBOS | [recibos_widget_test.dart](../../tecnologia/nivora-frontend/test/recibos_widget_test.dart) |
| F-AVISOS | [notificaciones_widget_test.dart](../../tecnologia/nivora-frontend/test/notificaciones_widget_test.dart), [configuracion_notificaciones_widget_test.dart](../../tecnologia/nivora-frontend/test/configuracion_notificaciones_widget_test.dart) |
| F-ADMIN | [administracion_api_test.dart](../../tecnologia/nivora-frontend/test/administracion_api_test.dart), [administracion_controlador_test.dart](../../tecnologia/nivora-frontend/test/administracion_controlador_test.dart), [administracion_widget_test.dart](../../tecnologia/nivora-frontend/test/administracion_widget_test.dart), [administracion_dni_test.dart](../../tecnologia/nivora-frontend/test/administracion_dni_test.dart), [administracion_supervision_regresion_test.dart](../../tecnologia/nivora-frontend/test/administracion_supervision_regresion_test.dart) |
| F-ATRAS | [retroceso_navegacion_test.dart](../../tecnologia/nivora-frontend/test/retroceso_navegacion_test.dart) |
| P-ANDROID | [validacion-recepcion-samsung.md](../../tecnologia/nivora-frontend/documentacion/validacion-recepcion-samsung.md) |
| P-WINDOWS | [validacion-recepcion-windows.md](../../tecnologia/nivora-frontend/documentacion/validacion-recepcion-windows.md) |
| P-AUTO-WINDOWS | [Aviso automático de recibo, 3/12 a las 15:27 Lima](aviso-automatico-windows-2026-12-03.md) y [valores estructurados](evidencias/aviso-automatico-windows-2026-12-03.json) |
| P-ADMIN | [validacion-interfaz-administracion.md](../../tecnologia/nivora-frontend/documentacion/validacion-interfaz-administracion.md) |
| P-ATRAS | [correccion-boton-atras.md](../../tecnologia/nivora-frontend/documentacion/correccion-boton-atras.md) |
| H-CARGA | [escalabilidad-controlada.md](../../tecnologia/nivora-backend/documentacion/escalabilidad-controlada.md), [cierre-validacion-backend.md](../../tecnologia/nivora-backend/documentacion/cierre-validacion-backend.md) |

## Cierre del alcance acordado

Los [casos VF-00 a VF-03](recorridos-pendientes.md) reúnen los resultados finales.
VF-00 quedó confirmado con el build Windows de 41,5 segundos. VF-01 confirmó la
generación y recepción de un recibo automático a las 15:27 Lima; el dato DEMO,
su aviso y sus entregas se retiraron después. La revisión funcional acordada
queda cerrada y no solicita más recorridos al responsable.

VF-02 conserva pruebas integradas y confirmación de programación manual; no se
obtuvo otra captura del ciclo posterior. VF-03 conserva la coincidencia histórica
de octubre y la API compartida; no acredita un cotejo visual de todos los campos
en esta versión. EQ-08 no tiene evaluación con cinco participantes. La carga
mantiene su alcance histórico. Estas reservas no se convierten en resultados
aprobados por cerrar la revisión funcional.

Las publicaciones administrativas de prueba con fechas de 2099 permanecen
documentadas y la cuenta `prueba.interfaz` quedó desactivada y sin gestión.

## Evidencia previa recuperada para evitar repeticiones

Los registros de conversación de noviembre conservan una comprobación Windows
con octubre de 2026 completo, 5637 L (5,637 m³), y una captura del S22 descrita
con el mismo valor para octubre. Este dato ya aporta una coincidencia entre
ambos dispositivos; no se marca el historial completo como nunca contrastado.
El S22 también tuvo comparación de meses iguales y periodos invertidos. Eso
prueba la comparación mensual y es distinto de cotejar todos los campos PC/S22.

Los reintentos ya tienen evidencia automatizada de ejecución, recuperación y
control de duplicados, incluida la regresión nueva de esta revisión. Su
programación manual fue confirmada. La observación adicional del ciclo posterior
es un complemento operativo sin registro físico localizado, no una función que
se deba implementar o que carezca de pruebas.

La recepción técnica ya estaba confirmada en los dos dispositivos. La reserva
física del aviso automático se resolvió con el recibo de septiembre: generación,
cola WNS y presentación visual correlacionadas a las 15:27 Lima. La nueva prueba
no se atribuye a alerta de consumo ni a otra presentación automática en Samsung.
