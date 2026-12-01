extends CharacterBody3D

# Player - Personaje controlable en tercera persona (CharacterBody3D).
# Máquina de estados: Idle, Move, Attack, Dodge, Hit, Dead.
# Movimiento relativo a la cámara, aceleración/desaceleración, rotación gradual,
# gravedad, colisión, sprint opcional. Todos los valores son editables.

# Señales
signal state_changed(previous: int, current: int)
signal attacked(combo_index: int)
signal dodged(direction: Vector3)
signal hit_taken(amount: int)
signal died()
signal interacted()

# --- Estados -----------------------------------------------------------------
enum State { IDLE, MOVE, ATTACK, DODGE, HIT, DEAD }

# --- Configuración editable (balance, sin valores hardcodeados en lógica) ----
@export_group("Movimiento")
@export var walk_speed: float = 5.0
@export var sprint_speed: float = 8.0
@export var acceleration: float = 12.0
@export var deceleration: float = 10.0
@export var rotation_speed: float = 10.0
@export var sprint_enabled: bool = true

@export_group("Gravedad y colisión")
@export var gravity: float = -9.8
@export var jump_velocity: float = 0.0  # Salto desactivado por defecto (ARPG terrestre)
@export var slide_on_slope: bool = true

@export_group("Ataque y combo")
@export var attack_reach: float = 2.5
@export var attack_radius: float = 1.2
@export var attack_cooldown: float = 0.6
@export var combo_window: float = 0.5
@export var attack_damage: int = 10
@export var hitbox_active_duration: float = 0.25

@export_group("Esquiva")
@export var dodge_speed: float = 14.0
@export var dodge_duration: float = 0.4
@export var dodge_cooldown: float = 1.5
@export var dodge_invulnerable: bool = true
@export var dodge_invulnerable_seconds: float = 0.6

# --- Nodos internos (@onready se asignan en la escena Player.tscn) -----------
@onready var health: Health = $Health
@onready var model: Node3D = $Model
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var hitbox: Area3D = $Hitbox
@onready var sprite: Sprite3D = $Model/Sprite3D

# Referencias (se inyectan desde GameManager / cámara / controles).
var camera_pivot: Node3D = null
var combat_controller: Node = null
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

var velocity_input: Vector3 = Vector3.ZERO
var move_direction: Vector3 = Vector3.ZERO
var facing_direction: Vector3 = Vector3(0, 0, 1)

# Ataque / combo
var combo_index: int = 0
var combo_timer: float = 0.0
var attack_timer: float = 0.0
var hitbox_timer: float = 0.0
var can_attack: bool = true

# Esquiva
var dodge_timer: float = 0.0
var dodge_cooldown_timer: float = 0.0
var dodge_velocity: Vector3 = Vector3.ZERO

# Hit / muerte
var hit_reaction_timer: float = 0.0

# --- Ciclo de vida -----------------------------------------------------------

func _ready() -> void:
    if not health:
        health = $Health
    if health:
        health.died.connect(_on_health_died)
        health.respawned.connect(_on_health_respawned)
        health.damaged.connect(_on_health_damaged)
    # Desactivar hitbox al inicio.
    if hitbox:
        hitbox.monitoring = false
        hitbox.monitorable = false
    current_state = State.IDLE
    print("Player: listo. Estado=", current_state)

func _physics_process(delta: float) -> void:
    # Actualizar temporizadores.
    _update_timers(delta)

    match current_state:
        State.IDLE: _process_idle(delta)
        State.MOVE: _process_move(delta)
        State.ATTACK: _process_attack(delta)
        State.DODGE: _process_dodge(delta)
        State.HIT: _process_hit(delta)
        State.DEAD: _process_dead(delta)

    # Aplicar gravedad siempre que no esté en el suelo (salvo muerto).
    if current_state != State.DEAD and not is_on_floor():
        velocity.y += gravity * delta

    move_and_slide()

# --- Temporizadores ----------------------------------------------------------

func _update_timers(delta: float) -> void:
    if combo_timer > 0:
        combo_timer -= delta
        if combo_timer <= 0:
            combo_timer = 0
            combo_index = 0
    if attack_timer > 0:
        attack_timer -= delta
        if attack_timer <= 0:
            attack_timer = 0
            can_attack = true
    if hitbox_timer > 0:
        hitbox_timer -= delta
        if hitbox_timer <= 0:
            hitbox_timer = 0
            _deactivate_hitbox()
    if dodge_cooldown_timer > 0:
        dodge_cooldown_timer -= delta
        if dodge_cooldown_timer <= 0:
            dodge_cooldown_timer = 0
    if hit_reaction_timer > 0:
        hit_reaction_timer -= delta
        if hit_reaction_timer <= 0:
            hit_reaction_timer = 0

# --- Máquina de estados: entrada / salida ------------------------------------

func _on_enter_state(new_state: State) -> void:
    match new_state:
        State.IDLE:
            _animate("idle")
        State.MOVE:
            _animate("run")
        State.ATTACK:
            _start_attack()
        State.DODGE:
            _start_dodge()
        State.HIT:
            _start_hit_reaction()
        State.DEAD:
            _start_death()

func _on_exit_state(old_state: State) -> void:
    match old_state:
        State.ATTACK:
            _deactivate_hitbox()
        State.DODGE:
            pass
        State.HIT:
            pass

# --- Procesamiento por estado ------------------------------------------------

func _process_idle(delta: float) -> void:
    # Fricción: detenerse completamente si no hay entrada.
    velocity = velocity.move_toward(Vector3.ZERO, deceleration * delta)
    move_direction = Vector3.ZERO

    # Transiciones.
    if _is_dead():
        current_state = State.DEAD
        return
    if _is_hit_reaction():
        current_state = State.HIT
        return
    if Input.is_action_just_pressed("dodge") and _can_dodge():
        current_state = State.DODGE
        return
    if Input.is_action_just_pressed("attack") and can_attack:
        current_state = State.ATTACK
        return
    if velocity_input.length() > 0.1:
        current_state = State.MOVE
        return

    _apply_facing_rotation(delta)

func _process_move(delta: float) -> void:
    var target_velocity = _get_camera_relative_move_direction() * _current_move_speed()
    velocity = velocity.move_toward(target_velocity, acceleration * delta)
    move_direction = velocity.normalized()

    # Transiciones.
    if _is_dead():
        current_state = State.DEAD
        return
    if _is_hit_reaction():
        current_state = State.HIT
        return
    if Input.is_action_just_pressed("dodge") and _can_dodge():
        current_state = State.DODGE
        return
    if Input.is_action_just_pressed("attack") and can_attack:
        current_state = State.ATTACK
        return
    if velocity_input.length() <= 0.1:
        current_state = State.IDLE
        return

    _apply_facing_rotation(delta)

func _process_attack(delta: float) -> void:
    # Durante el ataque se detiene el movimiento.
    velocity = velocity.move_toward(Vector3.ZERO, deceleration * delta)

    # Actualizar hitbox durante la ventana activa.
    if hitbox_timer > 0:
        _refresh_hitbox_position()

    # Transición: volver a IDLE/MOVE al terminar el ataque.
    if attack_timer <= 0 and hitbox_timer <= 0:
        if velocity_input.length() > 0.1:
            current_state = State.MOVE
        else:
            current_state = State.IDLE
        return

    # Rotar hacia la dirección de ataque (frente por defecto).
    _apply_facing_rotation(delta)

func _process_dodge(delta: float) -> void:
    velocity = dodge_velocity

    if dodge_timer <= 0:
        # Fin de la esquiva.
        _end_dodge()
        if velocity_input.length() > 0.1:
            current_state = State.MOVE
        else:
            current_state = State.IDLE
        return

func _process_hit(delta: float) -> void:
    velocity = velocity.move_toward(Vector3.ZERO, deceleration * delta)
    _animate("hit")

    if hit_reaction_timer <= 0:
        if _is_dead():
            current_state = State.DEAD
        elif velocity_input.length() > 0.1:
            current_state = State.MOVE
        else:
            current_state = State.IDLE

func _process_dead(delta: float) -> void:
    velocity = Vector3.ZERO
    _animate("death")
    # Desactivar colisión.
    if collision_shape:
        collision_shape.disabled = true

# --- Entrada y movimiento ----------------------------------------------------

func _get_camera_relative_move_direction() -> Vector3:
    if not camera_pivot:
        # Fallback: dirección del nodo mismo.
        var forward = -global_transform.basis.z
        var right = global_transform.basis.x
        forward.y = 0
        right.y = 0
        return (forward * velocity_input.z + right * velocity_input.x).normalized()

    var cam_forward = -camera_pivot.global_transform.basis.z
    var cam_right = camera_pivot.global_transform.basis.x
    cam_forward.y = 0
    cam_right.y = 0
    cam_forward = cam_forward.normalized()
    cam_right = cam_right.normalized()

    var dir = (cam_forward * velocity_input.z + cam_right * velocity_input.x)
    return dir.normalized() if dir.length() > 0 else Vector3.ZERO

func _current_move_speed() -> float:
    if sprint_enabled and Input.is_action_pressed("sprint"):
        return sprint_speed
    return walk_speed

func _apply_facing_rotation(delta: float) -> void:
    var move_dir = move_direction
    if move_dir.length() < 0.01:
        move_dir = facing_direction
    if move_dir.length() < 0.01:
        return

    var target_y = -atan2(move_dir.x, move_dir.z)
    var current_y = rotation.y
    var new_y = lerp_angle(current_y, target_y, rotation_speed * delta)
    rotation.y = new_y
    facing_direction = Vector3(sin(new_y), 0, cos(new_y))

# --- Ataque y combo ----------------------------------------------------------

func _start_attack() -> void:
    if not can_attack:
        return
    can_attack = false
    attack_timer = attack_cooldown
    combo_timer = combo_window
    combo_index += 1
    if combo_index > 3:
        combo_index = 1

    _animate("attack_" + str(combo_index))
    attacked.emit(combo_index)

    # Activar hitbox tras un pequeño retraso (ventana apropiada).
    hitbox_timer = hitbox_active_duration
    _activate_hitbox()

    # Notificar al CombatController si existe (golpe confirmado se registra allí).
    if combat_controller and combat_controller.has_method("register_attack_hit"):
        # Se llamará realmente cuando el hitbox detecte un enemigo.
        pass

func _activate_hitbox() -> void:
    if not hitbox:
        return
    hitbox.monitoring = true
    hitbox.monitorable = true
    hitbox.collision_layer = 2  # ataque
    hitbox.collision_mask = 4   # enemigos
    hitbox_timer = hitbox_active_duration

func _refresh_hitbox_position() -> void:
    if not hitbox:
        return
    # Posicionar el hitbox delante del jugador.
    var front = -global_transform.basis.z
    front.y = 0
    hitbox.global_position = global_position + front.normalized() * (attack_reach * 0.5)
    hitbox.global_position.y = global_position.y

func _deactivate_hitbox() -> void:
    if hitbox:
        hitbox.monitoring = false
        hitbox.monitorable = false

# Detectar golpes mediante el área del hitbox.
func _on_hitbox_body_entered(body: Node) -> void:
    if hitbox_timer <= 0:
        return
    var health_node = body.get_node_or_null("Health") or body.get_node_or_null("../Health")
    if health_node and health_node.has_method("take_damage"):
        health_node.take_damage(attack_damage)
        print("Player: golpe a ", body.name, " daño=", attack_damage)
        # Registrar golpe confirmado en el CombatController.
        if combat_controller and combat_controller.has_method("on_hit_confirmed"):
            combat_controller.on_hit_confirmed(body, attack_damage)

# --- Esquiva -----------------------------------------------------------------

func _can_dodge() -> bool:
    return dodge_cooldown_timer <= 0 and current_state != State.DEAD and current_state != State.HIT

func _start_dodge() -> void:
    # Dirección de esquiva: dirección de movimiento; si no hay, frente.
    var dir = move_direction
    if dir.length() < 0.01:
        dir = facing_direction
    dir.y = 0
    dir = dir.normalized()

    dodge_velocity = dir * dodge_speed
    dodge_timer = dodge_duration
    dodge_cooldown_timer = dodge_cooldown

    if dodge_invulnerable and health:
        health.force_invulnerable(dodge_invulnerable_seconds)

    _animate("dodge")
    dodged.emit(dir)
    print("Player: esquiva hacia ", dir)

func _end_dodge() -> void:
    dodge_velocity = Vector3.ZERO
    dodge_timer = 0

# --- Hit / muerte ------------------------------------------------------------

func _is_dead() -> bool:
    return health and not health.is_alive()

func _is_hit_reaction() -> bool:
    return hit_reaction_timer > 0

func _start_hit_reaction() -> void:
    hit_reaction_timer = 0.5
    _animate("hit")
    print("Player: reacción de impacto")

func _start_death() -> void:
    _animate("death")
    died.emit()
    print("Player: murió")

# --- Interacción -------------------------------------------------------------

func interact() -> void:
    if current_state == State.DEAD or current_state == State.HIT:
        return
    interacted.emit()
    print("Player: interacción")

# --- Animación (fallback visual si no hay modelo rigged) ---------------------

func _animate(animation_name: String) -> void:
    # Intenta reproducir en AnimationPlayer si existe.
    var anim_player = get_node_or_null("AnimationPlayer")
    if anim_player and anim_player.has_animation(animation_name):
        anim_player.play(animation_name)
        return
    # Fallback: voltear sprite hacia la dirección de movimiento (personaje provisional).
    if sprite:
        var dir = move_direction
        if dir.length() < 0.01:
            dir = facing_direction
        # Voltear horizontalmente según el eje X de la dirección.
        sprite.flip_h = dir.x < 0

# --- API pública -------------------------------------------------------------

func set_velocity_input(input: Vector3) -> void:
    velocity_input = input.clamped(Vector3(-1, -1, -1), Vector3(1, 1, 1))

func set_camera_pivot(pivot: Node3D) -> void:
    camera_pivot = pivot

func set_combat_controller(controller: Node) -> void:
    combat_controller = controller

func set_game_manager(manager: Node) -> void:
    game_manager = manager

func get_state() -> State:
    return current_state

func is_attacking() -> bool:
    return current_state == State.ATTACK

func is_dodging() -> bool:
    return current_state == State.DODGE

func respawn_at(position: Vector3) -> void:
    global_position = position
    if collision_shape:
        collision_shape.disabled = false
    velocity = Vector3.ZERO
    combo_index = 0
    combo_timer = 0
    attack_timer = 0
    hitbox_timer = 0
    dodge_timer = 0
    dodge_cooldown_timer = 0
    hit_reaction_timer = 0
    if health:
        health.respawn(position)
    current_state = State.IDLE
    print("Player: respawn en ", position)

# Señales de Health.
func _on_health_died() -> void:
    current_state = State.DEAD

func _on_health_respawned() -> void:
    # Se gestiona desde respawn_at.
    pass

func _on_health_damaged(amount: int, current: int) -> void:
    hit_taken.emit(amount, current)
    if current_state != State.DEAD:
        current_state = State.HIT
