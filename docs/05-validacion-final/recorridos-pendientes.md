# Registro de cierre de los recorridos puntuales

> **Alcance actualizado:** Nivora se entrega solo para celulares Android. Los resultados de Windows de este documento son antecedentes de una plataforma retirada; no son instrucciones ni validaciones de la versión actual. Véase [ADR-006](../decisiones/ADR-006-solo-android.md).


Corte: 3 de diciembre de 2026, America/Lima. Fuentes revisadas: `796ce4e`.
La revisión funcional acordada con el responsable queda cerrada. Se conservó la
evidencia existente y se realizó únicamente la comprobación física que faltaba.
No quedan recorridos adicionales solicitados para este cierre.

El nombre histórico de este archivo se conserva para mantener los enlaces de
la primera entrega. Sus estados finales son los siguientes.

| Caso | Resultado final | Alcance |
| --- | --- | --- |
| VF-00: Windows con el código actual | Confirmado | Build correcto en 41,5 segundos y aplicación abierta. |
| VF-01: aviso automático nuevo | Aprobado en Windows; dato DEMO retirado | Recibo de septiembre almacenado; aviso generado por Nivora a las 15:27:10.599345 Lima, WNS aceptada en un intento y presentación Win+A a las 15:27. |
| VF-02: reintento administrativo | Evidencia existente conservada | Ejecución, recuperación y unicidad en pruebas integradas; programación manual confirmada. No se repitió otra captura operativa correlacionada. |
| VF-03: equivalencia PC/Samsung | Evidencia histórica y límite conservados | Octubre de 2026 coincide en 5637 L (5,637 m³), junto con pruebas del contrato compartido. No se realizó un nuevo cotejo físico completo de todos los campos. |

## VF-00. Compilación y receptor Windows

El responsable generó el bundle actual con `flutter build windows --debug`,
correcto en 41,5 segundos. La captura del 3/12 a las 14:57 Lima muestra permiso
concedido, preferencia activa y receptor registrado desde las 03:13 Lima.
El APK corregido ya había sido instalado y comprobado en Samsung: Atrás conserva
la sesión. La actualización de estos documentos no requiere compilar de nuevo.

## VF-01. Aviso automático y limpieza

Antes del caso, una consulta comparó ambas bases: octubre y noviembre tenían
los mismos números de recibo, y septiembre no existía en ninguna. Se añadió
solo a `nivora.recibos` el recibo ficticio `DEMO-AUTO-202609-13100390`, con periodo
`2026-09-01`, consumo/importes cero y disponibilidad válida al 3 de diciembre.

Con MySQL, Empresa de Agua y backend activos, se indicó cerrar Nivora con la X.
Los procesos del backend generaron el aviso y su cola sin insertar notificaciones
ni entregas manualmente. El responsable compartió la captura Win+A y la consulta
que correlacionó recibo, aviso y entrega Windows. El [registro del caso](aviso-automatico-windows-2026-12-03.md)
conserva el resultado y sus límites: se prueba la generación desde recibo ya
almacenado, sin presentar ese dato controlado como nueva importación de Empresa
ni como otra recepción física automática en Samsung.

Para limpiar se indicó detener solo el backend. Se retiraron el aviso y el
recibo DEMO; la consulta conservó octubre y noviembre. Tras corregir la selección
de base con `USE nivora;`, se retiró una entrega WNS, una FCM y cero Web Push,
sin errores. Receptores y preferencias permanecieron sin escrituras de limpieza.

## Evidencia reutilizada y reservas

Los reintentos ya tienen pruebas integradas de ejecución, recuperación y
control de duplicados en la regresión nueva de 831 pruebas del backend. La
programación manual fue confirmada. No se declara otra observación física del
ciclo posterior ni se exige repetirla para cerrar esta revisión funcional.

El contrato compartido y los registros PC/Samsung ya aportan una coincidencia de
un mes terminado. No se transforma esa evidencia en un cotejo físico nuevo de
consumo actual, costos, proyección y todos los recibos en esta versión. EQ-09
mantiene ese alcance parcial en la matriz.

La recepción técnica con procesos ausentes antes del envío y la apertura al
pulsar ya estaban comprobadas en los dos dispositivos. El nuevo recibo aporta
la generación automática y la presentación Windows; no repitió lista de procesos
ni apertura. Alerta de consumo y FCM conservan pruebas automatizadas y recepción
técnica previa, sin atribuirles una captura física automática no recibida.

## Usabilidad y cierre

El responsable decidió continuar con su revisión funcional en PC y Samsung,
sin incorporar la evaluación propuesta con cinco participantes. No se presenta
un estudio con participantes ni una tasa 4/5 acreditada. La carga conserva su
versión y entorno históricos; no se repitió en esta auditoría.

Los resultados, reservas y referencias están en la [matriz integrada](matriz-validacion-integrada.md)
y el [balance de revisión](revision-796ce4e.md). No se cambian los requisitos
originales ni se certifica despliegue público, instalación firmada o disponibilidad
continua de los proveedores por cerrar esta revisión.
