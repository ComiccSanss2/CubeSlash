shader_type spatial;

// Parametri della griglia
uniform vec3 colore_sfondo : source_color = vec3(0.04, 0.02, 0.09); // Viola notte scuro
uniform vec3 colore_griglia : source_color = vec3(0.0, 0.85, 1.0);  // Ciano Neon
uniform float dimensione_cella = 1.5;   // Grandezza di ogni quadrato (metri)
uniform float spessore_linea = 0.04;    // Spessore delle linee al neon
uniform float potenza_luce = 2.2;       // Intensità del bagliore neon

// --- NUOVI PARAMETRI ANTI-MOIRÉ (DISSOLVENZA ORIZZONTE) ---
uniform float inizio_dissolvenza = 15.0; // Da quanti metri inizia a sfumare la luce
uniform float fine_dissolvenza = 40.0;   // A quanti metri la griglia si fonde completamente col buio

varying vec3 posizione_mondo;

void vertex() {
    posizione_mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    // 1. Disegniamo la griglia normale
    vec2 coord_piano = posizione_mondo.xz / dimensione_cella;
    vec2 griglia = abs(fract(coord_piano - 0.5) - 0.5);
    vec2 linee = step(griglia, vec2(spessore_linea));
    float maschera_griglia = max(linee.x, linee.y);
    
    // 2. CALCOLO DELLA DISSOLVENZA (Horizon Fade)
    // Calcoliamo la distanza esatta in metri tra il punto del pavimento e la tua telecamera
    float distanza_cam = length(CAMERA_POSITION_WORLD - posizione_mondo);
    
    // smoothstep crea un declino morbido ed elegante da 1.0 (vicino a te) a 0.0 (lontano)
    float fattore_visibilita = 1.0 - smoothstep(inizio_dissolvenza, fine_dissolvenza, distanza_cam);
    
    // 3. Applichiamo la visibilità alla luce e al colore!
    // Più guardi lontano, più le linee perdono potenza e si mimetizzano con lo sfondo nero/viola
    ALBEDO = mix(colore_sfondo, colore_griglia, maschera_griglia * fattore_visibilita);
    EMISSION = colore_griglia * maschera_griglia * potenza_luce * fattore_visibilita;
    
    ROUGHNESS = 0.2;
    METALLIC = 0.15;
}