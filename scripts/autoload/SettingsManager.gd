extends Node

# SettingsManager - Autoload (singleton).
# Ajustes editables y persistentes durante la sesión. Todos los valores son
# editables desde el menú y no están hardcodeados en la lógica de juego.
# La persistencia local se guarda en `user://settings.save` cuando el entorno
# lo permite; de lo contrario se mantiene solo en memoria de la sesión.

signal setting_changed(name: String, value: Variant)
signal settings_applied()

# --- Categorías de ajuste ----------------------------------------------------

# Sensibilidad de cámara (0.1 .. 3.0).
@export_range(0.1, 3.0, 0.1) var camera_sensitivity: float = 1.0
# Tamaño de controles táctiles en porcentaje de pantalla (50 .. 200).
@export_range(50, 200, 10) var control_size_percent: int = 100
# Volumen maestro (0.0 .. 1.0).
@export_range(0.0, 1.0, 0.05) var volume_master: float = 0.8
# Volumen de efectos (0.0 .. 1.0).
@export_range(0.0, 1.0, 0.05) var volume_sfx: float = 0.8
# Calidad gráfica: "low", "medium", "high".
@export var graphics_quality: String = "medium"
# FPS objetivo: 30 o 60.
@export var target_fps: int = 60
# Resolución interna para renderizado pixelado (porcentaje de pantalla).
@export_range(25, 100, 25) var internal_resolution_percent: int = 100
# Activar/desactivar sombras.
@export var shadows_enabled: bool = true
# Preset gráfico aplicado (low/medium/high).
@export var graphics_preset: String = "medium"

# Modo Pixel Stacking: "volumetric", "pixelated", "hybrid".
@export var pixelstack_mode: String = "hybrid"
# Tamaño de píxel para renderizado pixelado (escala).
@export_range(1, 8, 1) var pixel_size: int = 2

# Valores leídos solo (no editables desde UI directamente).
var vsync_enabled: bool = true

# Ruta de guardado local.
const SAVE_PATH: String = "user://settings.save"

func _ready() -> void:
    _load()
    apply_to_engine()
    print("SettingsManager: ajustes cargados. Calidad=", graphics_quality, "FPS=", target_fps)

# --- Setters que notifican ---------------------------------------------------

func set_camera_sensitivity(value: float) -> void:
    camera_sensitivity = clamp(value, 0.1, 3.0)
    setting_changed.emit("camera_sensitivity", camera_sensitivity)
    apply_to_engine()

func set_control_size_percent(value: int) -> void:
    control_size_percent = clamp(value, 50, 200)
    setting_changed.emit("control_size_percent", control_size_percent)

func set_volume_master(value: float) -> void:
    volume_master = clamp(value, 0.0, 1.0)
    setting_changed.emit("volume_master", volume_master)
    _apply_audio()

func set_volume_sfx(value: float) -> void:
    volume_sfx = clamp(value, 0.0, 1.0)
    setting_changed.emit("volume_sfx", volume_sfx)
    _apply_audio()

func set_graphics_quality(value: String) -> void:
    graphics_quality = value
    graphics_preset = value
    setting_changed.emit("graphics_quality", graphics_quality)
    apply_to_engine()

func set_target_fps(value: int) -> void:
    target_fps = clamp(value, 15, 120)
    setting_changed.emit("target_fps", target_fps)
    apply_to_engine()

func set_internal_resolution_percent(value: int) -> void:
    internal_resolution_percent = clamp(value, 25, 100)
    setting_changed.emit("internal_resolution_percent", internal_resolution_percent)
    apply_to_engine()

func set_shadows_enabled(value: bool) -> void:
    shadows_enabled = value
    setting_changed.emit("shadows_enabled", shadows_enabled)
    apply_to_engine()

func set_pixelstack_mode(value: String) -> void:
    pixelstack_mode = value
    setting_changed.emit("pixelstack_mode", pixelstack_mode)

func set_pixel_size(value: int) -> void:
    pixel_size = clamp(value, 1, 8)
    setting_changed.emit("pixel_size", pixel_size)

# --- Presets -----------------------------------------------------------------

func apply_preset(name: String) -> void:
    match name:
        "low":
            graphics_quality = "low"
            graphics_preset = "low"
            target_fps = 30
            internal_resolution_percent = 50
            shadows_enabled = false
            pixel_size = 3
        "medium":
            graphics_quality = "medium"
            graphics_preset = "medium"
            target_fps = 60
            internal_resolution_percent = 75
            shadows_enabled = true
            pixel_size = 2
        "high":
            graphics_quality = "high"
            graphics_preset = "high"
            target_fps = 60
            internal_resolution_percent = 100
            shadows_enabled = true
            pixel_size = 1
        _:
            push_warning("SettingsManager: preset desconocido ", name)
    setting_changed.emit("graphics_preset", graphics_preset)
    apply_to_engine()
    print("SettingsManager: preset aplicado ", name)

# --- Aplicación al motor -----------------------------------------------------

func apply_to_engine() -> void:
    # Target FPS.
    Engine.target_frames_per_second = target_fps
    # VSync.
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED)
    # Sombras por defecto (si RenderingServer disponible).
    var rs = RenderingServer
    if rs:
        rs.set_default_shadow_mode(RenderingServer.SHADOW_ENABLED if shadows_enabled else RenderingServer.SHADOW_DISABLED)
    # Nota: la resolución interna y el modo pixelado se aplican desde
    # PixelStackDemo / Viewport, no desde aquí directamente.
    settings_applied.emit()
    print("SettingsManager: ajustes aplicados al motor. FPS=", target_fps, "Sombras=", shadows_enabled)

func _apply_audio() -> void:
    # Se conectaría a los AudioStreamPlayer del juego para ajustar volumen.
    # Aquí solo se registra la intención; el audio se implementa con recursos libres.
    print("SettingsManager: volumen maestro=", volume_master, "SFX=", volume_sfx)

# --- Persistencia local ------------------------------------------------------

func save() -> void:
    var data = {
        "camera_sensitivity": camera_sensitivity,
        "control_size_percent": control_size_percent,
        "volume_master": volume_master,
        "volume_sfx": volume_sfx,
        "graphics_quality": graphics_quality,
        "target_fps": target_fps,
        "internal_resolution_percent": internal_resolution_percent,
        "shadows_enabled": shadows_enabled,
        "pixelstack_mode": pixelstack_mode,
        "pixel_size": pixel_size,
    }
    var file = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file:
        file.store_line(to_json(data))
        file.close()
        print("SettingsManager: ajustes guardados en ", SAVE_PATH)
    else:
        push_warning("SettingsManager: no se pudo escribir ", SAVE_PATH, " (persistencia solo en sesión)")

func _load() -> void:
    var file = FileAccess.open(SAVE_PATH, FileAccess.READ)
    if not file:
        print("SettingsManager: no hay guardado previo; usando valores por defecto.")
        return
    var text = file.get_as_text()
    file.close()
    var result = JSON.parse_string(text)
    if typeof(result) == TYPE_DICTIONARY:
        for key in result.keys():
            if has_key(key):
                # Aplicar solo campos conocidos para evitar datos corruptos.
                match key:
                    "camera_sensitivity": set_camera_sensitivity(result[key])
                    "control_size_percent": set_control_size_percent(result[key])
                    "volume_master": set_volume_master(result[key])
                    "volume_sfx": set_volume_sfx(result[key])
                    "graphics_quality": set_graphics_quality(String(result[key]))
                    "target_fps": set_target_fps(int(result[key]))
                    "internal_resolution_percent": set_internal_resolution_percent(int(result[key]))
                    "shadows_enabled": set_shadows_enabled(bool(result[key]))
                    "pixelstack_mode": set_pixelstack_mode(String(result[key]))
                    "pixel_size": set_pixel_size(int(result[key]))
        print("SettingsManager: ajustes cargados desde ", SAVE_PATH)

# Comprobar si existe guardado local (para UI).
func has_save() -> bool:
    return FileAccess.file_exists(SAVE_PATH)

# Resetear a valores por defecto.
func reset_to_defaults() -> void:
    camera_sensitivity = 1.0
    control_size_percent = 100
    volume_master = 0.8
    volume_sfx = 0.8
    graphics_quality = "medium"
    target_fps = 60
    internal_resolution_percent = 100
    shadows_enabled = true
    pixelstack_mode = "hybrid"
    pixel_size = 2
    apply_to_engine()
    print("SettingsManager: valores por defecto restaurados")
