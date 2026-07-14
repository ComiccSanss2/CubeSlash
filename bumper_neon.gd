extends StaticBody3D

@onready var mesh = $MeshInstance3D if has_node("MeshInstance3D") else null
var mat_shader: ShaderMaterial = null

func _ready():
	if mesh and mesh.get_surface_override_material(0) is ShaderMaterial:
		mat_shader = mesh.get_surface_override_material(0).duplicate()
		mesh.set_surface_override_material(0, mat_shader)

# Chiamato quando sbatti sul bumper con un attacco / dash
func colpito_da_attacco(player = null):
	# 1. FLASH VISIVO: Diventa bianco e fa uno "squash" verso il basso
	if mat_shader:
		mat_shader.set_shader_parameter("colore_blu", Color(1, 1, 1))
		mat_shader.set_shader_parameter("potenza", 10.0)
		
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector3(1.4, 0.4, 1.4), 0.05)
	tween.tween_property(self, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BOUNCE)
	
	tween.tween_callback(func():
		if mat_shader:
			mat_shader.set_shader_parameter("colore_blu", Color(0.0, 0.5, 1.0))
			mat_shader.set_shader_parameter("potenza", 3.5)
	)
	
	# 2. RICARICA DASH E SUPER-SPINTA AL GIOCATORE
	if player and is_instance_valid(player):
		# Resetta il cooldown e ridà lo stato del dash al giocatore
		player.set("timer_cooldown", 0.0)
		player.set("sta_shottando_dash", true)
		player.set("timer_dash", 0.25) # Dash leggermente più lungo!
		
		# Calcoliamo la spinta lungo la direzione in cui guarda la telecamera/giocatore
		var dir_spinta = -player.transform.basis.z.normalized()
		dir_spinta.y = 0
		player.velocity = dir_spinta * 60.0 # Velocità pazzesca di rimbalzo!
