extends Area3D

@export var vite_boss: int = 3
@export var tempo_tra_ondate: float = 3.5
@export var tempo_tra_salti: float = 6.0

var timer_sparo: float = 2.0
var timer_salto: float = 5.0
var sta_saltando: bool = false
var scena_proiettile = preload("res://Proiettile.tscn")
var giocatore: Node3D = null

var materiale_boss: StandardMaterial3D = null

func _ready():
	var nodo_guerriero = get_tree().root.find_child("Guerriero", true, false)
	if nodo_guerriero:
		giocatore = nodo_guerriero
	else:
		if get_tree().root.get_child(0).has_node("Guerriero"):
			giocatore = get_tree().root.get_child(0).get_node("Guerriero")
			
	body_entered.connect(_on_body_entered)
	
	materiale_boss = StandardMaterial3D.new()
	materiale_boss.emission_enabled = true
	aggiorna_colore_fase()
	
	if has_node("MeshInstance3D"):
		$MeshInstance3D.material_override = materiale_boss

func _physics_process(delta):
	var vel_rotazione = 0.8 + ((3 - vite_boss) * 0.5)
	rotate_y(vel_rotazione * delta)
	
	if sta_saltando:
		return
	
	if giocatore and is_instance_valid(giocatore):
		if global_position.distance_to(giocatore.global_position) > 8.0:
			var dir = (giocatore.global_position - global_position).normalized()
			dir.y = 0
			global_position += dir * 1.8 * delta
			
	timer_sparo -= delta
	if timer_sparo <= 0:
		spara_ondata_radiale()
		timer_sparo = tempo_tra_ondate

	timer_salto -= delta
	if timer_salto <= 0:
		esegui_attacco_schianto()
		timer_salto = tempo_tra_salti

func esegui_attacco_schianto():
	if not giocatore or not is_instance_valid(giocatore): return
	sta_saltando = true
	
	var tween = create_tween()
	tween.tween_property(self, "position:y", 15.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	
	tween.tween_callback(func():
		if giocatore and is_instance_valid(giocatore):
			global_position.x = giocatore.global_position.x
			global_position.z = giocatore.global_position.z
			crea_cerchio_preavviso(Vector3(global_position.x, 0.1, global_position.z))
	)
	tween.tween_interval(0.4)
	
	tween.tween_property(self, "position:y", 2.0, 0.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	
	tween.tween_callback(func():
		crea_onda_urto_schianto()
		sta_saltando = false
	)

func crea_cerchio_preavviso(pos_terra: Vector3):
	if has_node("/root/SFX"):
		SFX.suona("telegraphalert", 2.0, false)
		
	var mesh_inst = MeshInstance3D.new()
	get_parent().add_child(mesh_inst)
	mesh_inst.global_position = pos_terra
	
	var cilindro = CylinderMesh.new()
	cilindro.top_radius = 3.5
	cilindro.bottom_radius = 3.5
	cilindro.height = 0.05
	mesh_inst.mesh = cilindro
	
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 0, 0, 0.4)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1, 0, 0)
	mat.emission_energy_multiplier = 3.0
	mesh_inst.material_override = mat
	
	var tween = mesh_inst.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.8, 0.1)
	tween.tween_property(mat, "albedo_color:a", 0.2, 0.1)
	tween.tween_property(mat, "albedo_color:a", 0.9, 0.1)
	tween.tween_callback(mesh_inst.queue_free)

func crea_onda_urto_schianto():
	if has_node("/root/SFX"):
		SFX.suona("bossimpact", 4.0, false)
		
	if giocatore and is_instance_valid(giocatore):
		var distanza_impatto = global_position.distance_to(giocatore.global_position)
		if distanza_impatto < 6.5:
			if giocatore.has_method("puo_subire_danno") and giocatore.puo_subire_danno():
				if giocatore.has_method("ricevi_danno"):
					giocatore.ricevi_danno()
					
	crea_anello_shockwave_fisico()
	
	var particelle = CPUParticles3D.new()
	get_parent().add_child(particelle)
	particelle.global_position = Vector3(global_position.x, 0.2, global_position.z)
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = materiale_boss.albedo_color if materiale_boss else Color(1, 0, 0)
	mat.emission_enabled = true
	mat.emission = mat.albedo_color
	mat.emission_energy_multiplier = 4.0
	particelle.material_override = mat
	
	var mini_mesh = BoxMesh.new()
	mini_mesh.size = Vector3(0.4, 0.4, 0.4)
	particelle.mesh = mini_mesh
	
	particelle.amount = 60
	particelle.lifetime = 0.5
	particelle.one_shot = true
	particelle.explosiveness = 1.0
	particelle.direction = Vector3.UP
	particelle.spread = 90.0
	particelle.initial_velocity_min = 15.0
	particelle.initial_velocity_max = 25.0
	particelle.emitting = true

	var timer_pulizia = get_tree().create_timer(1.0)
	timer_pulizia.timeout.connect(particelle.queue_free)

func crea_anello_shockwave_fisico():
	var nodo_onda = Area3D.new()
	get_parent().add_child(nodo_onda)
	nodo_onda.global_position = Vector3(global_position.x, 0.4, global_position.z)
	
	var mesh_inst = MeshInstance3D.new()
	var torus = TorusMesh.new()
	torus.inner_radius = 1.8 
	torus.outer_radius = 2.6 
	torus.rings = 32
	torus.ring_segments = 16
	mesh_inst.mesh = torus
	nodo_onda.add_child(mesh_inst)
	
	var mat_onda = StandardMaterial3D.new()
	mat_onda.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_onda.albedo_color = Color(1, 0, 0.4)
	mat_onda.emission_enabled = true
	mat_onda.emission = Color(1, 0, 0.4)
	mat_onda.emission_energy_multiplier = 4.0
	mat_onda.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_onda.albedo_color.a = 0.95
	mesh_inst.material_override = mat_onda
	
	var col = CollisionShape3D.new()
	var shape = CylinderShape3D.new()
	shape.radius = 2.6
	shape.height = 1.2
	col.shape = shape
	nodo_onda.add_child(col)
	
	nodo_onda.body_entered.connect(func(body):
		if body.name == "Guerriero" or body.has_method("is_player"):
			if body.get("sta_shottando_dash") == false and body.has_method("puo_subire_danno") and body.puo_subire_danno():
				if body.has_method("ricevi_danno"):
					body.ricevi_danno()
	)
	
	var tween = nodo_onda.create_tween().set_parallel(true)
	tween.tween_property(nodo_onda, "scale", Vector3(10.0, 0.3, 10.0), 1.5).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(val): if shape and is_instance_valid(shape): shape.radius = val, 2.6, 26.0, 1.5)
	tween.tween_property(mat_onda, "albedo_color:a", 0.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	
	tween.chain().tween_callback(nodo_onda.queue_free)

func spara_ondata_radiale():
	var numero_proiettili = 12
	var angolo_step = (2.0 * PI) / float(numero_proiettili)
	
	for i in range(numero_proiettili):
		var proiettile = scena_proiettile.instantiate()
		get_parent().add_child(proiettile)
		proiettile.global_position = global_position
		
		var angolo = i * angolo_step + rotation.y 
		var dir_sparo = Vector3(cos(angolo), 0, sin(angolo)).normalized()
		proiettile.direzione = dir_sparo
		proiettile.velocita = 7.0 

func _on_body_entered(body):
	if body.name == "Guerriero" or body.has_method("is_player"):
		if body.get("sta_shottando_dash") == true:
			subisci_danno()
			body.velocity = -body.velocity.normalized() * 30.0
		elif body.has_method("puo_subire_danno") and body.puo_subire_danno():
			if body.has_method("ricevi_danno"):
				body.ricevi_danno()

func subisci_danno():
	if has_node("/root/SFX"):
		SFX.suona("enemydead", -1.0, true)
		
	vite_boss -= 1
	aggiorna_colore_fase()
	
	Engine.time_scale = 0.05
	await get_tree().create_timer(0.08 * Engine.time_scale).timeout
	Engine.time_scale = 1.0
	
	if vite_boss <= 0:
		morte_boss()
	else:
		scale *= 0.88 

func aggiorna_colore_fase():
	if not materiale_boss: return
	
	if vite_boss >= 3:
		materiale_boss.albedo_color = Color(0, 0.9, 1.0)
		materiale_boss.emission = Color(0, 0.9, 1.0)
		materiale_boss.emission_energy_multiplier = 2.5
	elif vite_boss == 2:
		materiale_boss.albedo_color = Color(1.0, 0, 0.8)
		materiale_boss.emission = Color(1.0, 0, 0.8)
		materiale_boss.emission_energy_multiplier = 3.0
	elif vite_boss <= 1:
		materiale_boss.albedo_color = Color(1.0, 0.1, 0)
		materiale_boss.emission = Color(1.0, 0.1, 0)
		materiale_boss.emission_energy_multiplier = 3.5

func morte_boss():
	if giocatore and is_instance_valid(giocatore):
		giocatore.punti += 500 
		if giocatore.vite_attuali < giocatore.vite_massime:
			giocatore.vite_attuali += 1
		giocatore.aggiorna_interfaccia()
		
	Engine.time_scale = 0.05
	await get_tree().create_timer(0.15 * Engine.time_scale).timeout
	Engine.time_scale = 1.0
	
	crea_esplosione_massiva()
	
	if get_parent().has_method("boss_sconfitto"):
		get_parent().boss_sconfitto()
		
	queue_free()

func crea_esplosione_massiva():
	var particelle = CPUParticles3D.new()
	get_parent().add_child(particelle)
	particelle.global_position = global_position
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0, 0.8) 
	mat.emission_enabled = true
	mat.emission = Color(1, 0, 0.8)
	mat.emission_energy_multiplier = 3.5 
	particelle.material_override = mat
	
	var mini_mesh = BoxMesh.new()
	mini_mesh.size = Vector3(0.5, 0.5, 0.5)
	particelle.mesh = mini_mesh
	
	particelle.amount = 150 
	particelle.lifetime = 1.2
	particelle.one_shot = true
	particelle.explosiveness = 1.0
	particelle.direction = Vector3.UP
	particelle.spread = 180.0
	particelle.initial_velocity_min = 15.0
	particelle.initial_velocity_max = 28.0
	particelle.emitting = true

	var timer_pulizia = get_tree().create_timer(2.0)
	timer_pulizia.timeout.connect(particelle.queue_free)
