extends StaticBody3D

# Chest - Cofre interactivo.
# Estados: cerrado / abierto. Detectable por el jugador, muestra prompt, se abre
# con el botón de interacción, entrega recompensa y no se puede abrir repetidamente.
# Feedback visual al abrirse. Persistencia durante la sesión (estado en memoria).

# Señales
signal opened()
prompt_shown(text: String)
prompt_hidden()
reward_granted(item: String, amount: int, xp: int)

# --- Configuración editable --------------------------------------------------
@export var interaction_distance: float = 3.0
@export var prompt_text: String = "Abrir cofre"
@export var reward_item: String = "Poción de vida"
@export var reward_amount: int = 1
@export var reward_xp: int = 50
@export var open_animation: String = "open"

# --- Nodos internos ----------------------------------------------------------
@onready var interaction_area: Area3D = $InteractionArea
@onready var model: Node3D = $Model
@onready var sprite: Sprite3D = $Model/Sprite3D
@onready var animation_player: AnimationPlayer = $Model/AnimationPlayer

# --- Estado interno ----------------------------------------------------------
var is_opened: bool = false
var player_in_range: Node = null
var game_manager: Node = null

# --- Ciclo de vida -----------------------------------------------------------

func _ready() -> void:
    if not interaction_area:
        interaction_area = $InteractionArea
    interaction_area.body_entered.connect(_on_body_entered)
    interaction_area.body_exited.connect(_on_body_exited)
    # Estado inicial cerrado.
    _set_visual_state(false)
    print("Chest: listo. Abierto=", is_opened)

# --- Detección de jugador ----------------------------------------------------

func _on_body_entered(body: Node) -> void:
    if body.is_in_group("player"):
        player_in_range = body
        prompt_shown.emit(prompt_text)

func _on_body_exited(body: Node) -> void:
    if body.is_in_group("player") and player_in_range == body:
        player_in_range = null
        prompt_hidden.emit()

# --- Interacción -------------------------------------------------------------

func interact(player: Node) -> void:
    if is_opened:
        # Ya abierto: no reapertura.
        prompt_shown.emit("Vacío")
        return
    if player_in_range != player:
        return
    _open()

func _open() -> void:
    is_opened = true
    opened.emit()
    _set_visual_state(true)

    # Entregar recompensa.
    if reward_amount > 0:
        reward_granted.emit(reward_item, reward_amount, reward_xp)

    # Notificar al GameManager para progresión/inventario.
    if game_manager and game_manager.has_method("register_chest_opened"):
        game_manager.register_chest_opened()
    if game_manager and game_manager.has_method("add_xp"):
        game_manager.add_xp(reward_xp)

    # Añadir al inventario si existe.
    var inventory = get_node_or_null("/root/Inventory") or get_node_or_null("Inventory")
    if inventory and inventory.has_method("add_item"):
        inventory.add_item(reward_item, reward_amount)

    print("Chest: abierto. Recompensa=", reward_item, "x", reward_amount, "XP=", reward_xp)

# --- Feedback visual ---------------------------------------------------------

func _set_visual_state(opened: bool) -> void:
    if animation_player and animation_player.has_animation(open_animation):
        if opened:
            animation_player.play(open_animation)
        else:
            animation_player.play("idle")
    if sprite:
        # Cambiar color para indicar estado (cerrado = verde, abierto = gris).
        if opened:
            sprite.modulate = Color(0.6, 0.6, 0.6, 1)
        else:
            sprite.modulate = Color(0.8, 0.8, 0.2, 1)

# --- API pública -------------------------------------------------------------

func is_chest_opened() -> bool:
    return is_opened

func set_game_manager(manager: Node) -> void:
    game_manager = manager

func set_reward(item: str, amount: int, xp: int) -> void:
    reward_item = item
    reward_amount = amount
    reward_xp = xp
