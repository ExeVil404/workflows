# Changelog - PixelStack ARPG

## [0.1.0] - 2026-01-01

### Añadido
- Proyecto Godot 4.x completo con estructura modular (scenes, scripts, shaders, assets, tests, export).
- `project.godot`: nombre, versión, escena principal, renderer Compatibility, InputMap (move_forward/back/left/right, attack, dodge, interact, camera_rotate, pause), autoloads (GameManager, PixelStackConfig), metadatos de exportación Android (application_id, min/target SDK, orientación, arquitecturas).
- `scripts/autoload/GameManager.gd`: singleton de gestión de juego (estado, pausa, reinicio, sesión, persistencia en memoria).
- `scripts/autoload/SettingsManager.gd`: ajustes editables y persistentes (sensibilidad, tamaño controles, volumen, calidad, FPS, resolución interna, sombras).
- `scripts/pixelstack/PixelStackConfig.gd`: configuración del laboratorio Pixel Stacking (modos A/B/C, resolución interna, tamaño de píxel, sombras, efectos).
- `scripts/pixelstack/PixelStackDemo.gd`: laboratorio comparativo con métricas reales (FPS, frame time, memoria, objetos, enemigos).
- `shaders/PixelatedMaterial.gdshader`: material de renderizado pixelado (Método B).
- `shaders/PixelStackMaterial.gdshader`: material volumétrico/capas apiladas (Método A).
- `scripts/player/Player.gd`: CharacterBody3D con máquina de estados (Idle, Move, Attack, Dodge, Hit, Dead), movimiento relativo a cámara, aceleración, rotación gradual, gravedad, colisión, sprint opcional.
- `scripts/combat/CombatController.gd`: hitbox de ataque, daño, cooldown, combo de 3 golpes con ventana configurable y reset por timeout, esquiva con invulnerabilidad.
- `scripts/enemies/Goblin.gd`: IA con estado machine (Idle, Patrol, Detect, Chase, Attack, Hit, Dead), detección por distancia, NavigationAgent3D, cooldown de ataque, muerte controlada.
- `scripts/health/Health.gd`: HP máximo/actual, daño, muerte, respawn, invulnerabilidad post-hit, señales para HUD.
- `scripts/interaction/Interactable.gd`: interfaz base reutilizable de interacción con prompt.
- `scripts/environment/Chest.gd`: cofre cerrado/abierto, recompensa, no reapertura, feedback visual.
- `scripts/progression/PlayerProgression.gd`: XP, nivel, umbral, subida de nivel, aumento de HP máximo, recuperación, mensajes.
- `scripts/inventory/Inventory.gd`: inventario mínimo (id, nombre, tipo, cantidad, recolección, validación).
- `scenes/world/TestWorld.tscn`: escenario Bosque de prueba (zona segura, camino, vegetación, rocas, área de combate, enemigos, cofre, límites, respawn, iluminación).
- `scenes/world/WorldEnvironment.tscn`: entorno, cielo, luz ambiental.
- `scenes/player/Player.tscn`: personaje provisional con primitivas.
- `scenes/enemies/Goblin.tscn`: enemigo provisional.
- `scenes/environment/{Tree,Rock,Bush}.tscn`: vegetación y formaciones estilo Pixel Stacking.
- `scenes/environment/Chest.tscn`: cofre interactivo.
- `scenes/effects/{Hit,Attack,Death}.tscn`: efectos de impacto, ataque y muerte.
- `scenes/ui/HUD.tscn`: HP, nivel, XP, prompt interacción, barra de vida enemigo, feedback.
- `scenes/ui/TouchControls.tscn`: joystick virtual + botones táctiles (ataque, esquiva, interacción).
- `scenes/ui/PauseMenu.tscn`: reanudar, reiniciar prueba, ajustes, salir.
- `scenes/ui/SettingsMenu.tscn`: todos los ajustes del apartado 13.
- `tests/TEST_PLAN.md`: plan de pruebas P01…P13.
- `README.md`, `CHANGELOG.md`, `TEST_REPORT.md`, `LICENSES.md`.

### Bloqueado (entorno sin Godot ejecutable)
- Validación de parseo de escenas y GDScript en Godot.
- Ejecución del prototipo en editor y dispositivo.
- Exportación e instalación de APK Android (AC23, AC24).
- Medición real de FPS / rendimiento en dispositivo (AC25).

### Pendiente
- Reemplazar modelos/animaciones provisionales por modelos rigged.
- Añadir sonidos reales.
