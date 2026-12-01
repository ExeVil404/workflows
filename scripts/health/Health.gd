extends Node

# Health - Manejador de salud, daño, muerte e invulnerabilidad post-hit.
# Usado por Player y Goblin. Todos los valores son editables (@export) para
# evitar lógica hardcodeada. Emite señales para que el HUD se mantenga sincronizado.

signal health_changed(current: int, maximum: int)
signal damaged(amount: int, current: int)
signal healed(amount: int, current: int)
signal died()
signal respawned()
signal invulnerability_started()
signal invulnerability_ended()

@export var max_hp: int = 100
@export var current_hp: int = 100
@export var post_hit_invulnerability_seconds: float = 1.0
@export var start_invulnerable: bool = false

var is_invulnerable: bool = false
var is_dead: bool = false
var invulnerability_timer: Timer = null

func _ready() -> void:
    current_hp = max_hp
    health_changed.emit(current_hp, max_hp)
    if start_invulnerable:
        _set_invulnerable(true)

# --- Daño --------------------------------------------------------------------

func take_damage(amount: int) -> int:
    if is_dead:
        return 0
    if is_invulnerable:
        # Daño bloqueado por protección post-hit.
        return 0
    var actual = clamp(amount, 0, current_hp)
    current_hp -= actual
    damaged.emit(actual, current_hp)
    health_changed.emit(current_hp, max_hp)
    print("Health: -", actual, "HP. Actual=", current_hp)
    if post_hit_invulnerability_seconds > 0:
        _set_invulnerable(true)
        await get_tree().create_timer(post_hit_invulnerability_seconds).timeout
        _set_invulnerable(false)
    if current_hp <= 0:
        die()
    return actual

func heal(amount: int) -> int:
    if is_dead or amount <= 0:
        return 0
    var actual = clamp(amount, 0, max_hp - current_hp)
    current_hp += actual
    healed.emit(actual, current_hp)
    health_changed.emit(current_hp, max_hp)
    print("Health: +", actual, "HP. Actual=", current_hp)
    return actual

func set_max_hp(new_max: int, heal_to_full: bool = false) -> void:
    var old_max = max_hp
    max_hp = new_max
    if current_hp > max_hp:
        current_hp = max_hp
    if heal_to_full:
        current_hp = max_hp
    health_changed.emit(current_hp, max_hp)

# --- Muerte / respawn --------------------------------------------------------

func die() -> void:
    if is_dead:
        return
    is_dead = true
    died.emit()
    print("Health: entidad murió")

func respawn(at_position: Vector3 = Vector3.ZERO) -> void:
    if not is_dead:
        return
    is_dead = false
    current_hp = max_hp
    health_changed.emit(current_hp, max_hp)
    respawned.emit()
    print("Health: entidad resucitó en ", at_position)

# --- Invulnerabilidad --------------------------------------------------------

func _set_invulnerable(value: bool) -> void:
    is_invulnerable = value
    if value:
        invulnerability_started.emit()
    else:
        invulnerability_ended.emit()

func force_invulnerable(duration: float) -> void:
    _set_invulnerable(true)
    await get_tree().create_timer(duration).timeout
    _set_invulnerable(false)

# --- Consulta ----------------------------------------------------------------

func get_hp_percent() -> float:
    if max_hp <= 0:
        return 0.0
    return clamp(float(current_hp) / float(max_hp), 0.0, 1.0)

func is_alive() -> bool:
    return not is_dead and current_hp > 0
