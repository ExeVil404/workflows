extends Node3D

# TestWorld - Escena principal "Bosque de prueba".
# Ensambla y conecta todos los sistemas: jugador, cámara, combate, enemigos,
# interacción, progresión, UI, controles táctiles y laboratorio Pixel Stacking.

# Señales
signal game_started()
signal player_died()
signal test_restarted()

# --- Nodos internos (@onready en TestWorld.tscn) -----------------------------
@onready var player: Player = $Player
@onready var camera_controller: CameraController = $CameraController
@onready var hud: HUD = $HUD
@onready var touch_controls: TouchControls = $TouchControls
@onready var pause_menu: PauseMenu = $PauseMenu
@onready var settings_menu: SettingsMenu = $SettingsMenu
@onready var pixel_stack_demo: PixelStackDemo = $PixelStackDemo
@onready var world_environment: Node3D = $WorldEnvironment
@onready var enemies_container: Node3D = $EnemiesContainer
@onready var interactables_container: Node3D = $InteractablesContainer

# --- Autoloads ---------------------------------------------------------------
var game_manager: Node = null
var settings_manager: Node = null
var pixel_stack_config: Node = null

# --- Estado interno ----------------------------------------------------------
var enemies: Array[Goblin] = []
var chests: Array[Chest] = []

# --- Ciclo de vida -----------------------------------------------------------

func _ready() -> void:
    # Autoloads.
    game_manager = get_node_or_null("/root/GameManager")
    settings_manager = get_node_or_null("/root/SettingsManager")
    pixel_stack_config = get_node_or_null("/root/PixelStackConfig")

    # Jugador: configurar cámara, combate, juego.
    if game_manager:
        player.set_game_manager(game_manager)
    if camera_controller:
        player.set_camera_pivot(camera_controller.get_node_or_null("Pivot"))
        camera_controller.set_target(player)
    # CombatController se asocia al jugador.
    var combat_controller = get_node_or_null("CombatController")
    if not combat_controller:
        combat_controller = CombatController.new()
        add_child(combat_controller)
    player.set_combat_controller(combat_controller)
    combat_controller.set_player(player)
    combat_controller.set_game_manager(game_manager)

    # HUD: salud, progresión, juego.
    var health = player.get_node_or_null("Health")
    if health:
        hud.set_health(health)
    var progression = get_node_or_null("/root/PlayerProgression") or get_node_or_null("Progression")
    if progression:
        hud.set_progression(progression)
    if game_manager:
        hud.set_game_manager(game_manager)
    if health:
        health.died.connect(_on_player_died)

    # Controles táctiles -> jugador.
    touch_controls.move_direction.connect(player.set_velocity_input)
    touch_controls.attack_pressed.connect(_on_attack_pressed)
    touch_controls.dodge_pressed.connect(_on_dodge_pressed)
    touch_controls.interact_pressed.connect(_on_interact_pressed)
    touch_controls.camera_rotate.connect(camera_controller.on_touch_rotate)

    # Pausa.
    pause_menu.resume_requested.connect(_on_resume)
    pause_menu.restart_requested.connect(_on_restart_test)
    pause_menu.settings_requested.connect(_on_settings)
    pause_menu.exit_requested.connect(_on_exit)

    # Ajustes.
    settings_menu.back_requested.connect(_on_settings_back)

    # Laboratorio Pixel Stacking -> cámara.
    pixel_stack_demo.set_camera_controller(camera_controller)
    pixel_stack_demo.mode_changed.connect(_on_pixelstack_mode_changed)

    # Enemigos: asignar jugador y game manager.
    _setup_enemies()

    # Interactables (cofres): asignar game manager.
    _setup_interactables()

    # Pausa por tecla ESC (InputMap "pause").
    # Se maneja en _input.

    # Configurar calidad inicial desde SettingsManager.
    if settings_manager and settings_manager.has_method("apply_to_engine"):
        settings_manager.apply_to_engine()

    print("TestWorld: listo. Escena Bosque de prueba cargada.")
    game_started.emit()

# --- Entrada -----------------------------------------------------------------

func _input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
        if not pause_menu.visible:
            _on_settings()  # abrir pausa (reutilizamos el menú de pausa)
        else:
            _on_resume()

# --- Setup de enemigos -------------------------------------------------------

func _setup_enemies() -> void:
    for child in enemies_container.get_children():
        if child is Goblin:
            child.set_player(player)
            child.set_game_manager(game_manager)
            enemies.append(child)
            child.died.connect(_on_enemy_died)
    print("TestWorld: enemigos configurados = ", enemies.size())

# --- Setup de interactables --------------------------------------------------

func _setup_interactables() -> void:
    for child in interactables_container.get_children():
        if child is Chest:
            child.set_game_manager(game_manager)
            chests.append(child)
    print("TestWorld: cofres configurados = ", chests.size())

# --- Callbacks de juego ------------------------------------------------------

func _on_attack_pressed() -> void:
    if player.get_state() != Player.State.DEAD:
        # Forzar ataque (Input "attack" también lo maneja el jugador en _physics_process).
        pass

func _on_dodge_pressed() -> void:
    if player.get_state() != Player.State.DEAD:
        var combat = get_node_or_null("CombatController")
        if combat and combat.has_method("start_dodge"):
            # Dirección desde el movimiento actual; si no hay, usar frente.
            var dir = player.facing_direction if player.facing_direction.length() > 0 else Vector3(0, 0, 1)
            combat.start_dodge(dir)

func _on_interact_pressed() -> void:
    player.interacted.emit()  # se gestiona desde el jugador/interactable más cercano
    print("TestWorld: interacción solicitada")

func _on_player_died() -> void:
    player_died.emit()
    if pause_menu:
        pause_menu.show_menu()

func _on_enemy_died(xp_value: int) -> void:
    if game_manager and game_manager.has_method("register_enemy_defeated"):
        game_manager.register_enemy_defeated()
    if pixel_stack_demo:
        pixel_stack_demo.set_enemies_count(enemies.size())

# --- Menú --------------------------------------------------------------------

func _on_resume() -> void:
    pause_menu.hide_menu()

func _on_restart_test() -> void:
    if game_manager and game_manager.has_method("restart_test"):
        game_manager.restart_test()
    pause_menu.hide_menu()
    test_restarted.emit()
    print("TestWorld: prueba reiniciada")

func _on_settings() -> void:
    pause_menu.hide_menu()
    settings_menu.show_menu()

func _on_settings_back() -> void:
    settings_menu.hide_menu()
    pause_menu.show_menu()

func _on_exit() -> void:
    get_tree().quit()

func _on_pixelstack_mode_changed(mode: String) -> void:
    print("TestWorld: modo Pixel Stacking = ", mode)

# --- API pública -------------------------------------------------------------

func get_player() -> Player:
    return player

func get_enemies() -> Array[Goblin]:
    return enemies
