# Validación del aviso de prueba Android

Comprobaciones del 2 de diciembre de 2026, actualizadas con los resultados de la
laptop y el Samsung. Base: `0c443f7` y los incrementos de recepción Android.

| Comprobación | Resultado observado |
|---|---|
| Backend: `clean verify` con Java 21/Maven 3.10.0 | 796 pruebas, cero fallos, errores u omisiones. JAR generado también en la laptop. |
| Recepción FCM, API y contrato OpenAPI | 37 pruebas aprobadas, incluidas en el total anterior. |
| Dependencias Flutter con lockfile | Correctas. |
| `flutter analyze` | Sin incidencias, también en la laptop. |
| `flutter test` | 557 pruebas aprobadas, también en la laptop. |
| Kotlin: `AvisoAndroidTest` | 4 pruebas aprobadas en JVM, con Kotlin 2.2.10/JUnit 4.13.2 en la preparación. |
| APK actualizado | `flutter build apk --debug` correcto en la laptop, 98,2 segundos; instalado con `-r`: Success. |
| Aplicación abierta | Aviso visible en la captura compartida por el usuario. |
| Segundo plano | Proceso activo antes del envío; HTTP 204 y recepción confirmada por el usuario. |
| Proceso cerrado | Proceso no presente antes del envío; HTTP 204 y recepción confirmada por el usuario. |
| Proceso de Windows cerrado | Pendiente de integración nativa. |

La descarga del SDK impidió compilar este APK actualizado en el entorno de
preparación. Esa comprobación se completó después en la laptop del usuario;
no se mantiene como pendiente. La compilación aislada de Kotlin sigue siendo
una comprobación distinta de la compilación Android y de la prueba física.
Las migraciones 23 y 24 se aplicaron en el MySQL de la laptop.

Los tests del emisor utilizan HTTP local, sin Google real ni claves del usuario.
Los de persistencia usan H2 en modo MySQL. Verifican alcance por sesión/UUID,
preferencia y permiso activos, concurrencia, límite persistente de un minuto,
ausencia de avisos de negocio creados, errores sin confirmación falsa,
respuestas tardías tras salir, contrato HTTP y disponibilidad del botón.

El aviso técnico comparte transporte y credenciales con el emisor habitual,
pero no atraviesa la cola de avisos de negocio. Las pruebas físicas comprueban
ese recorrido de entrega en los tres estados indicados; no demuestran por sí
solas la generación automática de alertas o recibos nuevos.

Los extractos de consola y las confirmaciones físicas se registran en
[validacion-recepcion-samsung.md](validacion-recepcion-samsung.md). No se midió
un porcentaje de cobertura nuevo. Los commits y el push los realiza el usuario
tras revisar su copia local.
