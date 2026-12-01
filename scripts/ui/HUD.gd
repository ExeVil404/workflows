extends CanvasLayer

# HUD - Interfaz de cabeza.
# Muestra HP, nivel, XP, prompt de interacción, barra de vida del enemigo,
# feedback de daño, feedback de XP, subida de nivel y botón de pausa.

# Señales
signal pause_requested()
signal interact_requested()

# --- Nodos (@onready en HUD.tscn) --------------------------------------------
@onready var hp_bar: ProgressBar = $HpContainer/HpBar
@onready var hp_label: Label = $HpContainer/HpLabel
@onready var level_label: Label = $LevelLabel
@onready var xp_bar: ProgressBar = $XpContainer/XpBar
@onready var xp_label: Label = $XpContainer/XpLabel
@onready var interact_prompt: Label = $InteractPrompt
@onready var pause_button: Button = $PauseButton
@onready var enemy_hp_container: MarginContainer = $EnemyHpContainer
@onready var enemy_hp_bar: ProgressBar = $EnemyHpContainer/EnemyHpBar
@onready var enemy_hp_label: Label = $EnemyHpContainer/EnemyHpLabel
@onready var damage_feedback: Label = $DamageFeedback
@onready var xp_feedback: Label = $XpFeedback
@onready var level_up_feedback: Label = $LevelUpFeedback

# --- Referencias -------------------------------------------------------------
var game_manager: Node = null
var progression: Node = null
var health: Node = null

# --- Estado interno ----------------------------------------------------------
var enemy_hp_target_node: Node = null
var feedback_timer: float = 0.0

# --- Ciclo de vida -----------------------------------------------------------

func _ready() -> void:
    interact_prompt.visible = false
    enemy_hp_container.visible = false
    damage_feedback.visible = false
    xp_feedback.visible = false
    level_up_feedback.visible = false
    pause_button.pressed.connect(_on_pause_pressed)
    _refresh()
    print("HUD: listo")

# --- Referencias de juego ----------------------------------------------------

func set_game_manager(manager: Node) -> void:
    game_manager = manager
    if manager and manager.has_method("get_session_summary"):
        pass

func set_progression(progression_node: Node) -> void:
    progression = progression_node
    if progression_node:
        progression_node.xp_gained.connect(_on_xp_gained)
        progression_node.level_up.connect(_on_level_up)
        progression_node.max_hp_increased.connect(_on_max_hp_increased)

func set_health(health_node: Node) -> void:
    health = health_node
    if health_node:
        health_node.health_changed.connect(_on_health_changed)
        health_node.damaged.connect(_on_damaged)

# --- Actualización de HUD ----------------------------------------------------

func _refresh() -> void:
    # HP.
    if health and health.has_method("get_hp_percent") and health.has_method("current_hp") and health.has_method("max_hp"):
        hp_bar.value = health.get_hp_percent() * 100
        hp_label.text = "HP: %d/%d" % [health.current_hp, health.max_hp]
    # Nivel y XP.
    if progression:
        level_label.text = "Nivel: %d" % [progression.current_level]
        xp_bar.value = progression.get_xp_percent() * 100
        xp_label.text = "XP: %d/%d" % [progression.current_xp, progression.get_xp_needed()]

func set_enemy_target(enemy: Node) -> void:
    enemy_hp_target_node = enemy
    if enemy:
        enemy_hp_container.visible = true
        var eh = enemy.get_node_or_null("Health")
        if eh and eh.has_method("get_hp_percent"):
            enemy_hp_bar.value = eh.get_hp_percent() * 100
            enemy_hp_label.text = "Enemigo"
    else:
        enemy_hp_container.visible = false

func _on_health_changed(current: int, maximum: int) -> void:
    if health:
        hp_bar.value = health.get_hp_percent() * 100
        hp_label.text = "HP: %d/%d" % [current, maximum]

func _on_damaged(amount: int, current: int) -> void:
    _show_damage_feedback("- %d" % [amount])

func _on_xp_gained(amount: int, total: int) -> void:
    _refresh()
    _show_xp_feedback("+ %d XP" % [amount])

func _on_level_up(new_level: int, previous_level: int) -> void:
    _refresh()
    _show_level_up_feedback("¡Nivel %d alcanzado!" % [new_level])

func _on_max_hp_increased(new_max_hp: int) -> void:
    _refresh()

# --- Feedback visual ---------------------------------------------------------

func _show_damage_feedback(text: String) -> void:
    damage_feedback.text = text
    damage_feedback.visible = true
    feedback_timer = 1.5

func _show_xp_feedback(text: String) -> void:
    xp_feedback.text = text
    xp_feedback.visible = true
    feedback_timer = 1.5

func _show_level_up_feedback(text: String) -> void:
    level_up_feedback.text = text
    level_up_feedback.visible = true
    feedback_timer = 3.0

func _process(delta: float) -> void:
    # Actualizar barra de vida del enemigo si hay objetivo.
    if enemy_hp_target_node:
        var eh = enemy_hp_target_node.get_node_or_null("Health")
        if eh and eh.has_method("get_hp_percent"):
            enemy_hp_bar.value = eh.get_hp_percent() * 100
            if eh.get_hp_percent() <= 0:
                enemy_hp_container.visible = false
                enemy_hp_target_node = null
    # Feedback temporizado.
    if feedback_timer > 0:
        feedback_timer -= delta
        if feedback_timer <= 0:
            feedback_timer = 0
            damage_feedback.visible = false
            xp_feedback.visible = false
            level_up_feedback.visible = false
    # Prompt de interacción (se controla desde Interactable; aquí solo se muestra/oculta).
    _refresh()

# --- Prompt de interacción ---------------------------------------------------

func show_interact_prompt(text: String) -> void:
    interact_prompt.text = text
    interact_prompt.visible = true

func hide_interact_prompt() -> void:
    interact_prompt.visible = false

# --- Entrada -----------------------------------------------------------------

func _on_pause_pressed() -> void:
    pause_requested.emit()

func _on_interact_pressed() -> void:
    interact_requested.emit()
