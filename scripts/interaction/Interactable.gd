extends Node

# Interactable - Interfaz base reutilizable para objetos interactuables.
# Cualquier nodo que agregue este script (o lo herede) se vuelve detectable por
# el jugador, muestra un prompt y responde a la acción "interact".

signal interacted(player: Node)
signal prompt_shown(text: String)
signal prompt_hidden()

# --- Configuración editable --------------------------------------------------
@export var interaction_enabled: bool = true
@export var interaction_distance: float = 3.0
@export var prompt_text: String = "Interactuar"
@export var prompt_key: String = "E"

# --- Estado interno ----------------------------------------------------------
var is_interacting: bool = false
var player_in_range: Node = null

# --- API pública -------------------------------------------------------------

func can_interact(player: Node) -> bool:
    if not interaction_enabled:
        return false
    if player_in_range != player:
        return false
    return true

func interact(player: Node) -> void:
    if not can_interact(player):
        return
    is_interacting = true
    interacted.emit(player)
    print("Interactable: ", name, " interactuado por ", player.name)

func on_player_entered(player: Node) -> void:
    player_in_range = player
    prompt_shown.emit(prompt_text)

func on_player_exited(player: Node) -> void:
    if player_in_range == player:
        player_in_range = null
        prompt_hidden.emit()

func set_interaction_enabled(enabled: bool) -> void:
    interaction_enabled = enabled

func set_prompt_text(text: String) -> void:
    prompt_text = text

# --- Utilidad: distancia al jugador -----------------------------------------

func distance_to_player(player: Node) -> float:
    if player is Node3D and self is Node3D:
        return (self as Node3D).global_position.distance_to(player.global_position)
    return 99999.0
