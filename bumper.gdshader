shader_type spatial;
render_mode unshaded;

uniform vec3 colore_blu : source_color = vec3(0.0, 0.5, 1.0); // Blu Neon
uniform float potenza = 3.5;

void fragment() {
    // Crea degli anelli luminosi concentrici che pulsano dal centro!
    float anello = sin(length(UV - 0.5) * 30.0 - TIME * 8.0);
    float luce = step(0.2, anello) + 0.5;
    ALBEDO = colore_blu * luce;
    EMISSION = colore_blu * luce * potenza;
}