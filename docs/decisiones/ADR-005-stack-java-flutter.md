# ADR-005: documentar la implementación Java, MySQL y Flutter

- **Estado:** Aceptado para el stack; el alcance Android/Windows de esta decisión
  fue sustituido por [ADR-006: solo Android](ADR-006-solo-android.md).
  La tabla siguiente describe el corte original, no las plataformas de entrega actuales.
- **Fecha del registro:** 2026-12-05.
- **Base revisada:** `b3a0df55e46a988a59bcdb9496adfcd149746c51`.

## Contexto y decisión

Los documentos iniciales seguían mostrando Node.js/Express, navegador,
repositorio JSON y sesiones en memoria. El desarrollo ya utiliza Java 21,
Spring Boot 4.1.2, MySQL y Flutter Android/Windows. Se actualizan las vistas
para que expliquen esa implementación y sus dependencias reales.

| Elemento | Implementación vigente |
| --- | --- |
| Backend propio | `tecnologia/nivora-backend`, monolito modular Java/Spring Boot. |
| Fuente simulada | `tecnologia/empresa-agua`, servicio Java/Spring Boot separado. |
| Persistencia | MySQL; bases `nivora` y `empresa_agua`; repositorios JDBC. |
| Cliente | Flutter/Dart para Android y Windows. |
| Identidad | Adaptador APIsPERU. |
| Entrega | FCM, WNS y adaptador Web Push. |
| Verificación | Maven Wrapper, PowerShell, Flutter y Jenkins. |

Se conservan las decisiones de monolito modular, Clean Architecture,
actualización independiente de las consultas y adaptadores externos.
Los contratos de Java sustituyen las clases base del prototipo. Las sesiones
Bearer y la persistencia JDBC sustituyen las descripciones del estado anterior.

## Consecuencias

Las vistas C4, diseño interno, ejemplos y fuentes PlantUML deben referirse al
código vigente. El prototipo inicial y las evidencias anteriores permanecen
como antecedentes identificados por su versión. Actualizar un documento no
convierte una medición histórica en una validación nueva.

La medida Java se obtiene con JaCoCo, separada del LCOV Dart. Jenkins conserva
los informes y comprueba cambios en `main` con seguimiento SCM. Su activación
real en el equipo del responsable se verifica tras aplicar y publicar esta
entrega; no se atribuye al Jenkins #1 histórico.
