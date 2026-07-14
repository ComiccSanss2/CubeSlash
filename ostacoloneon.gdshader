shader_type spatial;
// QUESTA È LA PAROLA MAGICA IN GODOT 4 PER FARE LA GRIGLIA:
render_mode wireframe, unshaded;

uniform vec3 colore_neon : source_color = vec3(1.0, 0.3, 0.0); // Arancione Neon (modificabile nell'Inspector!)
uniform float potenza = 3.0;

void fragment() {
    ALBEDO = colore_neon;
    EMISSION = colore_neon * potenza;
}