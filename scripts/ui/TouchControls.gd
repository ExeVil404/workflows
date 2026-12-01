extends CanvasLayer

# TouchControls - Controles táctiles Android.
# Joystick virtual (inferior izquierda), botones de ataque/esquiva/interacción
# (inferior derecha) y zona de arrastre para rotación de cámara. Soporta
# multitouch: joystick y cámara simultáneos.

# Señales
signal move_direction(direction: Vector2)
signal attack_pressed()
signal dodge_pressed()
signal interact_pressed()
signal camera_rotate(delta: Vector2)

# --- Nodos (@onready en TouchControls.tscn) ----------------------------------
@onready var joystick_bg: Control = $JoystickContainer/JoystickBg
@onready var joystick_knob: Control = $JoystickContainer/JoystickKnob
@onready var attack_button: Button = $Buttons/AttackButton
@onready var dodge_button: Button = $Buttons/DodgeButton
@onready var interact_button: Button = $Buttons/InteractButton
@onready var camera_zone: Control = $CameraZone

# --- Configuración editable --------------------------------------------------
@export var joystick_radius: float = 100.0      # en puntos de pantalla base
@export var joystick_deadzone: float = 0.2
@export var control_size_percent: int = 100
@export var camera_zone_enabled: bool = true

# --- Estado interno ----------------------------------------------------------
var joystick_active_touch: int = -1
var joystick_origin: Vector2 = Vector2.ZERO
var joystick_position: Vector2 = Vector2.ZERO
var joystick_active: bool = false

var camera_touch_start: Vector2 = Vector2.ZERO
var camera_active_touch: int = -1
var camera_dragging: bool = false

var last_screen_size: Vector2 = Vector2.ZERO

# --- Ciclo de vida -----------------------------------------------------------

func _ready() -> void:
    _apply_control_size()
    joystick_knob.position = Vector2.ZERO
    attack_button.pressed.connect(_on_attack_pressed)
    dodge_button.pressed.connect(_on_dodge_pressed)
    interact_button.pressed.connect(_on_interact_pressed)
    # Ocultar knob hasta que haya toque.
    joystick_knob.visible = false
    last_screen_size = get_viewport().get_visible_rect().size
    print("TouchControls: listo")

func _resize_notification() -> void:
    _apply_control_size()

func _notification(what: int) -> void:
    if what == NOTIFICATION_RESIZED:
        _apply_control_size()

# --- Tamaño de controles -----------------------------------------------------

func _apply_control_size() -> void:
    var scale = control_size_percent / 100.0
    var vp = get_viewport().get_visible_rect().size
    # Escalar joystick.
    joystick_radius = 100.0 * scale
    # Reposicionar joystick en la esquina inferior izquierda.
    var margin = 40.0 * scale
    joystick_bg.position = Vector2(margin, vp.y - margin - joystick_radius * 2)
    joystick_bg.size = Vector2(joystick_radius * 2, joystick_radius * 2)
    joystick_knob.size = Vector2(joystick_radius * 0.5, joystick_radius * 0.5)

# --- Entrada táctil ----------------------------------------------------------

func _input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        _on_touch(event)
    elif event is InputEventScreenDrag:
        _on_drag(event)

func _on_touch(event: InputEventScreenTouch) -> void:
    var pos = event.position
    var idx = event.index  # índice del dedo (multitouch)

    if event.pressed:
        # Toque presionado.
        if _is_in_joystick_area(pos) and joystick_active_touch == -1:
            _start_joystick(idx, pos)
        elif camera_zone_enabled and _is_in_camera_zone(pos) and camera_active_touch == -1:
            _start_camera(idx, pos)
        else:
            # Botones: ataque, esquiva, interacción.
            _check_button_tap(pos)
    else:
        # Toque levantado.
        if joystick_active_touch == idx:
            _end_joystick()
        elif camera_active_touch == idx:
            _end_camera()

func _on_drag(event: InputEventScreenDrag) -> void:
    var pos = event.position
    var idx = event.index

    if joystick_active_touch == idx:
        _update_joystick(pos)
    elif camera_active_touch == idx:
        _update_camera(pos)

# --- Joystick -----------------------------------------------------------------

func _is_in_joystick_area(pos: Vector2) -> bool:
    var vp = get_viewport_rect().size
    var margin = 40.0 * (control_size_percent / 100.0)
    var center = Vector2(margin + joystick_radius, vp.y - margin - joystick_radius)
    return pos.distance_to(center) < joystick_radius * 1.5

func _start_joystick(idx: int, pos: Vector2) -> void:
    joystick_active_touch = idx
    joystick_active = true
    joystick_origin = pos
    joystick_knob.visible = true
    joystick_knob.position = Vector2.ZERO
    _update_joystick(pos)

func _update_joystick(pos: Vector2) -> void:
    var offset = pos - joystick_origin
    var distance = offset.length()
    var direction = offset
    if distance > joystick_radius:
        direction = offset.normalized() * joystick_radius
    joystick_position = direction

    # Mover knob.
    joystick_knob.position = direction

    # Calcular dirección normalizada con zona muerta.
    var normalized = direction / joystick_radius
    if normalized.length() < joystick_deadzone:
        normalized = Vector2.ZERO

    move_direction.emit(normalized)

func _end_joystick() -> void:
    joystick_active_touch = -1
    joystick_active = false
    joystick_knob.visible = false
    joystick_knob.position = Vector2.ZERO
    joystick_position = Vector2.ZERO
    move_direction.emit(Vector2.ZERO)

# --- Cámara ------------------------------------------------------------------

func _is_in_camera_zone(pos: Vector2) -> bool:
    if not camera_zone_enabled:
        return false
    var rect = camera_zone.get_global_rect()
    return rect.has_point(pos)

func _start_camera(idx: int, pos: Vector2) -> void:
    camera_active_touch = idx
    camera_dragging = true
    camera_touch_start = pos

func _update_camera(pos: Vector2) -> void:
    var delta = pos - camera_touch_start
    camera_touch_start = pos
    # Escala de sensibilidad.
    delta = delta * 0.003
    camera_rotate.emit(delta)

func _end_camera() -> void:
    camera_active_touch = -1
    camera_dragging = false

# --- Botones -----------------------------------------------------------------

func _check_button_tap(pos: Vector2) -> void:
    # Comprobar si el toque cae sobre algún botón (usando rect global).
    if attack_button.get_global_rect().has_point(pos):
        _on_attack_pressed()
    elif dodge_button.get_global_rect().has_point(pos):
        _on_dodge_pressed()
    elif interact_button.get_global_rect().has_point(pos):
        _on_interact_pressed()

func _on_attack_pressed() -> void:
    attack_pressed.emit()
    _flash_button(attack_button)

func _on_dodge_pressed() -> void:
    dodge_pressed.emit()
    _flash_button(dodge_button)

func _on_interact_pressed() -> void:
    interact_pressed.emit()
    _flash_button(interact_button)

func _flash_button(button: Button) -> void:
    # Feedback visual al pulsar (modular: modulación breve).
    var original = button.modulate
    button.modulate = Color(1, 1, 1, 0.6)
    await get_tree().create_timer(0.1).timeout
    if button:
        button.modulate = original

# --- API pública -------------------------------------------------------------

func set_control_size_percent(value: int) -> void:
    control_size_percent = clamp(value, 50, 200)
    _apply_control_size()

func set_joystick_deadzone(value: float) -> void:
    joystick_deadzone = clamp(value, 0.0, 0.5)

func is_joystick_active() -> bool:
    return joystick_active
