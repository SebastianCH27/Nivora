# Validación del APK Android de entrega

Fecha de la comprobación: **5 de diciembre de 2026**, America/Lima.
Base de preparación: `ed9da2f3b0269e5610b05bd6945709fc4ca5e28d`.
Los cambios de firma y los ayudantes se aplicaron por ZIP sobre esa base y
estaban sin commit durante la compilación. El APK no se atribuye a un árbol
limpio de `ed9da2f` ni a un commit posterior que todavía no existía.

**Android queda validado para la presentación en el alcance observado.**
La distribución Windows, prevista al realizar esta prueba, fue retirada
después por decisión del responsable. Véase [ajuste Android](ajuste-solo-android.md).
Esta evidencia conserva el APK original y no valida el APK ajustado. El diseño final sigue siendo
el bloque 6 y no se cierra con esta comprobación.

## Artefacto y firma

| Dato | Valor |
| --- | --- |
| Archivo | `Nivora-android.apk` |
| Modalidad | Flutter `release`, instalado manualmente en otro Android elegido por el responsable. |
| API incluida | `https://gertrude-transformable-unfilially.ngrok-free.dev` |
| Aplicación Android | `pe.nivora.nivora_frontend` |
| Compilación nativa | `assembleRelease`, final correcto; 477,6 s registrados por Flutter. |
| Tamaño mostrado por Flutter | 49,3 MB; no se presenta como tamaño exacto en bytes. |
| Comprobación de firma | `apksigner`: `Verifies`, un firmante; esquema v2 verificado. |
| Certificado del firmante | `CN=Nivora`, RSA de 2048 bits. |
| SHA-256 del APK | `c89fc092732645c9f2dd3dbe5baf61d62d93b54ddc24d8517ecbecf3dc4b980a` |
| SHA-256 del certificado | `5dab5a293c5c65902eaad2a0071920b2518c6450d1d09a0b4b6ce1526a83745b` |

El resumen del ayudante tiene fecha `2026-12-06T01:38:18.9031376Z`, equivalente
al **5 de diciembre, 20:38:18 en Lima**. Su estado es
`COMPILADO_Y_FIRMA_VERIFICADA`. La herramienta comprobó que el certificado
firmante coincidiera con el del almacén privado y calculó la huella del APK
copiado a la carpeta de entrega.

El responsable conservó el APK en
`tecnologia/resultados/distribucion/android-20261206-013818-928c6cea/`.
Esa carpeta de resultados está excluida de Git. El almacén privado permanece
fuera del repositorio; este registro contiene únicamente su huella pública,
sin incluir el archivo de firma ni contraseñas.

## Comprobaciones físicas

| Comprobación | Resultado y procedencia |
| --- | --- |
| Instalación y funcionamiento | El responsable confirmó que el APK se instaló en el otro Android y funcionó correctamente. El listado de ngrok aportado muestra inicio de sesión 201 y consumo actual 200. |
| Preferencia y registro del receptor | La captura del teléfono muestra notificaciones activadas y «Receptor registrado en el servidor». Los PUT de registro 204 no se interpretan como envíos de avisos. |
| Aviso con Nivora abierta | Tras **Comprobar recepción**, se habilitó **Enviar aviso de prueba**. El responsable pulsó el botón y confirmó que llegó el aviso. La captura del inspector muestra el POST `/recepcion-android/prueba` con 204 y 914,01 ms. |
| Aviso tras el cierre desde Recientes | Se indicó eliminar el aviso previo y retirar Nivora de Recientes, conservando la sesión. Después se repitió el POST desde **Replay** en el PC. El responsable confirmó una notificación nueva; la siguiente captura muestra una nueva petición con 204 y 1,47 s, además de la original. |

El 204 del endpoint técnico significa aceptación del envío por Firebase según
el contrato del backend. La confirmación visual del responsable acredita que
el aviso apareció; se registran ambos hechos por separado. Las duraciones son
las de las peticiones HTTP del inspector, no tiempos de entrega al teléfono.

Retirar la actividad desde Recientes es el cierre normal ensayado. No se midió
la ausencia del proceso mediante `pidof` y no se atribuye a esta prueba una
terminación controlada del proceso ni **Forzar detención**. Las pruebas
anteriores del APK debug mantienen sus propios registros.

Las capturas de esta sesión muestran conexión Wi-Fi del teléfono. No se
identificó si esa red era la misma del PC o una diferente; no se inventa una
prueba del APK con datos móviles. El APK probado apunta al origen HTTPS
público de ngrok. La comprobación anterior de salud pública desde el celular
se conserva como evidencia separada del acceso al backend.

## Evidencias conservadas

- [Resumen de la compilación](evidencias/android-ed9da2f-resumen.json).
- [Extracto de compilación y firma](evidencias/android-ed9da2f-consola-extracto.txt).
- [Registro de comprobaciones físicas](evidencias/android-ed9da2f-validacion.json).
- [Procedencia y huellas de estos archivos](evidencias/android-ed9da2f-registro.json).

Son transcripciones normalizadas de la salida y las confirmaciones aportadas
por el responsable. Se omitió la marca de éxito mal representada por la consola
Windows y se normalizaron espacios y codificación. No son copias verificadas
byte a byte de los archivos originales del PC. El APK y las claves no se
subieron al entorno de preparación; la huella del APK procede del resumen
generado en el PC. Las capturas se examinaron en la conversación y no se copian
al repositorio, para no añadir cabeceras, identificadores o detalles del navegador.

El `alcance` del resumen original todavía dice que la instalación y los avisos
están pendientes porque se escribió al terminar la compilación, antes de esas
pruebas. Se conserva sin alterar ese dato; el registro de validación posterior
acredita los pasos físicos completados.

Esta validación no equivale a una nueva ejecución de todas las suites, una
nueva medición de cobertura, pruebas de todos los módulos, una publicación en
Google Play ni una garantía para todos los modelos Android. La presentación
requiere mantener disponibles el PC, MySQL, los dos servicios y ngrok.
