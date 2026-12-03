# Validación de la recepción nativa Android

**Corte histórico del 2 de diciembre.** La recepción Windows que aparece pendiente
en este registro se confirmó después en el [registro Windows](validacion-recepcion-windows.md).
El [balance integrado vigente](../../../docs/05-validacion-final/revision-796ce4e.md)
conserva la nueva regresión, el cierre funcional y sus límites. El aviso automático
de recibo en Windows se confirmó el 3/12 a las 15:27 Lima; ese resultado posterior
no se atribuye a este corte histórico de Android.

Actualizado con las pruebas del 2 de diciembre de 2026. Base: `0c443f7` y los
incrementos de recepción FCM, aviso técnico y herramienta de prueba.

| Comprobación | Resultado en este corte del 2 de diciembre |
|---|---|
| Backend: `mvnw.cmd clean verify` en la laptop | 796 pruebas aprobadas, cero fallos, errores u omisiones. JAR generado. |
| Contrato OpenAPI y dependencias de arquitectura | Pruebas aprobadas dentro de la verificación del backend. |
| `flutter pub get --enforce-lockfile` | Correcto; lockfile conservado. |
| `flutter analyze` en la laptop | Sin incidencias. |
| `flutter test` en la laptop | 557 pruebas aprobadas. |
| APK debug actualizado | Generado en la laptop en 98,2 segundos e instalado con `adb install -r`: Success. |
| Aviso real con Nivora abierta en Samsung | Captura del aviso visible y pantalla de Nivora compartidas por el usuario. |
| Aviso real en segundo plano | Proceso activo antes del envío, HTTP 204 y recepción confirmada por el usuario. |
| Aviso real con proceso cerrado | Proceso ausente antes del envío, HTTP 204 y recepción confirmada por el usuario. |
| Validador Kotlin `AvisoAndroidTest` | 4 pruebas JVM aprobadas en el entorno de preparación. |
| Herramienta PowerShell | 22 comprobaciones locales aprobadas; dos casos físicos completados en la laptop y Samsung. |
| Recepción con el proceso de Windows cerrado | Pendiente; requiere integración nativa Windows. |

Los registros, horas y límites de las pruebas físicas están en
[validacion-recepcion-samsung.md](validacion-recepcion-samsung.md).
La validación del aviso técnico se resume también en
[validacion-aviso-prueba.md](validacion-aviso-prueba.md).

Java 21 y Maven 3.10.0; Flutter 3.50.1/Dart 3.14.0 en la preparación. En Linux,
las pruebas HTTP con Mockito se ejecutaron cargándolo como agente Java. Las
pruebas automáticas de proveedor y persistencia utilizaron HTTP local y H2,
respectivamente; no enviaron avisos reales a Google. La recepción física se
comprobó posteriormente con el proyecto Firebase configurado por el usuario.

En la etapa inicial se habían aprobado 788 pruebas del backend y 546 de Flutter.
Los incrementos del aviso técnico elevaron los totales a 796 y 557. La compilación
inicial ARM64 se verificó en el entorno de preparación; el APK actualizado se
compiló y se instaló posteriormente en la laptop del usuario.

La revocación del permiso durante un registro pendiente conserva su prueba de
regresión. Cambiar de ventana sin cambios de permiso no recarga la configuración
ni dispara una nueva consulta de recepción. No se recalculó la cobertura.
