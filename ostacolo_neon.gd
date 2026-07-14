extends StaticBody3D

@onready var gabbia_neon = $GabbiaNeon if has_node("GabbiaNeon") else null
var materiale_gabbia: ShaderMaterial = null
var colore_base: Color = Color(1.0, 0.3, 0.0) # Arancione Neon
var intensita_base: float = 3.0

func _ready():
	if gabbia_neon:
		# Duplichiamo il materiale per fare in modo che ogni pilastro lampeggi in modo indipendente
		var mat_originale = gabbia_neon.get_surface_override_material(0)
		if mat_originale and mat_originale is ShaderMaterial:
			materiale_gabbia = mat_originale.duplicate()
			gabbia_neon.set_surface_override_material(0, materiale_gabbia)

# IL FIX È QUI: Aggiungiamo "_attaccante = null" per accettare sia chiamate con 1 argomento che con 0!
func colpito_da_attacco(_attaccante = null):
	if not materiale_gabbia or not gabbia_neon: return
	
	# 1. FLASH BIANCO: Lo shader diventa bianco accecante per un istante
	materiale_gabbia.set_shader_parameter("colore_neon", Color(1, 1, 1))
	materiale_gabbia.set_shader_parameter("potenza", 8.0)
	
	# 2. MICRO-SHAKE: La gabbia trema fisicamente per l'impatto
	var tween = create_tween()
	for i in range(3):
		var offset_rand = Vector3(randf_range(-0.08, 0.08), 0, randf_range(-0.08, 0.08))
		tween.tween_property(gabbia_neon, "position", offset_rand, 0.02)
	tween.tween_property(gabbia_neon, "position", Vector3.ZERO, 0.02)
	
	# 3. Ritorno alla luce arancione normale
	tween.tween_callback(func():
		if materiale_gabbia:
			materiale_gabbia.set_shader_parameter("colore_neon", colore_base)
			materiale_gabbia.set_shader_parameter("potenza", intensita_base)
	)
