extends Node

# PixelStackDemo - Laboratorio comparativo de Pixel Stacking (sección 14).
# Permite comparar:
#   A - Representación volumétrica / capas apiladas (PixelStackMaterial).
#   B - Renderizado pixelado de escena 3D (resolución interna baja, Viewport).
#   C - Híbrido (A + B).
# Controles: cambiar modo visual, resolución interna, tamaño de píxel, sombras,
# efectos, distancia de cámara, overlay de métricas.
# Métricas reales: FPS, frame time, memoria, objetos, enemigos, resolución interna.

# Señales
signal mode_changed(mode: String)
metric_updated(Dictionary)

# --- Nodos (@onready en escena PixelStackDemo.tscn) --------------------------
@onready var demo_objects_container: Node3D = $DemoObjects
@onready var viewport_container: ViewportContainer = $ViewportContainer
@onready var pixel_viewport: Viewport = $ViewportContainer/PixelViewport
@onready var metrics_label: Label = $MetricsLabel

# --- Referencias -------------------------------------------------------------
var config: Node = null  # PixelStackConfig autoload
var camera_controller: Node = null
var game_manager: Node = null

# --- Estado interno ----------------------------------------------------------
var demo_objects: Array[Node3D] = []
var objects_count: int = 0
var enemies_count: int = 0
var frame_time: float = 0.0
var fps: float = 0.0
var frame_accum: float = 0.0
var frame_count: int = 0
var available_memory_mb: int = -1

# --- Ciclo de vida -----------------------------------------------------------

func _ready() -> void:
    config = get_node_or_null("/root/PixelStackConfig")
    if not config:
        print("PixelStackDemo: PixelStackConfig autoload no encontrado")
    _setup_demo_objects()
    _apply_mode(config.active_mode if config else "hybrid")
    _apply_viewport_settings()
    print("PixelStackDemo: listo. Modo=", config.active_mode if config else "desconocido")

func _process(delta: float) -> void:
    _update_metrics(delta)
    if config and config.show_metrics_overlay and metrics_label:
        var snap = config.get_metrics_snapshot()
        metrics_label.text = _format_metrics(snap)
        metrics_label.visible = true
    else:
        if metrics_label:
            metrics_label.visible = false

# --- Objetos de demostración -------------------------------------------------

func _setup_demo_objects() -> void:
    # Crear objetos representativos del laboratorio (terreno, árbol, roca,
    # personaje, enemigo, cofre) usando primitivas + materiales Pixel Stacking.
    var types = ["terrain", "tree", "rock", "bush", "character", "enemy", "chest"]
    var positions = [
        Vector3(0, 0, 0),
        Vector3(-3, 0, 0),
        Vector3(3, 0, 0),
        Vector3(0, 0, -3),
        Vector3(0, 1, 0),
        Vector3(4, 0, -2),
        Vector3(-4, 0, -2),
    ]
    for i in range(types.size()):
        var obj = _create_demo_object(types[i], positions[i])
        if obj:
            demo_objects_container.add_child(obj)
            demo_objects.append(obj)
    objects_count = demo_objects.size()
    _notify_metrics()

func _create_demo_object(type: String, position: Vector3) -> Node3D:
    var mesh_instance = MeshInstance3D.new()
    mesh_instance.position = position
    mesh_instance.name = type

    # Asignar malla según tipo (primitivas).
    var mesh = Mesh.new()
    match type:
        "terrain":
            mesh = PlaneMesh.new()
            (mesh as PlaneMesh).size = Vector2(20, 20)
            mesh_instance.scale = Vector3(1, 1, 1)
        "tree":
            mesh = CapsuleMesh.new()
            (mesh as CapsuleMesh).radius = 0.5
            (mesh as CapsuleMesh).height = 2.0
            mesh_instance.position = position + Vector3(0, 1, 0)
        "rock":
            mesh = BoxMesh.new()
            (mesh as BoxMesh).size = Vector3(1, 1, 1)
        "bush":
            mesh = SphereMesh.new()
            (mesh as SphereMesh).radius = 0.6
        "character":
            mesh = CapsuleMesh.new()
            (mesh as CapsuleMesh).radius = 0.4
            (mesh as CapsuleMesh).height = 1.6
        "enemy":
            mesh = CapsuleMesh.new()
            (mesh as CapsuleMesh).radius = 0.4
            (mesh as CapsuleMesh).height = 1.4
        "chest":
            mesh = BoxMesh.new()
            (mesh as BoxMesh).size = Vector3(0.9, 0.9, 0.9)
    mesh_instance.mesh = mesh

    # Asignar material según el modo activo.
    _set_material(mesh_instance, config.active_mode if config else "hybrid")
    return mesh_instance

func _set_material(obj: Node3D, mode: String) -> void:
    var material = ShaderMaterial.new()
    match mode:
        "volumetric":
            material.shader = load("res://shaders/PixelStackMaterial.gdshader")
            material.set_parameter("stack_layers", config.stack_layers if config else 4)
            material.set_parameter("layer_thickness", config.layer_thickness if config else 0.1)
            material.set_parameter("height_variation", config.height_variation if config else true)
        "pixelated":
            material.shader = load("res://shaders/PixelatedMaterial.gdshader")
            material.set_parameter("pixel_size", config.pixel_size if config else 2)
            material.set_parameter("snap_pixels", config.pixel_snap if config else true)
        "hybrid":
            # Combinar: material volumétrico en la geometría + pixelado en el viewport.
            material.shader = load("res://shaders/PixelStackMaterial.gdshader")
            material.set_parameter("stack_layers", config.stack_layers if config else 4)
            material.set_parameter("layer_thickness", config.layer_thickness if config else 0.1)
    # Color base por tipo.
    var color = Color(0.8, 0.8, 0.8, 1)
    if obj.has_method("set_material_override"):
        obj.set_surface_override_material(0, material)

# --- Modo visual -------------------------------------------------------------

func set_mode(mode: String) -> void:
    if not config or not config.is_mode_valid(mode):
        return
    config.set_active_mode(mode)
    _apply_mode(mode)
    mode_changed.emit(mode)
    print("PixelStackDemo: modo=", mode)

func _apply_mode(mode: String) -> void:
    # Aplicar material a todos los objetos demo.
    for obj in demo_objects:
        _set_material(obj, mode)
    # Configurar Viewport para modo pixelado (Método B / híbrido).
    _apply_viewport_settings()
    # Notificar a la cámara (distancia).
    if camera_controller and camera_controller.has_method("set_distance"):
        camera_controller.set_distance(config.camera_distance if config else 6.0)

func toggle_mode() -> void:
    if not config:
        return
    var modes = ["volumetric", "pixelated", "hybrid"]
    var idx = modes.find(config.active_mode)
    var next_idx = (idx + 1) % modes.size()
    set_mode(modes[next_idx])

# --- Viewport (renderizado pixelado, Método B) -------------------------------

func _apply_viewport_settings() -> void:
    if not pixel_viewport:
        return
    if not config:
        return
    # Tamaño interno del Viewport según resolución interna.
    var base_w = 1920
    var base_h = 1080
    var w = clamp(int(base_w * config.internal_resolution_percent / 100.0), 160, 1920)
    var h = clamp(int(base_h * config.internal_resolution_percent / 100.0), 144, 1080)
    pixel_viewport.size = Vector2i(w, h)
    pixel_viewport.usage = Viewport.USAGE_2D
    # Filtro nearest (sin suavizado) para el aspecto pixelado.
    # Nota: el filtrado real se aplica en el shader/ViewportTexture.
    config.internal_width = w
    config.internal_height = h

# --- Parámetros --------------------------------------------------------------

func set_internal_resolution_percent(value: int) -> void:
    if config:
        config.set_internal_resolution_percent(value)
    _apply_viewport_settings()
    _notify_metrics()

func set_pixel_size(value: int) -> void:
    if config:
        config.set_pixel_size(value)
    for obj in demo_objects:
        _set_material(obj, config.active_mode if config else "hybrid")

func set_shadows_enabled(value: bool) -> void:
    if config:
        config.set_shadows_enabled(value)
    _apply_viewport_settings()

func set_effects_enabled(value: bool) -> void:
    if config:
        config.set_effects_enabled(value)

func set_camera_distance(value: float) -> void:
    if config:
        config.set_camera_distance(value)
    if camera_controller and camera_controller.has_method("set_distance"):
        camera_controller.set_distance(value)

func toggle_metrics_overlay() -> void:
    if config:
        config.show_metrics_overlay = not config.show_metrics_overlay

# --- Métricas ----------------------------------------------------------------

func _update_metrics(delta: float) -> void:
    frame_accum += delta
    frame_count += 1
    if frame_accum >= 1.0:
        fps = frame_count / frame_accum
        frame_accum = 0.0
        frame_count = 0
    # Frame time aproximado (ms).
    frame_time = delta * 1000.0

    if config:
        config.record_frame(delta, fps, frame_time)
        config.set_counters(objects_count, enemies_count)
        # Memoria disponible (si la API lo permite).
        var mem = OS.get_available_memory() if OS.has_method("get_available_memory") else -1
        config.set_available_memory_mb(mem)
        available_memory_mb = mem

func _notify_metrics() -> void:
    if config:
        var snap = config.get_metrics_snapshot()
        metric_updated.emit(snap)

func _format_metrics(snap: Dictionary) -> String:
    var mem_str = "N/D"
    if snap.available_memory_mb >= 0:
        mem_str = "%d MB" % [snap.available_memory_mb]
    return (
        "Modo: %s\n"
        "FPS: %.1f\n"
        "Frame: %.1f ms\n"
        "Res interna: %d%% (%dx%d)\n"
        "Píxel: %d | Capas: %d\n"
        "Sombras: %s | Efectos: %s\n"
        "Objetos: %d | Enemigos: %d\n"
        "Memoria: %s\n"
        "Dist. cámara: %.1f"
    ) % [
        snap.mode,
        snap.fps,
        snap.frame_time_ms,
        snap.internal_resolution_percent,
        snap.internal_width,
        snap.internal_height,
        snap.pixel_size,
        snap.stack_layers,
        "Sí" if snap.shadows_enabled else "No",
        "Sí" if snap.effects_enabled else "No",
        snap.objects_count,
        snap.enemies_count,
        mem_str,
        snap.camera_distance,
    ]

# --- API pública -------------------------------------------------------------

func get_mode() -> String:
    return config.active_mode if config else "hybrid"

func set_enemies_count(count: int) -> void:
    enemies_count = count

func set_objects_count(count: int) -> void:
    objects_count = count
