extends CanvasLayer

# PauseMenu - Menú de pausa.
# Reanudar, reiniciar prueba, ajustes, salir.

signal resume_requested()
signal restart_requested()
signal settings_requested()
signal exit_requested()

# --- Nodos (@onready en PauseMenu.tscn) --------------------------------------
@onready var resume_button: Button = $Container/ResumeButton
@onready var restart_button: Button = $Container/RestartButton
@onready var settings_button: Button = $Container/SettingsButton
@onready var exit_button: Button = $Container/ExitButton
@onready var container: Control = $Container

# --- Ciclo de vida -----------------------------------------------------------

func _ready() -> void:
    visible = false
    container.visible = false
    resume_button.pressed.connect(_on_resume_pressed)
    restart_button.pressed.connect(_on_restart_pressed)
    settings_button.pressed.connect(_on_settings_pressed)
    exit_button.pressed.connect(_on_exit_pressed)

func show_menu() -> void:
    visible = true
    container.visible = true
    get_tree().set_pause(true)

func hide_menu() -> void:
    visible = false
    container.visible = false
    get_tree().set_pause(false)

# --- Entradas ----------------------------------------------------------------

func _on_resume_pressed() -> void:
    hide_menu()
    resume_requested.emit()

func _on_restart_pressed() -> void:
    hide_menu()
    restart_requested.emit()

func _on_settings_pressed() -> void:
    hide_menu()
    settings_requested.emit()

func _on_exit_pressed() -> void:
    hide_menu()
    exit_requested.emit()
