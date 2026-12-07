# Validación de Nivora 1.0.2 para Android

La versión Android `1.0.2+3` quedó validada para la presentación el
**6 de diciembre de 2026**, hora de Lima. El responsable instaló el APK firmado
como actualización y confirmó en el celular el acceso a Consulta,
Administración y Avisos.

## Verificación automatizada

**Nivora-verificacion #6** verificó en `origin/main` la revisión
`99b1854e471cdf3f9c6473b3b13282c019c772bf`. La ejecución apareció como correcta
en Jenkins. El [resumen archivado](evidencias/jenkins-99b1854-resumen.json)
registra el componente **Todo** y los **ocho pasos aprobados** el 6 de
diciembre entre las 23:24:46 y las 23:38:40 (UTC−5). El JSON conserva los
horarios UTC y se normalizó a partir del texto compartido por el responsable.

| Componente | Resultado | Cobertura de líneas |
| --- | --- | --- |
| Empresa de Agua | 75 pruebas, 0 fallos, 0 errores y 0 omitidas en Jenkins. | 43,87 % (519 de 1183) |
| Backend de Nivora | 797 pruebas, 0 fallos, 0 errores y 0 omitidas en Jenkins. | 88,78 % (4210 de 4742) |
| Flutter | `flutter analyze` y `flutter test` con cobertura aprobados en Jenkins. En la ejecución local previa se aprobaron 636 pruebas. | 95,36 % (4273 de 4481) |

## Compilación e instalación

| Dato | Valor |
| --- | --- |
| Entrega | `Nivora-android.apk`, Flutter `release`. |
| Versión | `1.0.2+3`. |
| Carpeta local | `tecnologia/resultados/distribucion/android-20261207-035440-51c0fc1b/`. |
| Firma | `apksigner` verificó el esquema v2 y reportó un firmante `CN=Nivora`. |
| SHA-256 del certificado | `5dab5a293c5c65902eaad2a0071920b2518c6450d1d09a0b4b6ce1526a83745b`. |
| API incluida | `https://gertrude-transformable-unfilially.ngrok-free.dev`. |

La consola de compilación reportó un tamaño de **49,2 MB** y terminó con
`APK DE ENTREGA COMPILADO Y FIRMA VERIFICADA`. La compilación se hizo en el PC
del responsable antes del commit de esos cambios. El resumen generado junto al
APK contiene la huella del archivo. La huella de la tabla identifica el
certificado del firmante.

## Comprobación en el celular

| Recorrido | Resultado |
| --- | --- |
| Consulta | El responsable confirmó que pudo iniciar sesión y realizar consultas con el APK actualizado. |
| Administración | El responsable confirmó que el acceso y la comprobación del panel funcionaron. |
| Avisos | El responsable confirmó que la comprobación del aviso de prueba funcionó en Android. |

En el PC ambos servicios devolvieron `UP`. El dominio público devolvió
`ERR_NGROK_3200` mientras el túnel estaba desconectado. Al levantar ngrok sobre
el dominio del APK y el puerto local `8082`, el responsable pudo acceder a las
consultas desde el celular.

Para repetir la demostración, usa el APK firmado y mantén disponibles MySQL,
Empresa de Agua, el backend de Nivora y ngrok. El
[registro del primer APK](validacion-android-ed9da2f.md) documenta la
comprobación histórica de avisos tras retirar la aplicación de Recientes.
