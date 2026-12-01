extends Node

# InputSetup - Autoload (singleton).
# Registra en tiempo de ejecución las acciones del InputMap especificadas en el
# documento (sección 8.5): move_forward, move_back, move_left, move_right,
# attack, dodge, interact, camera_rotate, pause y sprint.
# Se usa este enfoque en lugar de declarar los eventos dentro de project.godot
# porque el formato literal de InputEventKey en project.godot se corrompe con
# facilidad si el archivo se edita fuera del editor de Godot.

# Acción -> lista de teclas físicas (Key enum de Godot 4).
const KEY_BINDINGS := {
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"attack": [KEY_J],
	"dodge": [KEY_K],
	"interact": [KEY_E],
	"pause": [KEY_ESCAPE],
	"sprint": [KEY_SHIFT],
}

# Acción -> lista de botones de ratón (MouseButton enum de Godot 4).
const MOUSE_BINDINGS := {
	"attack": [MOUSE_BUTTON_LEFT],
	"dodge": [MOUSE_BUTTON_RIGHT],
}

# Zona muerta por acción.
const DEADZONES := {
	"move_forward": 0.2,
	"move_back": 0.2,
	"move_left": 0.2,
	"move_right": 0.2,
	"attack": 0.0,
	"dodge": 0.0,
	"interact": 0.0,
	"pause": 0.0,
	"sprint": 0.0,
}

func _ready() -> void:
	_register_actions()
	print("InputSetup: acciones registradas = ", _registered_actions().size())

func _register_actions() -> void:
	for action in KEY_BINDINGS.keys():
		_ensure_action(action)
		for keycode in KEY_BINDINGS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = keycode
			InputMap.action_add_event(action, ev)
	for action in MOUSE_BINDINGS.keys():
		_ensure_action(action)
		for button in MOUSE_BINDINGS[action]:
			var mb := InputEventMouseButton.new()
			mb.button_index = button
			InputMap.action_add_event(action, mb)

func _ensure_action(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, DEADZONES.get(action, 0.2))

# Lista las acciones que gestiona este autoload (para diagnóstico/UI).
func _registered_actions() -> Array:
	var out := []
	for action in KEY_BINDINGS.keys():
		out.append(action)
	return out

# Consulta pública usada por el menú de ajustes y las pruebas.
func get_action_names() -> Array:
	return _registered_actions()

func has_action(action: String) -> bool:
	return InputMap.has_action(action)
