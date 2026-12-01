extends Node

# PlayerProgression - Sistema de progresión XP / nivel.
# XP por enemigo, umbral de próximo nivel, subida de nivel, incremento de HP
# máximo, recuperación configurable, HUD de XP y mensaje de nivel alcanzado.

# Señales
signal xp_gained(amount: int, total: int)
signal level_up(new_level: int, previous_level: int)
signal max_hp_increased(new_max_hp: int)
signal xp_threshold_changed(current: int, needed: int)

# --- Configuración editable --------------------------------------------------
@export var xp_per_level_base: int = 100
@export var xp_per_goblin: int = 25
@export var max_level: int = 99
@export var hp_increase_per_level: int = 20
@export var heal_on_level_up: bool = true
@export var heal_percent_on_level_up: float = 1.0  # 1.0 = recuperación completa

# --- Estado interno ----------------------------------------------------------
var current_level: int = 1
var current_xp: int = 0
var max_hp: int = 100
var current_hp: int = 100

# Referencia opcional a Health para curar al subir de nivel.
var health: Node = null

# --- Ciclo de vida -----------------------------------------------------------

func _ready() -> void:
    current_xp = 0
    current_level = 1
    _notify_threshold()
    print("PlayerProgression: listo. Nivel=", current_level, "XP=", current_xp)

# --- XP ----------------------------------------------------------------------

func add_xp(amount: int) -> void:
    if amount <= 0:
        return
    if current_level >= max_level:
        return
    current_xp += amount
    xp_gained.emit(amount, current_xp)
    print("PlayerProgression: +", amount, "XP. Total=", current_xp, "Nivel=", current_level)
    _check_level_up()

func set_xp(amount: int) -> void:
    current_xp = clamp(amount, 0, _xp_needed_for_next_level() * max_level)
    xp_gained.emit(0, current_xp)
    _check_level_up()

func _check_level_up() -> void:
    while current_level < max_level:
        var needed = _xp_needed_for_next_level()
        if current_xp < needed:
            break
        current_xp -= needed
        current_level += 1
        # Subida de nivel: aumentar HP máximo.
        var previous_max_hp = max_hp
        max_hp += hp_increase_per_level
        max_hp_increased.emit(max_hp)
        # Recuperación configurable.
        if heal_on_level_up and health and health.has_method("set_max_hp"):
            health.set_max_hp(max_hp, true)
            current_hp = max_hp
        else:
            current_hp = max_hp
        level_up.emit(current_level, current_level - 1)
        print("PlayerProgression: ¡Subida de nivel! Nivel=", current_level, "HP max=", max_hp)
        _notify_threshold()

# --- Umbral ------------------------------------------------------------------

func _xp_needed_for_next_level() -> int:
    return xp_per_level_base * current_level

func get_xp_needed() -> int:
    return _xp_needed_for_next_level()

func get_xp_percent() -> float:
    var needed = _xp_needed_for_next_level()
    if needed <= 0:
        return 1.0
    return clamp(float(current_xp) / float(needed), 0.0, 1.0)

func _notify_threshold() -> void:
    xp_threshold_changed.emit(current_xp, _xp_needed_for_next_level())

# --- API pública -------------------------------------------------------------

func get_level() -> int:
    return current_level

func get_xp() -> int:
    return current_xp

func get_max_hp() -> int:
    return max_hp

func set_health(health_node: Node) -> void:
    health = health_node

func add_xp_from_enemy(enemy_type: String) -> void:
    # Diferentes XP según el tipo de enemigo (extensible).
    var amount = xp_per_goblin
    if enemy_type == "goblin":
        amount = xp_per_goblin
    add_xp(amount)
