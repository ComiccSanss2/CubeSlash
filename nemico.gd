extends Area3D

@export var velocita_inseguimento: float = 4.0
var giocatore: Node3D = null

func _ready():
	var nodo_guerriero = get_tree().root.find_child("Guerriero", true, false)
	if nodo_guerriero:
		giocatore = nodo_guerriero
	else:
		if get_tree().root.get_child(0).has_node("Guerriero"):
			giocatore = get_tree().root.get_child(0).get_node("Guerriero")
			
	body_entered.connect(_on_body_entered)

func _physics_process(delta):
	if giocatore and is_instance_valid(giocatore):
		var direzione = (giocatore.global_position - global_position).normalized()
		direzione.y = 0 
		
		global_position += direzione * velocita_inseguimento * delta
		
		rotate_x(1.5 * delta)
		rotate_z(1.0 * delta)

func _on_body_entered(body):
	if body.name == "Guerriero" or body.has_method("is_player"):
		if body.get("sta_shottando_dash") == true:
			subisci_danno()
		elif body.has_method("puo_subire_danno") and body.puo_subire_danno():
			if body.has_method("ricevi_danno"):
				body.ricevi_danno()

func subisci_danno():
	if has_node("/root/SFX"):
		SFX.suona("enemydead", -1.0, true)
		
	if giocatore and is_instance_valid(giocatore) and giocatore.has_method("registra_uccisione"):
		giocatore.registra_uccisione()

	Engine.time_scale = 0.05
	await get_tree().create_timer(0.05 * Engine.time_scale).timeout
	Engine.time_scale = 1.0 
	
	crea_esplosione_frammenti()
	queue_free()

func crea_esplosione_frammenti():
	var particelle = CPUParticles3D.new()
	get_parent().add_child(particelle)
	particelle.global_position = global_position
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0.1, 0) 
	mat.emission_enabled = true
	mat.emission = Color(1, 0.2, 0)
	mat.emission_energy_multiplier = 6.0 
	particelle.material_override = mat
	
	var mini_mesh = PrismMesh.new()
	mini_mesh.size = Vector3(0.2, 0.2, 0.2)
	particelle.mesh = mini_mesh
	
	particelle.amount = 35
	particelle.lifetime = 0.5
	particelle.one_shot = true
	particelle.explosiveness = 1.0
	
	if giocatore and is_instance_valid(giocatore):
		var dir_dash = giocatore.velocity.normalized()
		particelle.direction = dir_dash + Vector3(0, 0.5, 0)
		particelle.spread = 45.0
	else:
		particelle.direction = Vector3.UP
		particelle.spread = 180.0
		
	particelle.initial_velocity_min = 12.0
	particelle.initial_velocity_max = 18.0
	particelle.damping_min = 15.0
	particelle.damping_max = 20.0
	particelle.gravity = Vector3(0, -18.0, 0)
	
	particelle.emitting = true

	var timer_pulizia = get_tree().create_timer(1.0)
	timer_pulizia.timeout.connect(particelle.queue_free)
