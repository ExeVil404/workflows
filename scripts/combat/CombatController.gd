extends Node

# CombatController - Coordinador de combate cuerpo a cuerpo.
# Gestiona: combo de 3 golpes con ventana configurable y reset por timeout,
# activación de hitbox en ventana apropiada, cooldown de ataque, detección de
# golpes confirmados y daño aplicado, y coordinación de esquiva/invulnerabilidad.
# Todos los valores son editables para balance.

# Señales
signal combo_changed(index: int, max_index: int)
signal combo_reset()
signal attack_started(index: int)
signal attack_ended(index: int)
signal hit_confirmed(target: Node, damage: int, combo_index: int)
signal dodge_started(direction: Vector3)
signal dodge_ended()
signal cooldown_changed(remaining: float, total: float)

# --- Configuración editable --------------------------------------------------
@export_group("Combo")
@export var max_combo: int = 3
@export var combo_window_seconds: float = 0.5
@export var combo_reset_on_timeout: bool = true

@export_group("Ataque")
@export var attack_cooldown_seconds: float = 0.6
@export var hitbox_active_duration: float = 0.25
@export var attack_damage: int = 10

@export_group("Esquiva")
@export var dodge_cooldown_seconds: float = 1.5
@export var dodge_invulnerable_seconds: float = 0.6

# --- Estado interno ----------------------------------------------------------
var combo_index: int = 0
var combo_timer: float = 0.0
var attack_timer: float = 0.0
var hitbox_timer: float = 0.0
var dodge_cooldown_timer: float = 0.0
var can_attack: bool = true
var is_dodging: bool = false

# Referencia al jugador (se inyecta).
var player: Node = null
var health: Node = null

# --- Ciclo de vida -----------------------------------------------------------

func _process(delta: float) -> void:
    _update_timers(delta)

    # Reset de combo por timeout.
    if combo_timer > 0 and combo_reset_on_timeout:
        combo_timer -= delta
        if combo_timer <= 0:
            combo_timer = 0
            combo_index = 0
            combo_reset.emit()
            combo_changed.emit(0, max_combo)

    # Cooldown de ataque.
    if attack_timer > 0:
        attack_timer -= delta
        if attack_timer <= 0:
            attack_timer = 0
            can_attack = true
            cooldown_changed.emit(0.0, attack_cooldown_seconds)

    # Cooldown de esquiva.
    if dodge_cooldown_timer > 0:
        dodge_cooldown_timer -= delta
        if dodge_cooldown_timer <= 0:
            dodge_cooldown_timer = 0

    # Hitbox activa durante ventana apropiada.
    if hitbox_timer > 0:
        hitbox_timer -= delta
        if hitbox_timer <= 0:
            hitbox_timer = 0
            _deactivate_hitbox()

# --- Temporizadores ----------------------------------------------------------

func _update_timers(delta: float) -> void:
    # (Ya actualizados en _process; separado para claridad).
    pass

# --- Combo -------------------------------------------------------------------

func start_attack() -> bool:
    if not can_attack:
        return false
    if is_dodging:
        return false

    can_attack = false
    attack_timer = attack_cooldown_seconds
    combo_timer = combo_window_seconds
    combo_index += 1
    if combo_index > max_combo:
        combo_index = 1

    attack_started.emit(combo_index)
    combo_changed.emit(combo_index, max_combo)
    print("CombatController: ataque ", combo_index, "/", max_combo)

    # Activar hitbox tras un frame (ventana apropiada del golpe).
    hitbox_timer = hitbox_active_duration
    _activate_hitbox()

    return true

func _activate_hitbox() -> void:
    if player and player.has_node("Hitbox"):
        var hitbox = player.get_node("Hitbox")
        hitbox.monitoring = true
        hitbox.monitorable = true

func _deactivate_hitbox() -> void:
    if player and player.has_node("Hitbox"):
        var hitbox = player.get_node("Hitbox")
        hitbox.monitoring = false
        hitbox.monitorable = false

# Se llama desde el hitbox del jugador al detectar un cuerpo con Health.
func register_hit(target: Node, damage: int) -> void:
    var health_node = target.get_node_or_null("Health") or target.get_node_or_null("../Health")
    if health_node and health_node.has_method("take_damage"):
        var actual = health_node.take_damage(damage)
        hit_confirmed.emit(target, actual, combo_index)
        print("CombatController: golpe confirmado a ", target.name, " daño=", actual, " combo=", combo_index)

# --- Esquiva -----------------------------------------------------------------

func start_dodge(direction: Vector3) -> bool:
    if dodge_cooldown_timer > 0:
        return false
    if is_dodging:
        return false

    is_dodging = true
    dodge_cooldown_timer = dodge_cooldown_seconds
    dodge_started.emit(direction)
    print("CombatController: esquiva hacia ", direction)

    # Invulnerabilidad durante la esquiva.
    if health and health.has_method("force_invulnerable"):
        health.force_invulnerable(dodge_invulnerable_seconds)

    # Finalizar esquiva tras su duración.
    var t = create_timer()
    t.wait_time = 0.4
    t.one_shot = true
    t.timeout.connect(func(): _end_dodge())
    add_child(t)
    t.start()

    return true

func _end_dodge() -> void:
    is_dodging = false
    dodge_ended.emit()
    print("CombatController: esquiva finalizada")

# --- Consulta ----------------------------------------------------------------

func get_combo_index() -> int:
    return combo_index

func get_combo_timer() -> float:
    return combo_timer

func is_attack_cooldown_active() -> bool:
    return not can_attack

func is_dodge_cooldown_active() -> bool:
    return dodge_cooldown_timer > 0

func reset_combo() -> void:
    combo_index = 0
    combo_timer = 0
    combo_changed.emit(0, max_combo)

# --- Inyección de dependencias ----------------------------------------------

func set_player(player_node: Node) -> void:
    player = player_node
    if player_node:
        health = player_node.get_node_or_null("Health")
