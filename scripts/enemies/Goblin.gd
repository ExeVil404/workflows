extends CharacterBody3D

# Goblin - Enemigo con IA básica.
# Máquina de estados: Idle, Patrol, Detect, Chase, Attack, Hit, Dead.
# Detección por distancia (y opcional línea de visión), persecución con
# NavigationAgent3D, ataque con cooldown, muerte controlada, XP al morir.

# Señales
signal state_changed(previous: int, current: int)
signal detected_player()
signal lost_player()
signal attacked_player(damage: int)
signal damaged(amount: int)
signal died(xp_value: int)

# --- Estados -----------------------------------------------------------------
enum State { IDLE, PATROL, DETECT, CHASE, ATTACK, HIT, DEAD }

# --- Configuración editable --------------------------------------------------
@export_group("IA")
@export var detection_distance: float = 8.0
@export var chase_distance: float = 12.0
@export var attack_distance: float = 2.0
@export var patrol_distance: float = 4.0
@export var use_line_of_sight: bool = false
@export var navigation_enabled: bool = true
@export var stuck_recovery_seconds: float = 3.0

@export_group("Combate")
@export var attack_damage: int = 8
@export var attack_cooldown_seconds: float = 1.5
@export var attack_reach: float = 2.0

@export_group("Movimiento")
@export var move_speed: float = 4.0
@export var rotation_speed: float = 6.0

@export_group("Salud y progresión")
@export var max_hp: int = 40
@export var xp_value: int = 25

# --- Nodos internos (@onready en escena Goblin.tscn) -------------------------
@onready var health: Health = $Health
@onready var navigation_agent: NavigationAgent3D = $NavigationAgent3D
@onready var model: Node3D = $Model
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var sprite: Sprite3D = $Model/Sprite3D

# Referencias.
var player: Node3D = null
var game_manager: Node = null

# --- Estado interno ----------------------------------------------------------
var current_state: State = State.IDLE
    set(value):
        if current_state == value:
            return
        var previous = current_state
        current_state = value
        _on_exit_state(previous)
        _on_enter_state(value)
        state_changed.emit(previous, value)

var patrol_start_position: Vector3 = Vector3.ZERO
var patrol_target: Vector3 = Vector3.ZERO
var patrol_timer: float = 0.0
var last_player_position: Vector3 = Vector3.ZERO
var time_since_saw_player: float = 999.0
var attack_timer: float = 0.0
var stuck_timer: float = 0.0
var last_position: Vector3 = Vector3.ZERO
var path: Array[Vector3] = []
var path_index: int = 0

# --- Ciclo de vida -----------------------------------------------------------

func _ready() -> void:
    patrol_start_position = global_position
    _choose_patrol_target()
    if health:
        health.max_hp = max_hp
        health.current_hp = max_hp
        health.died.connect(_on_health_died)
        health.damaged.connect(_on_health_damaged)
    # Buscar jugador.
    _find_player()
    current_state = State.IDLE
    print("Goblin: listo. Estado=", current_state)

func _physics_process(delta: float) -> void:
    _update_timers(delta)

    match current_state:
        State.IDLE: _process_idle(delta)
        State.PATROL: _process_patrol(delta)
        State.DETECT: _process_detect(delta)
        State.CHASE: _process_chase(delta)
        State.ATTACK: _process_attack(delta)
        State.HIT: _process_hit(delta)
        State.DEAD: _process_dead(delta)

    if current_state != State.DEAD and not is_on_floor():
        velocity.y += -9.8 * delta

    move_and_slide()
    last_position = global_position

# --- Temporizadores ----------------------------------------------------------

func _update_timers(delta: float) -> void:
    if attack_timer > 0:
        attack_timer -= delta
        if attack_timer <= 0:
            attack_timer = 0
    if patrol_timer > 0:
        patrol_timer -= delta
    if stuck_timer > 0:
        stuck_timer -= delta
    time_since_saw_player += delta

# --- Máquina de estados ------------------------------------------------------

func _on_enter_state(new_state: State) -> void:
    match new_state:
        State.IDLE:
            velocity = Vector3.ZERO
            _animate("idle")
            stuck_timer = 0
        State.PATROL:
            _animate("walk")
        State.DETECT:
            velocity = Vector3.ZERO
            _animate("idle")
            detected_player.emit()
        State.CHASE:
            _animate("run")
            _update_navigation_path()
        State.ATTACK:
            velocity = Vector3.ZERO
            _animate("attack")
            _perform_attack()
        State.HIT:
            velocity = Vector3.ZERO
            _animate("hit")
        State.DEAD:
            velocity = Vector3.ZERO
            _animate("death")
            if collision_shape:
                collision_shape.disabled = true

func _on_exit_state(old_state: State) -> void:
    pass

# --- Procesamiento por estado ------------------------------------------------

func _process_idle(delta: float) -> void:
    if _is_dead():
        current_state = State.DEAD
        return
    if health and health.get_hp_percent() < 1.0 and health.get_hp_percent() > 0:
        # Recibir daño reciente -> HIT (manejado por señal).
        pass
    if _player_detected():
        current_state = State.DETECT
        return
    # Pasar a patrulla tras un breve idle.
    patrol_timer -= delta
    if patrol_timer <= 0:
        current_state = State.PATROL
        return

func _process_patrol(delta: float) -> void:
    if _is_dead():
        current_state = State.DEAD
        return
    if _player_detected():
        current_state = State.DETECT
        return

    var dir = (patrol_target - global_position)
    dir.y = 0
    if dir.length() < 0.5:
        # Llegó al objetivo de patrulla, elegir nuevo o esperar.
        patrol_timer = 1.5
        current_state = State.IDLE
        return

    dir = dir.normalized()
    velocity = dir * move_speed
    _rotate_toward(dir, delta)

    # Detección de atascado.
    if global_position.distance_to(last_position) < 0.01:
        stuck_timer += delta
        if stuck_timer > stuck_recovery_seconds:
            _choose_patrol_target()
            stuck_timer = 0
    else:
        stuck_timer = 0

func _process_detect(delta: float) -> void:
    if _is_dead():
        current_state = State.DEAD
        return
    if not _player_detected():
        time_since_saw_player += delta
        if time_since_saw_player > 2.0:
            current_state = State.IDLE
            patrol_timer = 1.0
            return
    else:
        time_since_saw_player = 0
        current_state = State.CHASE
        return

func _process_chase(delta: float) -> void:
    if _is_dead():
        current_state = State.DEAD
        return
    if not _player_detected():
        time_since_saw_player += delta
        if time_since_saw_player > 3.0:
            current_state = State.IDLE
            patrol_timer = 1.0
            return
    else:
        time_since_saw_player = 0

    var dist = global_position.distance_to(player.global_position)
    if dist <= attack_distance and attack_timer <= 0:
        current_state = State.ATTACK
        return

    _update_navigation_path()
    _follow_path(delta)

    # Detección de atascado.
    if global_position.distance_to(last_position) < 0.05:
        stuck_timer += delta
        if stuck_timer > stuck_recovery_seconds:
            stuck_timer = 0
            # Intentar moverse directamente hacia el jugador.
    else:
        stuck_timer = 0

func _process_attack(delta: float) -> void:
    if _is_dead():
        current_state = State.DEAD
        return
    var dist = global_position.distance_to(player.global_position)
    if dist > attack_distance * 1.5:
        current_state = State.CHASE
        return
    if attack_timer > 0:
        # Esperar a que termine el ataque.
        return
    # Rotar hacia el jugador.
    var dir = (player.global_position - global_position)
    dir.y = 0
    _rotate_toward(dir.normalized(), delta)

# --- Ataque ------------------------------------------------------------------

func _perform_attack() -> void:
    if attack_timer > 0:
        return
    attack_timer = attack_cooldown_seconds
    var dist = global_position.distance_to(player.global_position)
    if dist <= attack_distance:
        # Dañar al jugador.
        var player_health = player.get_node_or_null("Health")
        if player_health and player_health.has_method("take_damage"):
            player_health.take_damage(attack_damage)
            attacked_player.emit(attack_damage)
            print("Goblin: ataca al jugador. Daño=", attack_damage)

# --- Detección y navegación --------------------------------------------------

func _player_detected() -> bool:
    if not player:
        _find_player()
        if not player:
            return false
    var dist = global_position.distance_to(player.global_position)
    if dist > detection_distance:
        return false
    if use_line_of_sight:
        # Raycast simple hacia el jugador (requiere un RayCast3D o Area3D; aquí
        # usamos comprobación de distancia como fallback si no hay collider).
        return true
    return true

func _find_player() -> void:
    var players = get_tree().get_nodes_in_group("player")
    if players.size() > 0:
        player = players[0]
        last_player_position = player.global_position

func _choose_patrol_target() -> void:
    var offset = Vector3(
        randf_range(-patrol_distance, patrol_distance),
        0,
        randf_range(-patrol_distance, patrol_distance)
    )
    patrol_target = patrol_start_position + offset
    patrol_target.y = patrol_start_position.y

func _update_navigation_path() -> void:
    if not navigation_enabled or not navigation_agent or not player:
        return
    navigation_agent.navigation_enabled = true
    navigation_agent.target_position = player.global_position
    path = navigation_agent.get_current_path()
    path_index = 0

func _follow_path(delta: float) -> void:
    if not navigation_agent or path.size() == 0:
        # Movimiento directo hacia el jugador como fallback.
        var dir = (player.global_position - global_position)
        dir.y = 0
        if dir.length() > 0:
            velocity = dir.normalized() * move_speed
            _rotate_toward(dir.normalized(), delta)
        return

    if path_index >= path.size():
        _update_navigation_path()
        return

    var next_point = path[path_index]
    var dir = (next_point - global_position)
    dir.y = 0
    if dir.length() < 0.5:
        path_index += 1
        if path_index >= path.size():
            return
        next_point = path[path_index]
        dir = (next_point - global_position)
        dir.y = 0

    velocity = dir.normalized() * move_speed
    _rotate_toward(dir.normalized(), delta)

# --- Utilidades --------------------------------------------------------------

func _rotate_toward(direction: Vector3, delta: float) -> void:
    if direction.length() < 0.01:
        return
    var target_y = -atan2(direction.x, direction.z)
    rotation.y = lerp_angle(rotation.y, target_y, rotation_speed * delta)

func _is_dead() -> bool:
    return health and not health.is_alive()

func _animate(animation_name: String) -> void:
    var anim_player = get_node_or_null("AnimationPlayer")
    if anim_player and anim_player.has_animation(animation_name):
        anim_player.play(animation_name)
        return
    if sprite:
        var dir = velocity
        if dir.length() < 0.01:
            dir = Vector3(0, 0, 1)
        sprite.flip_h = dir.x < 0

# --- API pública -------------------------------------------------------------

func set_player(new_player: Node3D) -> void:
    player = new_player
    last_player_position = player.global_position if player else Vector3.ZERO

func set_game_manager(manager: Node) -> void:
    game_manager = manager

func get_state() -> State:
    return current_state

func take_damage(amount: int) -> void:
    if health:
        health.take_damage(amount)

# Señales de Health.
func _on_health_died() -> void:
    current_state = State.DEAD
    if game_manager and game_manager.has_method("register_enemy_defeated"):
        game_manager.register_enemy_defeated()
    died.emit(xp_value)
    print("Goblin: murió. XP=", xp_value)

func _on_health_damaged(amount: int, current: int) -> void:
    damaged.emit(amount, current)
    if current_state != State.DEAD:
        current_state = State.HIT
