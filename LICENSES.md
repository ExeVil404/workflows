# Licencias y recursos - PixelStack ARPG

## Código fuente

El código fuente del proyecto (GDScript, shaders, project.godot) es obra original creada para este prototipo.

## Recursos gráficos y de audio

Todos los recursos utilizados son originales, de uso libre apropiado o creados mediante primitivas y materiales de Godot:

- Modelos 3D: generados con primitivas de Godot (MeshInstance3D con BoxMesh, SphereMesh, CapsuleMesh, PlaneMesh, etc.) y materiales de Godot (StandardMaterial3D, ShaderMaterial). No se utilizan modelos externos.
- Texturas: no se incluyen texturas externas; los materiales usan colores planos y parámetros de shader.
- Animaciones: AnimationPlayer sobre nodos provisional (transformaciones, visibilidad, escala). No hay archivos de animación externos.
- Audio: no se incluyen archivos de audio externos; el sistema está preparado para añadir `AudioStreamPlayer` y `AudioStream` cuando se disponga de recursos libres.
- Fuentes de UI: fuente por defecto de Godot (font de la interfaz del motor).

## Shaders

Los archivos en `shaders/` son obra original escrita en Godot Shading Language para Godot 4.x.

## Godot Engine

El proyecto está diseñado para Godot 4.x, cuya licencia es MIT. Godot no está incluido en este repositorio; debe obtenerse separadamente de godotengine.org.

## Aviso

No se afirman licencias de terceros porque no se incluyen recursos de terceros. Si se añaden recursos externos en el futuro, documentar aquí su autor, origen y licencia.
