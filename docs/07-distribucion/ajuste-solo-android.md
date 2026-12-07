# Ajuste de distribución a Android

Decisión del responsable: solo celulares Android. Base publicada: `d4d68ba`.
Decisión completa: [ADR-006](../decisiones/ADR-006-solo-android.md).

Se retiran proyecto nativo Windows, WNS, endpoints, adaptadores y herramientas
exclusivos, instalador y opción `GENERAR_WINDOWS`. Se conservan servicios Java,
MySQL, Jenkins, administración y recepción Android. Las evidencias anteriores
mantienen su versión; no validan el APK propuesto `1.0.1+2`.

## Aplicar

Extraer el ZIP en una carpeta independiente, sin copiar primero sus archivos
encima del proyecto. Si aún están disponibles el cliente y backend anteriores,
retirar la recepción Windows desde Notificaciones, sin cambiar el Android.
Cerrar Nivora Windows y desinstalar Nivora desde Aplicaciones de Windows.
Conservar los componentes compartidos de Microsoft.

Si el cliente anterior ya no abre, continuar: el backend ajustado no contiene
el despachador WNS y no modifica las tablas antiguas. Detener Empresa de Agua
y backend antes de verificar para liberar memoria.

Desde la carpeta extraída:

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -File AplicarSoloAndroid.ps1 -Proyecto "C:\Users\HP\Desktop\Nivora"
```

La herramienta verifica base, rutas y huellas, respalda lo que cambia o retira
fuera del repositorio y después aplica el ajuste. Incluye `build/windows` si
existe. No borra bases, claves ni resultados históricos de distribución.
Muestra la ruta del respaldo y deja `restauracion.json`; ante un fallo durante
la aplicación intenta restaurar el estado anterior. No hace commit ni push.

## Verificar y reconstruir

Desde la raíz:

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -File tecnologia\herramientas\VerificarProyecto.ps1
```

Continuar solo con `APROBADO`. Los totales cambiarán al retirar pruebas Windows;
no modificar resúmenes para conservar cifras anteriores. Desde el frontend:

```cmd
powershell -NoProfile -ExecutionPolicy Bypass -File herramientas\CompilarEntregaAndroid.ps1 -ApiUrl "https://gertrude-transformable-unfilially.ngrok-free.dev"
```

Utilizar el almacén de firma y contraseña existentes; no crear otra firma.
Copiar el APK nuevo que indique la herramienta al celular e instalar como
actualización sobre el APK de entrega anterior.

Reiniciar servicios con los JAR actuales y el ayudante Android de la
[guía de ejecución](../06-documentacion-automatizacion/guia-ejecucion.md).
Mantener ngrok disponible. Comprobar ingreso, consumo, recibos, navegación,
administración y configuración de notificaciones. Comprobar el receptor y
un aviso visible con la app abierta y después de cerrarla desde Recientes.
No utilizar Forzar detención como equivalente al cierre normal.

## Estado

Los controles de preparación se detallan en
[preparacion-solo-android.json](evidencias/preparacion-solo-android.json).
La versión de presentación es Android `1.0.2+3`. El resultado de las suites
de Maven y Flutter, la compilación firmada y la comprobación en el celular se
registran en la [validación de Nivora 1.0.2](validacion-android-99b1854.md).
