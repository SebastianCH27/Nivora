# DNI completo en la consulta administrativa de accesos

Fecha: 3 de diciembre de 2026. Revisión 2 de la entrega administrativa.
Base: `fd390b4bc782c3f0855b20689ef9c936ccc7848b`, con las correcciones de auditoría
y alcance de la revisión 1 incluidas.

## Comportamiento

A petición del responsable del proyecto, los administradores con el permiso
`CONSULTAR_ACCESOS` ven el DNI completo que se utilizó en cada acceso. El servidor
ya guardaba ese valor; la consulta SQL anterior retenía solo los dos últimos
dígitos. Ahora entrega `dni` como texto de exactamente ocho dígitos. La pantalla
muestra **DNI** y conserva posibles ceros iniciales.

El backend exige una sesión administrativa válida y el permiso existente. Las
cuentas con cambio de clave pendiente carecen del permiso; una cuenta desactivada
no puede autenticarse. Los tokens de consulta tampoco autorizan esa ruta. Se
mantienen `Cache-Control: no-store`, la paginación y el alcance por suministro.
El dato de dominio usa `Dni`, cuyo `toString()` no expone su valor.

No se añaden permisos ni se cambia el indicador de gestión de administradores:
`CONSULTAR_ACCESOS` permite esta consulta también a los administradores que no
gestionan otras cuentas. La respuesta omite claves y tokens.

## Compatibilidad y despliegue

El campo `dniEnmascarado` se sustituye por `dni` en el contrato OpenAPI y en el
cliente. Esta entrega exige actualizar ambos módulos a la vez. Un cliente viejo
con validación estricta rechazará la respuesta nueva. No se modifica MySQL:
`sesiones_consulta.dni_utilizado` ya contiene el dato de los accesos anteriores.

1. Cierra la ventana de Nivora y detén **solo nivora-backend (8082)** con Ctrl+C
   en su consola. Empresa-agua puede continuar ejecutándose.
2. Copia la carpeta `tecnologia` del ZIP de revisión 2 dentro de
   `C:\Users\HP\Desktop\Nivora` y acepta reemplazar archivos.
3. En CMD, compila el backend:

```bat
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-backend
mvnw.cmd clean verify
```

4. En otra CMD, comprueba y compila Flutter:

```bat
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-frontend
flutter analyze
flutter test
flutter build windows --debug
```

5. Inicia el backend con el procedimiento habitual. El script que mantiene
   Android y Windows habilitados es:

```bat
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-backend
powershell -NoProfile -STA -ExecutionPolicy Bypass -File herramientas\IniciarConNotificacionesWindows.ps1
```

Utiliza los archivos de configuración y credenciales que ya tenías preparados;
no los copies al proyecto ni los compartas. Comprueba el backend desde otra CMD:

```bat
curl.exe -i --max-time 20 "http://127.0.0.1:8082/actuator/health"
```

6. Abre el ejecutable Windows recién compilado, entra con tu cuenta administrativa
   y consulta **Suministros y accesos → Consultar accesos**. La fila debe mostrar
   **DNI: ocho dígitos**, con las mismas fechas de los accesos existentes.

## Validación

Se añadió una prueba integrada de autorización real y se actualizaron las pruebas
de paginación y del flujo administrativo. Flutter tiene cinco casos nuevos para
DNI de ocho dígitos, rechazo de datos incompletos, permisos, transporte HTTP y
presentación a 320 y 1200 px. Solo se usan identidades ficticias en las pruebas.
Los resultados definitivos se recogen en `validacion-interfaz-administracion.md`.
El usuario confirmó la recompilación nativa del backend con 831 pruebas aprobadas,
el análisis Flutter limpio, 660 pruebas y build Windows correcto en esta revisión.
La consulta mostró el DNI completo en los accesos históricos. La revisión 3
posterior conserva esta corrección y suma tres pruebas de Supervisión (663 en
desarrollo). El cierre documental no exige volver a compilar.
