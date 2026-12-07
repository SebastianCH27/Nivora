# Balance de validación integrada: 796ce4e

> **Alcance actualizado:** Nivora se entrega solo para celulares Android. Los resultados de Windows de este documento son antecedentes de una plataforma retirada; no son instrucciones ni validaciones de la versión actual. Véase [ADR-006](../decisiones/ADR-006-solo-android.md).


Fecha: 3 de diciembre de 2026, America/Lima.
Versión: `796ce4ed13fecac54c93d6f9c1a0119608810744`.
La regresión técnica y la revisión funcional acordada con el responsable quedan
cerradas con los resultados descritos. El aviso automático de recibo en Windows
se confirmó y el dato DEMO se retiró. Este cierre conserva las reservas de
alcance; no declara cumplidos todos los escenarios de calidad ni sustituye los
requisitos originales.

## Regresión nueva de esta versión

| Componente | Ejecución | Pruebas | Fallos / errores / omitidas |
| --- | --- | ---: | --- |
| Empresa de Agua | clean verify | 75, en 7 clases | 0 / 0 / 0 |
| Backend Nivora | clean verify | 831, en 47 clases | 0 / 0 / 0 |
| Flutter | test --coverage | 674 | Sin fallos; All tests passed |
| Flutter analyze | Análisis completo | No aplica | Sin observaciones |
| Total de pruebas | Tres suites | 1.580 | Aprobadas |

Las ejecuciones son nuevas sobre la versión indicada, en Linux. Java 21 utiliza
ECJ 3.38.0 mediante un POM temporal y Mockito como agente; el POM original no se
modifica. Las pruebas usan H2, fuentes HTTP locales, relojes y datos controlados.
No accedieron al MySQL de la laptop ni enviaron avisos reales a Google/Microsoft.
Flutter usa 3.50.0/Dart 3.14.0 y conserva el lockfile del proyecto.

Los totales por clase, huellas de las fuentes/dependencias y de los registros de
consola se conservan en [regresion-796ce4e.json](evidencias/regresion-796ce4e.json).
Los registros completos no se incluyen para evitar trasladar configuración del
entorno; el resumen conserva únicamente datos técnicos seleccionados.

## Cobertura Dart actual

| Medida LCOV | Resultado |
| --- | ---: |
| Archivos incluidos | 31 |
| Líneas ejecutables incluidas | 4.431 |
| Líneas cubiertas | 4.189 |
| Líneas sin cubrir | 242 |
| Cobertura de líneas | 94,54 % |

El [LCOV de esta ejecución](evidencias/cobertura-flutter-796ce4e.lcov.info)
contiene rutas relativas a `tecnologia/nivora-frontend`. El JSON detalla cada
archivo y sus líneas sin cubrir. Esta cobertura no mide ramas, Java, Kotlin,
C++, comportamiento del sistema operativo ni archivos no incluidos en LCOV.
No constituye por sí sola una validación funcional completa.

La medición anterior de 98,88 % pertenecía a otra versión y a otro conjunto de
líneas. El código instrumentado actual incluye administración y receptores;
la cifra que corresponde a este corte es 94,54 %. No se excluyeron esos archivos
para elevar el resultado. Hay líneas sin cubrir en formularios, presentación,
recepción nativa y rutas de control/error; el informe las conserva. Los requisitos
originales no establecen un porcentaje mínimo numérico de cobertura.

## Evidencia física conservada

- Samsung: avisos técnicos con la app abierta, en segundo plano y sin su proceso
  antes del envío; recepción y apertura confirmadas según su registro del 2/12.
- Windows: aviso técnico integrado con app y receptor ausentes antes del envío,
  apertura al pulsarlo y retirada consultada, según el registro del 3/12.
- Administración en Windows: alta, cambio de clave, permisos, estado, auditoría,
  restablecimiento, tarifas, calendario y alertas; cuenta de prueba cerrada.
- Samsung: ingreso administrativo, incidencias, formulario y confirmación posterior
  de que Atrás conserva la sesión con el APK corregido.

Son comprobaciones de los recorridos y dispositivos descritos. Posteriormente
el usuario confirmó el build Windows correcto en 41,5 segundos y abrió el bundle
actual. La captura del 3/12 a las 14:57 Lima muestra permiso concedido, preferencia
activa y receptor registrado en el servidor desde las 03:13 Lima. No requiere
repetir el registro ni el aviso técnico.

La recuperación de registros previos identifica octubre de 2026 con 5637 L
(5,637 m³) en Windows y S22. Esa coincidencia ya existe y se conserva como
antecedente; no demuestra un cotejo completo de todos los campos en la versión
actual.

La comprobación adicional del 3/12 confirmó un [aviso automático de recibo en
Windows](aviso-automatico-windows-2026-12-03.md): recibo DEMO de septiembre,
generación registrada a las 15:27:10.599345 Lima, cola WNS `ACEPTADA` en un intento
y presentación visual a las 15:27. Se insertó solo el recibo almacenado; las filas
de aviso y entrega se crearon por los procesos de Nivora. No se presenta como
otra prueba de importación desde Empresa de Agua. La limpieza posterior retiró
el recibo, el aviso y sus entregas, conservando octubre y noviembre.

## Alcance de usabilidad elegido por el responsable

El responsable decidió continuar con la revisión funcional realizada en su PC y
Samsung y no incorporar la evaluación propuesta con cinco participantes a esta
revisión. Se registra esa decisión sin modificar la propuesta original: no hay
resultados de cinco personas, ni una tasa 4/5 acreditada, ni una evaluación formal
con participantes completada. El estado de EQ-08 distingue ambos alcances.

## Cierre acordado y reservas de alcance

El [registro VF-00 a VF-03](recorridos-pendientes.md) confirma VF-00 y VF-01.
Para RF37 se conservan la programación manual y las pruebas integradas de
ejecución, recuperación y duplicados; no se pidió otra captura del ciclo manual.
Para EQ-09 se conservan el contrato compartido y la coincidencia histórica de
octubre PC/Samsung; no se afirma un cotejo físico completo de todos los campos
en esta versión. El responsable solicitó hacer únicamente la comprobación física
que faltaba y cerrar esta parte. Los complementos no realizados quedan expresos,
sin presentarlos como aprobados ni exigir otra repetición de tareas conocidas.

Este caso físico acredita recibo disponible por WNS. No se obtuvo otra captura
de alerta de consumo automática ni de entrega automática FCM. La captura nueva
no incluyó lista de procesos ni nueva apertura al pulsar; ambos comportamientos
conservan la evidencia técnica previa. No quedan recorridos adicionales pedidos
al responsable para este cierre funcional.

La carga de 5000 usuarios durante 30 minutos conserva su evidencia del montaje
medido el 19/11. No se ejecutó otra carga en esta auditoría y el resultado no se
atribuye al binario actual. Un despliegue con otros recursos necesita su propia
evaluación; tampoco se certifica instalación firmada ni distribución pública.

## Archivos de esta actualización

Esta entrega cambia documentación y evidencias seleccionadas. No modifica fuentes
Java/Dart, pruebas, dependencias, configuración, contratos HTTP ni migraciones.
Las fuentes revisadas siguen siendo los de 796ce4e aunque los documentos se
registren después en un commit nuevo. No requiere reinstalar el APK ya probado.
La compilación Windows ya fue confirmada por el usuario en 41,5 segundos. No se
solicita repetirla al actualizar estos documentos.
