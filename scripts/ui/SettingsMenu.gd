extends CanvasLayer

# SettingsMenu - Menú de ajustes.
# Sensibilidad cámara, tamaño controles, volumen, calidad gráfica, FPS objetivo,
# resolución interna, sombras, preset gráfico. Persiste en SettingsManager.

signal back_requested()

# --- Nodos (@onready en SettingsMenu.tscn) -----------------------------------
@onready var sensitivity_slider: HSlider = $Container/SensitivitySlider
@onready var sensitivity_label: Label = $Container/SensitivityLabel
@onready var control_size_slider: HSlider = $Container/ControlSizeSlider
@onready var control_size_label: Label = $Container/ControlSizeLabel
@onready var volume_slider: HSlider = $Container/VolumeSlider
@onready var volume_label: Label = $Container/VolumeLabel
@onready var fps_option: OptionButton = $Container/FpsOption
@onready var resolution_option: OptionButton = $Container/ResolutionOption
@onready var shadows_check: CheckButton = $Container/ShadowsCheck
@onready var preset_option: OptionButton = $Container/PresetOption
@onready var back_button: Button = $Container/BackButton
@onready var container: Control = $Container

# --- Referencia al SettingsManager (autoload) --------------------------------
var settings: Node = null

# --- Ciclo de vida -----------------------------------------------------------

func _ready() -> void:
    visible = false
    container.visible = false
    # Obtener SettingsManager desde el árbol (autoload).
    settings = get_node_or_null("/root/SettingsManager")
    if not settings:
        # Buscar en grupo autoload.
        var objs = get_tree().get_nodes_in_group("settings")
        if objs.size() > 0:
            settings = objs[0]

    # Configurar opciones.
    fps_option.clear()
    fps_option.add_item("30 FPS")
    fps_option.add_item("60 FPS")
    fps_option.selected = 1 if settings and settings.target_fps == 60 else 0

    resolution_option.clear()
    resolution_option.add_item("25%")
    resolution_option.add_item("50%")
    resolution_option.add_item("75%")
    resolution_option.add_item("100%")

    preset_option.clear()
    preset_option.add_item("Low")
    preset_option.add_item("Medium")
    preset_option.add_item("High")

    # Conectar señales.
    sensitivity_slider.value_changed.connect(_on_sensitivity_changed)
    control_size_slider.value_changed.connect(_on_control_size_changed)
    volume_slider.value_changed.connect(_on_volume_changed)
    fps_option.item_selected.connect(_on_fps_selected)
    resolution_option.item_selected.connect(_on_resolution_selected)
    shadows_check.toggled.connect(_on_shadows_toggled)
    preset_option.item_selected.connect(_on_preset_selected)
    back_button.pressed.connect(_on_back_pressed)

    _load_settings()
    print("SettingsMenu: listo")

func _load_settings() -> void:
    if not settings:
        return
    sensitivity_slider.value = settings.camera_sensitivity
    sensitivity_label.text = "Sensibilidad cámara: %.1f" % [settings.camera_sensitivity]
    control_size_slider.value = settings.control_size_percent
    control_size_label.text = "Tamaño controles: %d%%" % [settings.control_size_percent]
    volume_slider.value = settings.volume_master
    volume_label.text = "Volumen: %.0f%%" % [settings.volume_master * 100]
    shadows_check.pressed = settings.shadows_enabled
    _select_preset(settings.graphics_preset)

# --- Cambios -----------------------------------------------------------------

func _on_sensitivity_changed(value: float) -> void:
    sensitivity_label.text = "Sensibilidad cámara: %.1f" % [value]
    if settings and settings.has_method("set_camera_sensitivity"):
        settings.set_camera_sensitivity(value)

func _on_control_size_changed(value: float) -> void:
    control_size_label.text = "Tamaño controles: %d%%" % [int(value)]
    if settings and settings.has_method("set_control_size_percent"):
        settings.set_control_size_percent(int(value))

func _on_volume_changed(value: float) -> void:
    volume_label.text = "Volumen: %d%%" % [int(value * 100)]
    if settings and settings.has_method("set_volume_master"):
        settings.set_volume_master(value)

func _on_fps_selected(index: int) -> void:
    var fps = 30 if index == 0 else 60
    if settings and settings.has_method("set_target_fps"):
        settings.set_target_fps(fps)

func _on_resolution_selected(index: int) -> void:
    var percents = [25, 50, 75, 100]
    var p = percents[index] if index < percents.size() else 100
    if settings and settings.has_method("set_internal_resolution_percent"):
        settings.set_internal_resolution_percent(p)

func _on_shadows_toggled(pressed: bool) -> void:
    if settings and settings.has_method("set_shadows_enabled"):
        settings.set_shadows_enabled(pressed)

func _on_preset_selected(index: int) -> void:
    var names = ["low", "medium", "high"]
    var name = names[index] if index < names.size() else "medium"
    if settings and settings.has_method("apply_preset"):
        settings.apply_preset(name)
    _select_preset(name)
    _load_settings()

func _select_preset(name: String) -> void:
    var names = ["low", "medium", "high"]
    for i in range(names.size()):
        if names[i] == name:
            preset_option.selected = i
            break

# --- Guardar al salir --------------------------------------------------------

func _on_back_pressed() -> void:
    if settings and settings.has_method("save"):
        settings.save()
    hide_menu()
    back_requested.emit()

func show_menu() -> void:
    visible = true
    container.visible = true
    _load_settings()

func hide_menu() -> void:
    visible = false
    container.visible = false
