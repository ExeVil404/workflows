extends Node

# PixelStackConfig - Autoload (singleton).
# Configuración del laboratorio comparativo de Pixel Stacking (sección 4 y 14).
# Permite evaluar dos aproximaciones complementarias y, si es viable, un híbrido:
#   A - Representación volumétrica / capas apiladas (celdas, bloques).
#   B - Renderizado pixelado de escena 3D (resolución interna baja, escalado sin suavizado).
#   C - Híbrido (A + B combinados).
# Todos los parámetros son editables para comparar y medir.

# Modo visual activo del laboratorio.
# "volumetric" = Método A, "pixelated" = Método B, "hybrid" = Método C.
@export var active_mode: String = "hybrid"

# --- Método B: renderizado pixelado ----------------------------------------

# Resolución interna como porcentaje de la pantalla (25 .. 100).
@export_range(25, 100, 25) var internal_resolution_percent: int = 100
# Tamaño de píxel / escala de pixelación (1 .. 8).
@export_range(1, 8, 1) var pixel_size: int = 2
# Snapping de píxeles (evitar vibración/flickering al mover la cámara).
@export var pixel_snap: bool = true
# Filtrado del escalado: "nearest" (sin suavizado) o "linear".
@export var filter_mode: String = "nearest"
# Mipmaps activados para la textura de render interno.
@export var use_mipmaps: bool = false

# --- Método A: representión volumétrica / capas apiladas -------------------

# Número de capas apiladas para objetos volumétricos (1 .. 16).
@export_range(1, 16, 1) var stack_layers: int = 4
# Grosor de cada capa en unidades de mundo.
@export_range(0.01, 0.5, 0.01) var layer_thickness: float = 0.1
# Activar fusione de mallas (evitar una geometría independiente por celda).
@export var merge_meshes: bool = true
# Activar variación de altura y silueta.
@export var height_variation: bool = true
# Activar variación de material por capa.
@export var material_variation: bool = false

# --- Común / híbrido -------------------------------------------------------

# Activar sombras en el laboratorio.
@export var shadows_enabled: bool = true
# Activar efectos visuales (impacto, ataque, muerte).
@export var effects_enabled: bool = true
# Distancia de cámara de referencia para mediciones.
@export_range(2, 20, 1) var camera_distance: float = 6.0
# Mostrar overlay de métricas en pantalla.
@export var show_metrics_overlay: bool = true

# --- Estado derivado (calculado, no editar directamente) -------------------

var internal_width: int = 1920
var internal_height: int = 1080
var pixel_texels_per_unit: float = 1.0

func _ready() -> void:
    _recompute_internal_resolution()
    print("PixelStackConfig: modo=", active_mode, "res interna=", internal_resolution_percent, "%",
          "píxel=", pixel_size, "capas=", stack_layers)

# --- Ajustes de resolución interna -----------------------------------------

func set_internal_resolution_percent(value: int) -> void:
    internal_resolution_percent = clamp(value, 25, 100)
    _recompute_internal_resolution()

func set_pixel_size(value: int) -> void:
    pixel_size = clamp(value, 1, 8)
    _recompute_texels()

func set_active_mode(value: String) -> void:
    active_mode = value
    print("PixelStackConfig: modo cambiado a ", active_mode)

func set_shadows_enabled(value: bool) -> void:
    shadows_enabled = value

func set_effects_enabled(value: bool) -> void:
    effects_enabled = value

func set_camera_distance(value: float) -> void:
    camera_distance = clamp(value, 2.0, 20.0)

func _recompute_internal_resolution() -> void:
    # Se llama con el tamaño del viewport desde PixelStackDemo para calcular
    # el tamaño interno real en píxeles.
    var base_w = 1920
    var base_h = 1080
    internal_width = clamp(int(base_w * internal_resolution_percent / 100.0), 160, 1920)
    internal_height = clamp(int(base_h * internal_resolution_percent / 100.0), 144, 1080)
    _recompute_texels()

func _recompute_texels() -> void:
    # Texels por unidad de mundo aproximados para snapping de píxeles.
    pixel_texels_per_unit = float(pixel_size) / max(camera_distance, 1.0)

# --- Métricas del laboratorio ----------------------------------------------

var frame_count: int = 0
var accumulated_time: float = 0.0
var last_fps: float = 0.0
var last_frame_time_ms: float = 0.0
var objects_count: int = 0
var enemies_count: int = 0
var available_memory_mb: int = -1  # -1 = no disponible en esta API

func record_frame(delta: float, fps: float, frame_time_ms: float) -> void:
    frame_count += 1
    accumulated_time += delta
    last_fps = fps
    last_frame_time_ms = frame_time_ms
    if accumulated_time >= 1.0:
        accumulated_time = 0.0
        frame_count = 0

func set_counters(objects: int, enemies: int) -> void:
    objects_count = objects
    enemies_count = enemies

func set_available_memory_mb(mb: int) -> void:
    available_memory_mb = mb

func get_metrics_snapshot() -> Dictionary:
    return {
        "mode": active_mode,
        "fps": last_fps,
        "frame_time_ms": last_frame_time_ms,
        "internal_resolution_percent": internal_resolution_percent,
        "internal_width": internal_width,
        "internal_height": internal_height,
        "pixel_size": pixel_size,
        "stack_layers": stack_layers,
        "shadows_enabled": shadows_enabled,
        "effects_enabled": effects_enabled,
        "camera_distance": camera_distance,
        "objects_count": objects_count,
        "enemies_count": enemies_count,
        "available_memory_mb": available_memory_mb,
    }

func is_mode_valid(mode: String) -> bool:
    return mode in ["volumetric", "pixelated", "hybrid"]
