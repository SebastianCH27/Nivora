# Revisión 1: auditoría histórica y alcance de las consultas

Fecha: 3 de diciembre de 2026. Base del repositorio: `fd390b4`.
Actualiza la entrega inicial de interfaz administrativa.

## Evidencia recibida del PC

- El usuario compiló Windows y pasó las 648 pruebas de la entrega inicial.
- El acceso administrativo funcionó y la ficha de la cuenta mostró estado activo,
  permiso de gestión y ausencia de cambio de clave pendiente.
- Al solicitar auditoría apareció «No se pudo comprobar la respuesta administrativa.
  Actualiza la consulta».
- La ficha de cuenta también mostraba un rótulo de suministro que había quedado
  del contexto de otra sección.

## Causa y corrección

`RepositorioAdministradoresJdbc.crearPrimero` registra `CREACION_INICIAL` con
`actor_usuario = NULL`. La consulta de auditoría conserva ese valor. El esquema
OpenAPI `EventoAuditoria.actorUsuario` declaraba solamente texto, y el contrato
Flutter rechazaba esa respuesta legítima. La prueba HTTP de regresión reprodujo
el mismo mensaje antes de la corrección.

El contrato ahora permite **texto o null**, manteniendo el campo obligatorio y
rechazando números, booleanos, listas y objetos. Se regeneró el contrato Flutter.
La pantalla presenta **Sin actor registrado** para ese valor, conservando todos
los eventos y sin atribuir la creación inicial a otra persona.

`SolicitudAdministrativa` ahora conserva el código de suministro únicamente cuando
la ruta contiene `{codigo}`. Las cuentas, auditoría, clave propia y configuración
global dejan de heredar el rótulo de una consulta anterior. Las rutas que sí
trabajan por suministro mantienen su código.

## Validación de desarrollo

- Siete pruebas nuevas: evento histórico sin actor, rechazo de tipos incorrectos
  o campo ausente, separación de contextos, conservación del suministro real,
  HTTP 200 de auditoría, presentación sin actor y navegación de accesos a cuenta.
- Suite completa: **655 pruebas correctas**.
- Analizador: **sin observaciones**.
- JSON OpenAPI y contrato generado revisados con la nueva huella de origen.

Esta revisión se comprobó en Linux con Flutter 3.50.0 y Dart 3.14.0. La entrega
inicial se había comprobado con Flutter 3.50.1/Dart 3.14. La confirmación visual
posterior en el PC se recoge al final de este documento.

## Aplicar en el PC

1. Cierra la aplicación Nivora. Los servicios pueden seguir ejecutándose.
2. Descarga de nuevo el ZIP de interfaz administrativa, **revisión 1**. Copia su
   carpeta `tecnologia` dentro de `C:\Users\HP\Desktop\Nivora` y acepta reemplazar.
3. Desde CMD, ejecuta uno por uno:

```bat
cd /d C:\Users\HP\Desktop\Nivora\tecnologia\nivora-frontend
flutter analyze
flutter test
flutter build windows --debug
```

La prueba debe mostrar **655**, no 648, para identificar que se aplicó esta
revisión. La entrega modifica Flutter, el contrato OpenAPI y documentación;
no modifica las clases Java ni necesita migración o reconstrucción del JAR.
No se debe repetir la inicialización administrativa para corregir este problema.

4. Abre el ejecutable recién compilado, entra en administración con tu cuenta
   existente y vuelve a **Administradores → Ver cuenta → Ver auditoría**.
5. Comprueba que se muestren los eventos, incluido el inicial sin actor registrado,
   y que la ficha de cuenta ya no muestre un rótulo de suministro ajeno.

Las cuentas, claves y filas de auditoría existentes se conservan. El resultado
de esta comprobación física se registra a continuación.

## Confirmación posterior en el PC

El 3 de diciembre de 2026 el usuario compartió la auditoría abierta sin error,
con 20 eventos en la página. El primero mostraba **Sin actor registrado** y la
ficha conservaba únicamente el contexto de su cuenta. La consulta de accesos
al suministro también abrió correctamente. La revisión 2 cambia la visualización
del DNI por una decisión funcional posterior del responsable del proyecto;
no revierte la corrección de auditoría.
