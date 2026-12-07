# Nivora

## Datos académicos

- **Estudiante:** Sebastián Adán Cahuín Huamán.
- **Asignatura:** IS-488 — Arquitectura de Software.
- **Docente:** Ing. Lizbeth Jaico Quispe.
- **Universidad:** Universidad Nacional de San Cristóbal de Huamanga.
- **Semestre:** 2026-II.

## Descripción del curso

El curso aborda la organización y estructura de los sistemas de software,
sus componentes y las decisiones que permiten atender requisitos de
seguridad, rendimiento, disponibilidad y mantenibilidad.

## Expectativas del estudiante

Espero aprender a estructurar un proyecto de software y justificar
sus decisiones arquitectónicas. También quiero mejorar el uso de Git
y GitHub para registrar los avances y mantener organizada la documentación
junto con el código.

## Proyecto

**Nivora: Sistema para el monitoreo del consumo de agua potable.**

Nivora permitirá consultar el consumo de agua desde celulares Android. Mostrará el consumo acumulado,
su costo estimado, una proyección mensual, el historial y las estadísticas.

También permitirá consultar los recibos mensuales y recibir notificaciones
en el dispositivo sobre consumo elevado y disponibilidad del recibo.

Durante esta primera etapa se utilizará una API simulada que represente
al sistema de la empresa de agua. La capacidad del sistema se evaluará
mediante pruebas con 5000 usuarios simultáneos.

El proyecto se desarrollará progresivamente siguiendo las guías
del curso de Arquitectura de Software.

## Caso de estudio

La descripción del problema, el funcionamiento y el alcance inicial
se encuentran en [Caso de estudio de Nivora](docs/01-analisis-de-sistema/00-caso-de-estudio.md).

## Implementación actual

El servicio de la **Empresa de Agua** está implementado con Java 21,
Spring Boot y MySQL. Proporciona las consultas de consumo actual,
historial mensual, recibos y tarifas.

Sus instrucciones se encuentran en
[Empresa de Agua](tecnologia/empresa-agua/README.md).

El [backend propio de Nivora](tecnologia/nivora-backend/README.md) también
está implementado con Java 21, Spring Boot y MySQL. Incorpora sesiones de
consulta y administrativas, almacenamiento local, cálculos de consumo,
tarifas, proyecciones, recibos, alertas y entrega por FCM. Conserva también
el adaptador independiente Web Push del backend; no se entrega un cliente web.

La [aplicación Flutter](tecnologia/nivora-frontend/README.md) se entrega solo
para celulares Android, con las vistas de consulta y administración. El alcance
se registra en [ADR-006](docs/decisiones/ADR-006-solo-android.md).
El responsable comprobó la recepción técnica en Samsung/Windows y el recorrido
administrativo, incluida la conservación de sesión con Atrás en el Samsung.

Los resultados que siguen pertenecen a versiones anteriores al retiro de Windows.
No se atribuyen al APK Android ajustado.

La revisión integrada del 3 de diciembre de 2026 sobre `796ce4e` aprobó:

| Componente | Regresión nueva |
| --- | ---: |
| Empresa de Agua | 75 pruebas |
| Backend de Nivora | 831 pruebas |
| Flutter | 674 pruebas; análisis limpio |

La cobertura de líneas Dart incluida en LCOV es **94,54 %** (4.189/4.431).
El [balance integrado](docs/05-validacion-final/revision-796ce4e.md) y la
[matriz vigente RF/EQ/RC](docs/05-validacion-final/matriz-validacion-integrada.md)
conservan el alcance de esos resultados. La evaluación propuesta con cinco
participantes no se realizó; se registra la revisión funcional del responsable.
El [registro de cierre](docs/05-validacion-final/recorridos-pendientes.md) confirma
el bundle Windows actual y el [aviso automático de recibo en Windows](docs/05-validacion-final/aviso-automatico-windows-2026-12-03.md),
visible a las 15:27 Lima y aceptado por WNS en un intento. El recibo DEMO y sus
entregas se retiraron después. La revisión funcional acordada queda cerrada con
las evidencias existentes y los límites expresos de usabilidad, equivalencia y
rendimiento; no requiere repetir los recorridos ya comprobados.

La [revisión del bloque 9](tecnologia/nivora-backend/documentacion/verificacion-final-backend.md)
consolidó la regresión de 562 pruebas y la evidencia de carga con 5000
sesiones durante 30 minutos en el entorno descrito. La
[matriz de requisitos](tecnologia/nivora-backend/documentacion/matriz-requisitos-backend.md)
identifica el alcance comprobado y las funciones y evaluaciones pendientes.
La ampliación de [lecturas de intervalo](tecnologia/nivora-backend/documentacion/lecturas-intervalo.md)
se complementa con la [comparación de costos](tecnologia/nivora-backend/documentacion/comparacion-costos.md):
la regresión de esa entrega tiene 632 pruebas aprobadas. La corrección de
[sincronización de tarifas](tecnologia/nivora-backend/documentacion/sincronizacion-tarifas.md)
incorpora y refresca automáticamente las tarifas de los suministros registrados,
conserva los historiales ante fallos y eleva la regresión a 656 pruebas aprobadas.
El [cierre de validación previo al frontend](tecnologia/nivora-backend/documentacion/cierre-validacion-backend.md)
comprueba HTTPS, contratos externos, sustitución de adaptadores y escalabilidad
controlada con ocho consultas. Ese cierre histórico tuvo 760 pruebas del
backend y 75 de la Empresa de Agua aprobadas, antes de implementar el frontend.
Las mediciones de carga conservan su versión y entorno; no son una medición
nueva del binario actual ni una certificación de un despliegue público.

La base de Node.js y el boilerplate se conservan como material
de los laboratorios iniciales.

## Arquitectura vigente

- [Clean Architecture en Java](docs/02-arquitectura-software/enfoque-arquitectonico.md).
- [Contenedores C4](docs/04-modelo-c4/Nivel2-DiagramadeContenedores.md) y [código de lecturas](docs/04-modelo-c4/Nivel4-DiagramadeCodigo.md).
- [Decisión de tecnología vigente](docs/decisiones/ADR-005-stack-java-flutter.md).

## Documentación y automatización

El [punto 4](docs/06-documentacion-automatizacion/README.md) reúne la
[guía de ejecución](docs/06-documentacion-automatizacion/guia-ejecucion.md),
el [manual de uso](docs/06-documentacion-automatizacion/manual-usuario.md)
y la [verificación local/Jenkins](docs/06-documentacion-automatizacion/automatizacion.md).
El orquestador comprueba los tres componentes y permite builds debug opcionales.
La [ejecución real #1 de Jenkins en Windows](docs/06-documentacion-automatizacion/cierre-jenkins-35c690d.md)
terminó con **SUCCESS** el 3 de diciembre de 2026 sobre `35c690d`: 75 pruebas de
Empresa, 831 del backend y 674 Flutter, 1.580 en total, con análisis aprobado.
La cobertura Dart de esta ejecución fue **94,58 %** (4.191/4.431); el 94,54 %
del corte integrado anterior conserva su fecha y entorno. La ejecución inicial quedó registrada con evidencia real. El
[complemento del bloque 4](docs/06-documentacion-automatizacion/complemento-bloque4.md)
actualiza los diagramas al código Java/Flutter, añade seguimiento SCM y mide
cobertura Java con JaCoCo. La
[ejecución Windows sobre `26eb510`](docs/06-documentacion-automatizacion/validacion-jenkins-26eb510.md)
aprobó 1.580 pruebas el 5 de diciembre: 88,73 % de cobertura del backend
y 94,58 % de Flutter. El
[cierre del bloque 4](docs/06-documentacion-automatizacion/cierre-bloque4-7776cbb.md)
confirma el disparo por SCM y SUCCESS sobre `7776cbb`, con 88,71 % de líneas
del backend en esa ejecución automática y 94,58 % de Flutter. Los resultados
manuales conservan su propia evidencia. Siguen **5. Distribución** y **6. Diseño final**,
como etapas separadas; el logo, icono definitivo y presentación general
corresponden a diseño final.

El [bloque 5 de distribución](docs/07-distribucion/README.md) ya cuenta con un APK
Android release con firma propia y conexión HTTPS por ngrok para la presentación.
La [validación Android](docs/07-distribucion/validacion-android-ed9da2f.md)
registra su compilación en Windows, instalación, funcionamiento y avisos visibles
con la app abierta y después de retirarla de Recientes. La entrega Windows se retira por decisión del responsable. Falta verificar
el ajuste Android, compilar el APK 1.0.1+2 con la misma firma y comprobarlo en
el celular. El diseño final conserva su etapa posterior.


## Dependencias del laboratorio inicial (histórico)

- **Express 5.3.0:** dependencia del servidor del laboratorio inicial.
- **nodemon 3.1.14:** herramienta de desarrollo para reiniciar el servidor.

## Revisión del laboratorio inicial (histórico)

En ese corte histórico, `npm audit --omit=dev` reportó cero vulnerabilidades
en las dependencias de producción.

Ese corte registró un aviso de seguridad de `braces`,
dependencia indirecta de nodemon.

Referencia: https://github.com/advisories/GHSA-vfj7-8cjw-p6xm

## Evidencias del laboratorio 01

### Verificación de versiones

![Versiones de las herramientas](docs/img/01-versiones.png)

### Configuración de Git

![Identidad de Git y rama inicial](docs/img/02-identidad-git.png)

### Creación del proyecto y estructura base

![Proyecto y estructura de Nivora](docs/img/03-estructura.png)
