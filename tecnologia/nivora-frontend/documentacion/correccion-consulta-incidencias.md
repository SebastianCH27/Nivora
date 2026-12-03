# Revisión 3: consulta de incidencias desde Supervisión

Fecha: 3 de diciembre de 2026. Base del repositorio: `fd390b4`.
Incluye las correcciones de auditoría y DNI administrativo de las revisiones anteriores.

## Fallo reproducido

En Windows, las consultas de lecturas y recibos funcionaron para el suministro
probado. Al pulsar **Consultar incidencias**, la pantalla mostró «Revisa el código,
el usuario o la revisión antes de consultar» y conservó el resultado de recibos.

El botón asignaba `incidencias` a `recurso`. Ese campo identifica los recursos de
reintento y solo admite `lecturas` o `recibos`. Por ello, el constructor de la
solicitud lanzaba `FormatException` antes de invocar al backend. El código de
suministro no era la causa. Además, ese estado inválido impedía otras consultas
hasta volver a seleccionar lecturas o recibos.

## Corrección y pruebas

El botón de incidencias deja de sobrescribir el recurso del reintento. Se
conserva la validación de los recursos admitidos. La consulta de incidencias
utiliza su propia operación y ruta; al completarse, sustituye el resultado anterior.

Tres pruebas nuevas reproducen el fallo y verifican la corrección:

- Lecturas → incidencias → lecturas → formulario de reintento de lecturas.
- Recibos → incidencias → recibos → formulario de reintento de recibos.
- Incidencias → tarifas en una pantalla de 320 px, sin bloquear la navegación.

Se comprueba el estado sin incidencias, la retirada de los datos anteriores y el
recurso del formulario de reintento, sin ejecutar una modificación real.
La ejecución de esta revisión quedó confirmada en Windows: Consultar incidencias
abrió correctamente un incidente histórico de recuperación ya resuelto, y el
recorrido administrativo continuó sin el error local anterior. La suite completa
de desarrollo pasó con 663 pruebas y análisis limpio. El cierre documental
posterior no cambia código y no requiere volver a compilar sobre la revisión 3.

## Aplicar sobre la revisión 2 ya instalada

1. Cierra únicamente la ventana de Nivora. Empresa-agua y el backend pueden
   continuar ejecutándose; esta revisión no cambia sus archivos respecto a la 2.
2. Descarga de nuevo el ZIP administrativo, revisión 3, y copia `tecnologia`
   dentro de `C:\Users\HP\Desktop\Nivora`, aceptando reemplazar archivos.
3. Ejecuta en CMD:

```bat
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-frontend
flutter analyze
flutter test
flutter build windows --debug
start "" "build\windows\x64\runner\Debug\nivora_frontend.exe"
```

La suite actual tiene **663 pruebas**. Entra en **Supervisión**, consulta primero
recibos y después **Consultar incidencias**. Deben mostrarse las incidencias
o el mensaje **Incidencias: sin registros.**, según los datos guardados.

Si se instala la interfaz por primera vez, también debe aplicarse el backend
de la revisión 2, incluido en este ZIP; consulta `dni-administrativo.md`.
