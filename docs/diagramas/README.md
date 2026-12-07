# Fuentes de los diagramas vigentes

Fuentes actualizadas al alcance Android sobre `d4d68ba`. Los diagramas de
lecturas conservan su código; las vistas de cliente y entrega retiran Windows/WNS.
Las fuentes PlantUML no descargan includes ni recursos externos.
Las imágenes PNG y SVG se conservan en `docs/img` con los nombres enlazados
por los documentos. Los duplicados de clases/componentes mantienen enlaces
anteriores y muestran la misma selección de código vigente.

Para regenerar con Java y una distribución local de PlantUML:

```cmd
java -Djava.awt.headless=true -jar plantuml.jar -charset UTF-8 -tsvg -o ../img docs/diagramas/*.puml
java -Djava.awt.headless=true -jar plantuml.jar -charset UTF-8 -tpng -o ../img docs/diagramas/*.puml
```

El argumento `-o` se resuelve respecto a cada fuente. PlantUML 1.2026.6 y
Graphviz se usaron para esta entrega. Las clases muestran miembros relevantes;
las secuencias resumen colaboraciones y alternativas del código Java.
