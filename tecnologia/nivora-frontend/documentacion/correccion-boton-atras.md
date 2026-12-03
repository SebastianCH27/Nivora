# Corrección del botón Atrás

Fecha: 3 de diciembre de 2026. Base: `6f869a9a7c15056994cce012dea6ad37709198de`.
Entrega incremental de Flutter; no modifica el backend ni la base de datos.

## Problema observado en el Samsung

El recorrido breve confirmó ingreso, consulta de incidencias y visualización del
formulario de alertas. El usuario informó que la flecha Atrás del teléfono salía de
Nivora y al volver necesitaba identificarse nuevamente. Las secciones cambian dentro
de la ruta raíz, sin una acción de retroceso propia; Atrás alcanzaba la salida de
la actividad Android. Las sesiones se mantienen en memoria y no se restauran tras
recrear la aplicación.

## Comportamiento corregido

| Pantalla o estado | Acción de Atrás |
| --- | --- |
| Formulario administrativo abierto o en revisión | Cierra el formulario, descarta sus campos y vuelve a la sección sin enviar cambios |
| Sección administrativa sin formulario | Vuelve al inicio administrativo y conserva la sesión |
| Mi clave, cambio voluntario | Vuelve al inicio administrativo |
| Cambio obligatorio de clave | Mantiene el requisito; ofrece confirmar la salida sin permitir acceder a otras secciones |
| Inicio administrativo | Pregunta **¿Salir de Nivora?**; **Seguir en Nivora** mantiene el acceso y **Salir** confirma la salida |
| Acceso administrativo sin sesión | Vuelve al acceso de consulta de suministro |
| Historial u otra sección de consulta | Vuelve a Consumo actual conservando la sesión y los datos cargados |
| Consumo actual | Ofrece la misma confirmación antes de salir |
| Operación administrativa en curso | Espera su resultado; no descarta ni vuelve a enviar la operación |

El selector móvil actualiza su valor cuando el retroceso cambia la sección.
Los menús y diálogos abiertos conservan el manejo de Atrás de Flutter: primero
se cierra la ruta superpuesta. Al confirmar salir o al cerrar la app por otra vía,
el siguiente acceso puede requerir identificación. Los vencimientos y el cierre
explícito de sesión se conservan; no se guardan claves ni tokens en el dispositivo.

## Implementación y verificación

`NavegacionRetroceso` utiliza `PopScope` para interceptar el retroceso de la ruta
raíz. Cada pantalla decide su retorno local; solo una confirmación expresa llama
a `SystemNavigator.pop`. No se agregan rutas HTTP, dependencias ni migraciones.

Las pruebas simulan el retroceso del sistema, observan la pantalla resultante y
comprueban que no se llame a la salida nativa ni se cierre la sesión al navegar.
Once casos cubren secciones a 320/1200 px, sincronización del selector, formularios
con secretos, propuestas en revisión, cambio ya enviado, clave obligatoria, acceso
administrativo, consulta y salida confirmada. Los dos casos de retorno desde
Supervisión fallaron antes del cambio. La suite completa pasa con **674 pruebas**
y `flutter analyze` queda sin observaciones. Las capturas iniciales corresponden
a la versión anterior. Posteriormente, el usuario compiló el APK corregido (82,0 s)
y confirmó, tras actualizar el Samsung y efectuar la comprobación, que la sesión
se mantiene al usar Atrás. Esa confirmación cierra la revisión breve administrativa
del ajuste; no se presenta como una prueba física completa del área de consulta.

## Aplicación en el PC y Samsung

Si ya instalaste y comprobaste el APK corregido, la actualización de cierre solo
registra el resultado: copia los documentos sin repetir compilación ni instalación.
Las instrucciones siguientes sirven para aplicar por primera vez el ajuste.

1. Copia únicamente la carpeta `tecnologia` del ZIP dentro de la carpeta del proyecto,
   aceptando reemplazar. No copies los auxiliares del ZIP al repositorio.
2. Para generar el APK, los servicios pueden estar detenidos. En CMD:

```cmd
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-frontend
flutter build apk --debug
```

3. Instala el APK mediante ADB con `install -r`, usando el identificador o IP/puerto
   actual del Samsung. Conserva el puente `reverse tcp:8082 tcp:8082`; si reconectas
   el teléfono, repítelo. No hace falta ejecutar Gradle de nuevo para instalar.
4. **Antes de abrir Nivora e ingresar**, deben estar disponibles MySQL, empresa-agua
   (8081) y nivora-backend (8082), con su configuración habitual. No recompiles Java
   ni repitas las modificaciones de cuentas, tarifas, calendario o alertas.
5. Ingresa una vez con la cuenta principal, abre el formulario de alertas y pulsa
   Atrás: debe cerrarse sin guardar. Otro Atrás debe volver al inicio; desde ahí,
   otro Atrás muestra la pregunta. Elige **Seguir en Nivora** y verifica que la
   sesión continúe. Esta es la comprobación física breve del ajuste.

La siguiente compilación de Windows también incorpora el cambio compartido.
El APK no reemplaza el ejecutable de Windows; se compila cada plataforma cuando
se vaya a utilizar. No se hace commit ni push desde esta entrega.
