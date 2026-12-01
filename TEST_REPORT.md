# Informe de validación - PixelStack ARPG

## Contexto del entorno

Godot 4.x **no es ejecutable** en este entorno de desarrollo (el binario disponible no carga: `unexpected e_type`; no hay paquete Godot en el repositorio Linux; no hay export templates de Android). Java 21 y D8 están presentes pero son insuficientes sin el motor Godot.

Por tanto:
- El parseo de escenas (`.tscn`) y de scripts (`.gd`) **no se pudo ejecutar**.
- El prototipo **no se pudo ejecutar** en el editor ni en dispositivo.
- La exportación e instalación del APK Android **no se pudo realizar**.
- Las mediciones reales de FPS / frame time / memoria en dispositivo **no se pudieron obtener**.

Todos los criterios que requieren ejecución se marcan como **BLOCKED**. No se inventan resultados de ejecución, rendimiento o instalación.

## Leyenda de estados

- **PASS:** ejecutada y aprobada (requiere Godot ejecutable; actualmente ninguna).
- **FAIL:** ejecutada y fallida.
- **BLOCKED:** no pudo ejecutarse por limitación del entorno (sin Godot ejecutable).
- **NOT RUN:** todavía no ejecutada.

## Criterios de aceptación (AC01–AC27)

| ID | Criterio | Estado | Comentario |
|----|----------|--------|------------|
| AC01 | Inicio: escena jugable carga sin error crítico | BLOCKED | Requiere Godot ejecutable para cargar `TestWorld.tscn`. |
| AC02 | Movimiento: control estable | BLOCKED | Requiere ejecución del Player. |
| AC03 | Touch: joystick y botones funcionan | BLOCKED | Requiere dispositivo Android / emulación táctil. |
| AC04 | Multitouch: movimiento y acciones simultáneas | BLOCKED | Requiere dispositivo Android. |
| AC05 | Cámara: sigue y rota correctamente | BLOCKED | Requiere ejecución de CameraController. |
| AC06 | Colisión: no atraviesa el terreno | BLOCKED | Requiere física y ejecución. |
| AC07 | Ataque: daño correctamente aplicado | BLOCKED | Requiere ejecución de CombatController. |
| AC08 | Combo: tres golpes encadenables | BLOCKED | Requiere ejecución del combo. |
| AC09 | Esquiva: desplazamiento y cooldown | BLOCKED | Requiere ejecución de esquiva. |
| AC10 | Salud: HP y HUD sincronizados | BLOCKED | Requiere ejecución de Health + HUD. |
| AC11 | Enemigo: IA funcional | BLOCKED | Requiere ejecución de Goblin. |
| AC12 | Navegación: obstáculos manejados correctamente | BLOCKED | Requiere NavigationAgent3D en ejecución. |
| AC13 | Muerte: estado y desaparición correctos | BLOCKED | Requiere ejecución de muerte. |
| AC14 | Respawn: reaparición funcional | BLOCKED | Requiere ejecución de respawn. |
| AC15 | Cofre: interacción y recompensa | BLOCKED | Requiere ejecución de Chest. |
| AC16 | XP: XP correctamente acumulada | BLOCKED | Requiere ejecución de progresión. |
| AC17 | Nivel: subida de nivel funcional | BLOCKED | Requiere ejecución de progresión. |
| AC18 | PixelStack: experimento visual funcional | BLOCKED | Requiere ejecución de PixelStackDemo. |
| AC19 | Laboratorio: parámetros modificables | BLOCKED | Requiere ejecución del laboratorio. |
| AC20 | Presets: Low/Medium/High funcionales | BLOCKED | Requiere ejecución de ajustes. |
| AC21 | HUD: adaptable a pantalla | BLOCKED | Requiere ejecución en dispositivo/resoluciones. |
| AC22 | Pausa: pausa y reanudación | BLOCKED | Requiere ejecución de PauseMenu. |
| AC23 | Android: APK exportado | BLOCKED | Sin Godot ejecutable ni export templates Android. |
| AC24 | Instalación: instalable si hay dispositivo | BLOCKED | Depende de AC23 y dispositivo. |
| AC25 | Rendimiento: resultados registrados | BLOCKED | Sin dispositivo ni Godot ejecutable. |
| AC26 | Robustez: casos principales no bloquean | BLOCKED | Requiere ejecución. |
| AC27 | Documentación: README y reporte actualizados | PASS | README, CHANGELOG, TEST_REPORT y LICENSES entregados. |

## Pruebas del plan (P01–P13)

| ID | Prueba | Estado | Comentario |
|----|--------|--------|------------|
| P01 | Inicio: proyecto inicia, sin errores críticos, escena correcta, HUD visible | BLOCKED | Requiere Godot ejecutable. |
| P02 | Movimiento: joystick, diagonal, rotación, colisiones, idle, multitouch | BLOCKED | Requiere ejecución. |
| P03 | Cámara: seguimiento, rotación, sensibilidad, colisión, sin clipping | BLOCKED | Requiere ejecución. |
| P04 | Combate: ataque, hitbox, daño, combo, cooldown, reset | BLOCKED | Requiere ejecución. |
| P05 | Esquiva: dirección, cooldown, colisión, recuperación, sin bloqueo | BLOCKED | Requiere ejecución. |
| P06 | Enemigo: detección, chase, navegación, ataque, daño, muerte | BLOCKED | Requiere ejecución. |
| P07 | Salud: HP correcto, HUD, muerte, respawn, protección post-hit | BLOCKED | Requiere ejecución. |
| P08 | Interacción: prompt, cofre, recompensa, no duplicación, estado abierto | BLOCKED | Requiere ejecución. |
| P09 | Progresión: XP, nivel, aumento atributos, UI | BLOCKED | Requiere ejecución. |
| P10 | Pixel Stacking: modo volumétrico, pixelado, híbrido, parámetros, estabilidad, rendimiento | BLOCKED | Requiere ejecución. |
| P11 | Android: exportación, instalación, arranque, controles, resolución, safe areas, pausa | BLOCKED | Requiere Godot + templates + dispositivo. |
| P12 | Rendimiento: reposo, caminar, combate, carga, picos, presets | BLOCKED | Requiere dispositivo. |
| P13 | Robustez: spam ataque/esquiva, pulsaciones simultáneas, enemigos fuera de rango, muerte durante animación, respawn, pausa, interacción repetida, cambio de preset | BLOCKED | Requiere ejecución. |

## Verificación estática realizada (manual, sin Godot)

- `project.godot`: revisado manualmente; contiene nombre, versión, escena principal, renderer, InputMap completo, autoloads y metadatos Android.
- GDScript: revisado sintácticamente por el agente (Godot 4.x: `@export`, `@onready`, `signals`, `await`, `match`, `CharacterBody3D`, `NavigationAgent3D`, `Area3D`, `CanvasLayer`, `Control`). No se pudo pasar por el parser de Godot.
- Escenas `.tscn`: escritas a mano en formato Godot 4 (`[gd_scene]`, `[node]`, `[ext_resource]`, `[resource]`). No se pudo validar con Godot.
- Shaders `.gdshader`: escritos para Godot 4 (rendering_mode spatial, vertex/fragment/light). No se pudo validar.

## Próximos pasos para completar la validación

1. Disponer de Godot 4.x estable ejecutable con export templates Android.
2. Abrir el proyecto en Godot y ejecutar "Proyecto → Ejecutar" para validar parseo y escenas (P01).
3. Correr cada prueba P02…P13 en dispositivo/emulador y registrar PASS/FAIL con capturas y métricas reales.
4. Exportar APK Debug y Release (AC23, AC24).
5. Actualizar TEST_REPORT.md con estados reales y eliminar las marcas BLOCKED a medida que se ejecuten.
