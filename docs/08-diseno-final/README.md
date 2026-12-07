# Bloque 6 | Diseño final de Nivora

**Cerrado para la presentación el 7 de diciembre de 2026, hora de Lima.**
El diseño se incorporó a Android en la versión `1.0.2+3` con la revisión
`99b1854`. El ícono de inicio se incorporó en la versión `1.0.3+4` con
la revisión `f0f5fb9`.

## Diseño implementado

| Elemento | Implementación |
| --- | --- |
| Bienvenida | Animación de agua de 2,2 segundos y marca Nivora. |
| Acceso | Cabecera curva y transición horizontal entre Consulta y Administración. |
| Navegación de Consulta | Cuatro secciones inferiores. Consumo muestra las lecturas del mes y Análisis agrupa las consultas de historial, costos, proyección, comparación y estadísticas. |
| Recibos y avisos | Recibo reciente destacado y recepción de avisos disponible desde un interruptor visible. |
| Ícono de inicio | Gota blanca y detalle turquesa sobre degradado azul y turquesa. Recursos adaptables, variante temática y cinco tamaños para los dispositivos que usan el ícono clásico. |

La bienvenida y la marca se implementaron en
[diseno_nivora.dart](../../tecnologia/nivora-frontend/lib/src/diseno_nivora.dart).
Los accesos y la navegación de Consulta se organizan en
[aplicacion.dart](../../tecnologia/nivora-frontend/lib/src/aplicacion.dart).
El ícono de inicio se declara en
[ic_launcher.xml](../../tecnologia/nivora-frontend/android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml).

## Compilación y evidencia en Android

| Comprobación | Resultado |
| --- | --- |
| Revisión del ícono | Commit [`f0f5fb9`](https://github.com/SebastianCH27/Nivora/commit/f0f5fb9) publicado en `main`. |
| APK `1.0.3+4` | Compilación `release` completada en el PC del responsable. La carpeta de salida fue `tecnologia/resultados/distribucion/android-20261207-051325-b7fa8811/`. |
| Firma de la entrega | `apksigner` verificó la firma v2 y reportó un firmante `CN=Nivora`. La huella SHA-256 del certificado, `5dab5a293c5c65902eaad2a0071920b2518c6450d1d09a0b4b6ce1526a83745b`, coincide con la de 1.0.2. |
| Comprobación en el dispositivo | El responsable confirmó el funcionamiento de la app actualizada. La captura muestra el ícono con la gota y la etiqueta «Nivora» en la lista de aplicaciones. |

![Ícono de Nivora 1.0.3 en la lista de aplicaciones de Android](evidencias/nivora-1.0.3-icono-android.png)

La comprobación de **Consulta, Administración y Avisos**, y el resultado
**APROBADO** de Jenkins **#6**, se registraron para la revisión `99b1854`
en la [validación del Bloque 5](../07-distribucion/validacion-android-99b1854.md).
Para 1.0.3 se registra la compilación firmada y la comprobación del ícono en
el celular.
