shader_type spatial;
render_mode cull_disabled, unshaded;

# PixelatedMaterial - Método B: renderizado pixelado de escena 3D.
# Se aplica como ShaderMaterial sobre mallas. Los UV se cuantifican para que
# las texturas se vean por píxeles (sin suavizado). Combinado con un Viewport
# de resolución interna baja (PixelStackDemo), da el aspecto pixelado global.

uniform vec4 albedo : hint_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D texture_albedo : hint_source_alt, fallback_black;
uniform float pixel_size = 2.0;
uniform bool use_texture = true;
uniform bool snap_pixels = true;

void vertex() {
    # Opcional: desplazar vértices alineados a la rejilla de píxeles para
    # reducir el vibrado cuando la cámara se mueve (evitar flickering).
    if (snap_pixels) {
        VERTEX.x = floor(VERTEX.x * pixel_size) / pixel_size;
        VERTEX.z = floor(VERTEX.z * pixel_size) / pixel_size;
    }
}

void fragment() {
    vec2 uv = UV;
    if (snap_pixels) {
        # Cuantificar UVs: cada texel se muestra como un bloque de píxeles.
        uv = floor(uv * pixel_size) / pixel_size;
    }
    vec4 tex_color = vec4(1.0);
    if (use_texture) {
        tex_color = texture(texture_albedo, uv);
    }
    ALBEDO = tex_color.rgb * albedo.rgb;
    ALPHA = tex_color.a * albedo.a;
}
