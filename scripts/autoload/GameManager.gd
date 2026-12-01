extends Node

# GameManager - Autoload (singleton).
# Gestiona el estado global del juego, pausa, reinicio de prueba, punto de respawn
# y persistencia en memoria de la sesión. No hardcodea valores de balance: los
# ajusta a través de SettingsManager y PixelStackConfig.

# Señales
signal game_state_changed(previous: GameState, current: GameState)
signal player_died()
signal player_respawned()
signal test_restarted()
signal settings_applied()

# Estados de juego posibles.
enum GameState { MENU, PLAYING, PAUSED, GAMEOVER }

# Configuración editable (balance) - sin valores hardcodeados dispersos.
@export var player_max_hp: int = 100
@export var player_base_speed: float = 5.0
@export var player_sprint_speed: float = 8.0
@export var xp_per_level_base: int = 100
@export var xp_per_goblin: int = 25
@export var respawn_delay_seconds: float = 1.5
@export var post_hit_invulnerability_seconds: float = 1.0

# Estado de sesión (memoria, se resetea al reiniciar prueba).
var game_state: GameState = GameState.MENU
var current_level: String = "res://scenes/world/TestWorld.tscn"
var spawn_position: Vector3 = Vector3(0, 1, 0)
var player_node: Node3D = null
var session_xp: int = 0
var session_level: int = 1
var session_hp: int = 0
var session_max_hp: int = 0
var enemies_defeated: int = 0
var chests_opened: int = 0
var is_paused: bool = false
    set(value):
        is_paused = value
        if get_tree():
            get_tree().set_pause(value)

# Referencias opcionales a sistemas (se inyectan desde los nodos).
var combat_controller: Node = null
var progression: Node = null
var camera_controller: Node = null

func _ready() -> void:
    # Iniciar sesión con valores de configuración.
    session_max_hp = player_max_hp
    session_hp = player_max_hp
    session_level = 1
    session_xp = 0
    enemies_defeated = 0
    chests_opened = 0
    game_state = GameState.MENU
    _apply_settings()
    print("GameManager: sesión iniciada. HP=", session_hp, "Nivel=", session_level)

# --- Estado de juego ---------------------------------------------------------

func set_game_state(new_state: GameState) -> void:
    var previous = game_state
    game_state = new_state
    match new_state:
        GameState.PLAYING:
            is_paused = false
        GameState.PAUSED:
            is_paused = true
        GameState.GAMEOVER:
            is_paused = true
        _:
            is_paused = false
    game_state_changed.emit(previous, new_state)
    print("GameManager: estado ", previous, " -> ", new_state)

func pause_game() -> void:
    if game_state == GameState.PLAYING:
        set_game_state(GameState.PAUSED)

func resume_game() -> void:
    if game_state == GameState.PAUSED:
        set_game_state(GameState.PLAYING)

func toggle_pause() -> void:
    match game_state:
        GameState.PLAYING: pause_game()
        GameState.PAUSED: resume_game()
        _: pass

# --- Vida / muerte / respawn -------------------------------------------------

func take_player_damage(amount: int) -> void:
    if session_hp <= 0:
        return
    session_hp = max(0, session_hp - amount)
    print("GameManager: jugador recibió daño. HP=", session_hp)
    if session_hp <= 0:
        _on_player_died()

func heal_player(amount: int) -> void:
    session_hp = min(session_max_hp, session_hp + amount)
    print("GameManager: jugador curado. HP=", session_hp)

func set_player_max_hp(new_max: int) -> void:
    session_max_hp = new_max
    if session_hp > session_max_hp:
        session_hp = session_max_hp

func _on_player_died() -> void:
    set_game_state(GameState.GAMEOVER)
    player_died.emit()
    # Reaparición tras el retraso configurado (no bloqueante).
    await get_tree().create_timer(respawn_delay_seconds).timeout
    respawn_player()

func respawn_player() -> void:
    session_hp = session_max_hp
    set_game_state(GameState.PLAYING)
    player_respawned.emit()
    print("GameManager: jugador resucitado en ", spawn_position)
    # Notificar al jugador si existe.
    if player_node and player_node.has_method("respawn_at"):
        player_node.respawn_at(spawn_position)

# --- Progresión de sesión ----------------------------------------------------

func add_xp(amount: int) -> void:
    if amount <= 0:
        return
    session_xp += amount
    print("GameManager: +", amount, "XP. Total=", session_xp, "Nivel=", session_level)
    _check_level_up()

func _check_level_up() -> void:
    var needed = _xp_needed_for_next_level()
    while session_xp >= needed and session_level < 99:
        session_xp -= needed
        session_level += 1
        # Subida de nivel: aumentar HP máximo y recuperar completamente.
        session_max_hp += 20
        session_hp = session_max_hp
        needed = _xp_needed_for_next_level()
        print("GameManager: ¡Subida de nivel! Nivel=", session_level, "HP max=", session_max_hp)
        # Señal para UI (se emite desde progression si está conectado).
        if progression and progression.has_method("on_level_up"):
            progression.on_level_up(session_level)

func _xp_needed_for_next_level() -> int:
    return xp_per_level_base * session_level

func register_enemy_defeated() -> void:
    enemies_defeated += 1
    add_xp(xp_per_goblin)

func register_chest_opened() -> void:
    chests_opened += 1

# --- Reinicio de prueba ------------------------------------------------------

func restart_test() -> void:
    session_xp = 0
    session_level = 1
    session_max_hp = player_max_hp
    session_hp = player_max_hp
    enemies_defeated = 0
    chests_opened = 0
    set_game_state(GameState.PLAYING)
    test_restarted.emit()
    print("GameManager: prueba reiniciada")

# --- Ajustes -----------------------------------------------------------------

func _apply_settings() -> void:
    if SettingsManager:
        # Aplicar calidad, FPS, sombras, resolución interna al servidor de renderizado.
        var rendering_server = RenderingServer
        if rendering_server:
            # Qualidad de sombras.
            var shadow_mode = SettingsManager.shadow_quality
            rendering_server.set_default_shadow_mode(shadow_mode)
            # FPS objetivo.
            Engine.time_scale = 1.0
            # Nota: el target FPS se aplica en SettingsManager.apply_to_engine().
    settings_applied.emit()

func apply_settings() -> void:
    _apply_settings()

# --- Utilidades --------------------------------------------------------------

func get_session_summary() -> Dictionary:
    return {
        "level": session_level,
        "xp": session_xp,
        "hp": session_hp,
        "max_hp": session_max_hp,
        "enemies_defeated": enemies_defeated,
        "chests_opened": chests_opened,
        "game_state": game_state,
    }
