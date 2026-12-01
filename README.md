# PixelStack ARPG

Prototipo técnico jugable de ARPG 3D para Android construido en Godot 4.x con estética **Pixel Stacking**.

> **Estado del entorno de compilación:** Godot no es ejecutable en este entorno de desarrollo (el binario disponible no carga y no hay paquete Godot ni plantillas de exportación Android). Por ello se entrega el **código fuente completo del proyecto Godot** (scenes, GDScript, shaders, project.godot y documentación), pero la compilación, exportación de APK y ejecución en dispositivo están **bloqueadas** hasta que se disponga de un Godot 4.x estable ejecutable con export templates para Android.

---

## ¿Qué es este proyecto?

Un prototipo (vertical slice) de Action RPG en tercera persona que permite comprobar la viabilidad técnica, visual y de rendimiento de una estética Pixel Stacking en Godot 4.x para Android. Incluye:

- Escenario explorable (Bosque de prueba) con zona segura, camino, vegetación, rocas, área de combate, cofre y punto de respawn.
- Personaje controlable en tercera persona (CharacterBody3D) con máquina de estados: Idle, Move, Attack, Dodge, Hit, Dead.
- Cámara en tercera persona con seguimiento, rotación, ajuste vertical, colisión y suavizado.
- Controles táctiles Android: joystick virtual (izquierda), botones de ataque/esquiva/interacción (derecha), arrastre para rotación de cámara, multitouch.
- Combate cuerpo a cuerpo con hitbox, daño, cooldown y combo de 3 golpes.
- Esquiva con invulnerabilidad breve y cooldown.
- Enemigo Goblin con IA (Idle, Patrol, Detect, Chase, Attack, Hit, Dead) y NavigationAgent3D.
- Salud, daño, muerte, respawn e invulnerabilidad post-hit.
- Interacción y cofre con recompensa.
- Progresión XP/nivel con aumento de HP máximo y HUD.
- Laboratorio comparativo de Pixel Stacking: modo volumétrico/capas apiladas, renderizado pixelado de escena 3D e híbrido, con métricas reales (FPS, frame time, memoria, objetos).
- Menú de pausa y ajustes (sensibilidad, tamaño controles, volumen, calidad gráfica, FPS objetivo, resolución interna, sombras).
- InputMap definido (move_forward/back/left/right, attack, dodge, interact, camera_rotate, pause).
- Ajustes editables para balance en lugar de valores hardcodeados.

---

## Estructura del proyecto

```
PixelStackARPG/
├── project.godot                 # Configuración del proyecto, InputMap, autoloads, Android
├── README.md                     # Este archivo
├── CHANGELOG.md                  # Registro de cambios
├── TEST_REPORT.md                # Informe de validación (PASS / FAIL / BLOCKED / NOT RUN)
├── LICENSES.md                   # Recursos y licencias
├── scenes/                       # Escenas (.tscn)
│   ├── world/TestWorld.tscn
│   ├── player/Player.tscn
│   ├── enemies/Goblin.tscn
│   ├── environment/{Tree,Rock,Bush,Chest}.tscn
│   ├── effects/{Hit,Attack,Death}.tscn
│   └── ui/{HUD,TouchControls,PauseMenu,SettingsMenu}.tscn
├── scripts/                      # GDScript
│   ├── autoload/GameManager.gd
│   ├── autoload/... (settings/persistence)
│   ├── combat/CombatController.gd
│   ├── camera/CameraController.gd
│   ├── interaction/Interactable.gd
│   ├── progression/PlayerProgression.gd
│   └── pixelstack/{PixelStackConfig,PixelStackDemo}.gd
├── shaders/
│   ├── PixelatedMaterial.gdshader
│   └── PixelStackMaterial.gdshader
├── assets/{materials,models,textures,audio,animations}
├── tests/{TEST_PLAN.md,automated}
└── export/                       # Presets de exportación Android (documentados)
```

---

## Requisitos

- Godot 4.x estable (recomendado 4.2+).
- Para exportar a Android: export templates de Android instaladas en Godot, JDK y Android SDK configurados en el Editor (Editor → Ajustes del editor → Export → Android).
- Dispositivo Android o emulador (API 21+ recomendado).

---

## Cómo abrir y ejecutar (en entorno con Godot disponible)

1. Clonar o copiar esta carpeta en el equipo.
2. Abrir Godot 4.x y elegir "Importar y construir" seleccionando la carpeta raíz (donde está `project.godot`).
3. Abrir la escena principal: `res://scenes/world/TestWorld.tscn`.
4. Pulsar **F5** o el botón de reproducir para probar en el editor.
5. Para Android: Proyecto → Exportar → añadir preset "Android" → configurar clave de depuración → "Exportar proyecto" o "Desplegar un dispositivo remoto".

---

## Controles

| Acción | Teclado (editor) | Táctil (Android) |
|---|---|---|
| Moverse | W / A / S / D | Joystick virtual inferior izquierdo |
| Atacar | J | Botón "Ataque" inferior derecho |
| Esquivar | K | Botón "Esquiva" inferior derecho |
| Interactuar | E | Botón "Interactuar" (cuando hay objetivo) |
| Rotar cámara | Ratón / mover ratón | Arrastre en zona dedicada de cámara |
| Pausa | ESC | Botón de pausa en HUD |

---

## Ajustes (persisten en la sesión)

Sensibilidad de cámara, tamaño de controles, volumen, calidad gráfica (Low/Medium/High), FPS objetivo, resolución interna o escala pixelada, activar/desactivar sombras, preset gráfico. Accesibles desde el menú de pausa → Ajustes.

---

## Pixel Stacking

El laboratorio (`PixelStackDemo`) permite comparar:
- **Método A:** representación volumétrica / capas apiladas (celdas, bloques).
- **Método B:** renderizado pixelado de escena 3D (resolución interna baja, escalado sin suavizado).
- **Método C:** combinación híbrida (si es viable).

Controles: cambiar modo visual, ajuste resolución interna, tamaño de píxel, sombras, efectos, distancia de cámara, overlay de métricas.

Métricas (reales, no inventadas): FPS, frame time, memoria disponible, número de objetos, enemigos, resolución interna, preset actual.

---

## Estado de las pruebas

Ver `TEST_REPORT.md`. Criterios no ejecutables en este entorno se marcan como **BLOCKED** (no se inventan resultados).

---

## Criterios de aceptación

Consultar `TEST_REPORT.md` (tabla AC01…AC27) y el informe final de la especificación original.

---

## Limitaciones conocidas

- Godot no ejecutable en este entorno: no se pudo validar parseo de escenas, ejecución del juego ni exportación de APK.
- Los modelos y animaciones son provisionales (primitivas y AnimatedSprite/AnimationPlayer placeholders) listos para reemplazarse por modelos rigged.
- Audio y animaciones de personajes son simplificados para el prototipo.
- No se afirman compatibilidad universal con Android ni resultados de rendimiento sin pruebas en dispositivo.

---

## Licencia

Consultar `LICENSES.md`. Todo recurso es original, libre o creado mediante primitivas y materiales de Godot.
