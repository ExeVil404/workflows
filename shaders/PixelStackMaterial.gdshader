shader_type spatial;
render_mode cull_disabled, unshaded;

# PixelStackMaterial - Método A: representación volumétrica / capas apiladas.
# Simula una silueta apilada cuantificando la posición vertical del vértice en
# escalones (capas) y aplicando una máscara alfa por capa, lo que da un aspecto
# de bloques/celdas apiladas sin generar una malla independiente por celda.
# Se combina con materiales simples y paleta limitada.

uniform vec4 albedo : hint_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float stack_layers = 4.0;          # número de escalones verticales
uniform float layer_thickness = 0.1;       # grosor de cada capa
uniform bool height_variation = true;      # variar la altura de los escalones
uniform bool use_palette = true;           # usar paleta limitada

void vertex() {
    if (height_variation && stack_layers > 1.0) {
        # Cuantificar Y en escalones para crear silueta apilada.
        float step = layer_thickness;
        float y = floor(VERTEX.y / step) * step;
        # Pequeña variación aleatoria basada en la posición para romper la uniformidad.
        float jitter = sin(VERTEX.x * 12.9898 + VERTEX.z * 78.233) * 0.5 + 0.5;
        if (jitter < 0.5) {
            y += step * 0.5;
        }
        VERTEX.y = y;
    }
    # Ajustar X/Z ligeramente al rejilla de capas para coherencia visual.
    VERTEX.x = floor(VERTEX.x / layer_thickness) * layer_thickness;
    VERTEX.z = floor(VERTEX.z / layer_thickness) * layer_thickness;
}

void fragment() {
    # Máscara por capa: crear bandas horizontales suaves entre escalones.
    float band = mod(VERTEX.y, layer_thickness * 2.0) / (layer_thickness * 2.0);
    float edge = smoothstep(0.45, 0.55, band);
    vec4 color = albedo;
    if (use_palette) {
        # Reducir a una paleta limitada (posterizar).
        float levels = 6.0;
        color.rgb = floor(color.rgb * levels) / levels;
    }
    # Atenuar bordes entre capas para evitar ruido visual excesivo.
    ALBEDO = mix(color.rgb, color.rgb * 0.85, edge * 0.3) * color.a;
    ALPHA = color.a;
}
