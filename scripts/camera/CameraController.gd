extends Node3D

# CameraController - Cámara en tercera persona.
# Seguimiento del jugador, rotación horizontal, ajuste vertical, distancia
# configurable, suavizado, colisión contra paredes (evitar clipping), evitar
# atravesar el suelo, sensibilidad configurable y rotación táctil.

signal camera_rotated(horizontal: float, vertical: float)
signal distance_changed(distance: float)

# --- Nodos (@onready en la escena CameraController.tscn) ---------------------
@onready var camera: Camera3D = $Camera3D
@onready var pivot: Node3D = $Pivot
@onready var collision_ray: RayCast3D = $Pivot/CollisionRay
@onready var floor_ray: RayCast3D = $FloorRay

# --- Configuración editable --------------------------------------------------
@export_group("Seguimiento")
@export var target: Node3D = null
@export var follow_speed: float = 8.0
@export var follow_offset: Vector3 = Vector3(0, 1.5, 0)

@export_group("Rotación")
@export var horizontal_angle: float = 0.0  # en radianes
@export var vertical_angle: float = -0.4   # en radianes (hacia abajo)
@export var horizontal_speed: float = 3.0  # sensibilidad
@export var vertical_speed: float = 3.0
@export var vertical_min: float = -1.4     # límite arriba (radianes)
@export var vertical_max: float = -0.2     # límite abajo (radianes)
@export var rotation_smoothing: float = 10.0

@export_group("Distancia y colisión")
@export var distance: float = 6.0
@export var min_distance: float = 2.0
@export var max_distance: float = 10.0
@export var collision_radius: float = 0.25
@export var avoid_floor: bool = true
@export var floor_margin: float = 0.5

@export_group("Táctil")
@export var touch_rotation_enabled: bool = true
@export var touch_sensitivity: float = 0.004

# --- Estado interno ----------------------------------------------------------
var current_distance: float = 6.0
var target_distance: float = 6.0
var desired_horizontal: float = 0.0
var desired_vertical: float = -0.4
var smooth_horizontal: float = 0.0
var smooth_vertical: float = -0.4
var input_vector: Vector2 = Vector2.ZERO

# --- Ciclo de vida -----------------------------------------------------------

func _ready() -> void:
    if not target:
        # Buscar jugador por nombre o grupo.
        var players = get_tree().get_nodes_in_group("player")
        if players.size() > 0:
            target = players[0]
    if not camera:
        camera = $Camera3D
    current_distance = distance
    target_distance = distance
    _update_camera_transform()
    print("CameraController: listo. Distancia=", current_distance)

func _process(delta: float) -> void:
    # Suavizar ángulos.
    smooth_horizontal = lerp_angle(smooth_horizontal, desired_horizontal, rotation_smoothing * delta)
    smooth_vertical = lerp(smooth_vertical, desired_vertical, rotation_smoothing * delta)
    smooth_vertical = clamp(smooth_vertical, vertical_min, vertical_max)

    # Suavizar distancia.
    current_distance = lerp(current_distance, target_distance, follow_speed * delta)

    # Seguir al objetivo (posición).
    if target:
        var target_pos = target.global_position + follow_offset
        global_position = global_position.lerp(target_pos, follow_speed * delta)

    # Aplicar colisión y transform.
    _update_camera_transform()

# --- Entrada de rotación -----------------------------------------------------

func rotate_by(delta_horizontal: float, delta_vertical: float) -> void:
    if not touch_rotation_enabled:
        return
    desired_horizontal += delta_horizontal * horizontal_speed
    desired_vertical += delta_vertical * vertical_speed
    desired_vertical = clamp(desired_vertical, vertical_min, vertical_max)
    camera_rotated.emit(desired_horizontal, desired_vertical)

func set_horizontal_angle(angle: float) -> void:
    desired_horizontal = angle

func set_vertical_angle(angle: float) -> void:
    desired_vertical = clamp(angle, vertical_min, vertical_max)

# Rotación táctil (llamada desde TouchControls).
func on_touch_rotate(delta: Vector2) -> void:
    if not touch_rotation_enabled:
        return
    desired_horizontal -= delta.x * touch_sensitivity
    desired_vertical -= delta.y * touch_sensitivity
    desired_vertical = clamp(desired_vertical, vertical_min, vertical_max)
    camera_rotated.emit(desired_horizontal, desired_vertical)

# --- Colisión (evitar clipping a través de paredes/suelo) -------------------

func _update_camera_transform() -> void:
    if not target:
        return

    # Calcular dirección de la cámara desde los ángulos.
    var direction = _direction_from_angles(smooth_horizontal, smooth_vertical)

    # Posición ideal de la cámara (detrás del objetivo).
    var ideal_position = target.global_position + follow_offset - direction * current_distance

    # Raycast para detectar colisión entre el objetivo y la cámara ideal.
    var collided_distance = current_distance
    if collision_ray:
        collision_ray.global_position = target.global_position + follow_offset
        # Dirigir el raycast hacia la cámara ideal.
        var to_camera = (ideal_position - collision_ray.global_position).normalized()
        collision_ray.target_position = to_camera * (current_distance + collision_radius)
        var hit = collision_ray.is_colliding()
        if hit:
            var hit_point = collision_ray.get_collision_point()
            var hit_normal = collision_ray.get_collision_normal()
            # Colocar la cámara justo antes del punto de impacto.
            collided_distance = (hit_point - collision_ray.global_position).length() - collision_radius
            collided_distance = clamp(collided_distance, min_distance, current_distance)
            # Desplazarse un poco por la normal para evitar hundirse en la pared.
            ideal_position = hit_point + hit_normal * collision_radius

    # Evitar atravesar el suelo.
    if avoid_floor and floor_ray:
        floor_ray.global_position = ideal_position
        floor_ray.target_position = Vector3(0, -10, 0)
        floor_ray.force_raycast_update()
        if floor_ray.is_colliding():
            var hit_point = floor_ray.get_collision_point()
            var min_y = hit_point.y + floor_margin
            if ideal_position.y < min_y:
                ideal_position.y = min_y

    # Limitar distancia.
    collided_distance = clamp(collided_distance, min_distance, max_distance)

    # Aplicar posición y rotación.
    global_position = ideal_position
    look_at(target.global_position + follow_offset, Vector3(0, 1, 0))

    # Actualizar cámara hija (FOV, etc.).
    if camera:
        camera.global_position = global_position
        camera.look_at(target.global_position + follow_offset, Vector3(0, 1, 0))

    distance_changed.emit(collided_distance)

func _direction_from_angles(horizontal: float, vertical: float) -> Vector3:
    var sx = sin(horizontal)
    var cx = cos(horizontal)
    var sy = sin(vertical)
    var cy = cos(vertical)
    return Vector3(-sx * cy, sy, -cx * cy).normalized()

# --- API pública -------------------------------------------------------------

func set_target(new_target: Node3D) -> void:
    target = new_target

func set_distance(new_distance: float) -> void:
    target_distance = clamp(new_distance, min_distance, max_distance)
    distance = target_distance
    current_distance = target_distance

func set_sensitivity(horizontal: float, vertical: float) -> void:
    horizontal_speed = horizontal
    vertical_speed = vertical

func get_pivot_position() -> Vector3:
    if target:
        return target.global_position + follow_offset
    return global_position
