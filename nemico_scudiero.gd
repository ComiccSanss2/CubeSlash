extends Area3D

@export var velocita_inseguimento: float = 3.0
@export var velocita_rotazione: float = 1.2 # Più è basso, più lentamente si gira verso di te!
var giocatore: Node3D = null

@onready var mesh_scudo = $MeshScudo if has_node("MeshScudo") else null
var materiale_scudo: StandardMaterial3D = null

func _ready():
	# Cerca il Guerriero in modo sicuro!
	var nodo_guerriero = get_tree().root.find_child("Guerriero", true, false)
	if nodo_guerriero:
		giocatore = nodo_guerriero
	else:
		if get_tree().root.get_child(0).has_node("Guerriero"):
			giocatore = get_tree().root.get_child(0).get_node("Guerriero")
			
	body_entered.connect(_on_body_entered)
	
	# --- CREIAMO UN MATERIALE UNICO VIA CODICE PER LO SCUDO ---
	if mesh_scudo:
		materiale_scudo = StandardMaterial3D.new()
		materiale_scudo.albedo_color = Color(0, 1, 0.2)
		materiale_scudo.emission_enabled = true
		materiale_scudo.emission = Color(0, 1, 0.2)
		materiale_scudo.emission_energy_multiplier = 3.0 # Calibrato per il Tonemap ACES
		materiale_scudo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		materiale_scudo.albedo_color.a = 0.85
		mesh_scudo.material_override = materiale_scudo

func _physics_process(delta):
	if giocatore and is_instance_valid(giocatore):
		# 1. ROTAZIONE LENTA E GRADUALE (Ti permette di aggirarlo da dietro!)
		var dir_verso_giocatore = (giocatore.global_position - global_position).normalized()
		var angolo_bersaglio = atan2(-dir_verso_giocatore.x, -dir_verso_giocatore.z)
		rotation.y = lerp_angle(rotation.y, angolo_bersaglio, velocita_rotazione * delta)
		
		# 2. MOVIMENTO IN AVANTI
		var direzione = -transform.basis.z # In Godot, -Z è il davanti!
		direzione.y = 0 
		global_position += direzione.normalized() * velocita_inseguimento * delta

func _on_body_entered(body):
	if body.name == "Guerriero" or body.has_method("is_player"):
		if body.get("sta_shottando_dash") == true:
			# Il davanti del nemico è la direzione -transform.basis.z
			var dir_davanti = -transform.basis.z.normalized()
			var dir_dash = body.velocity.normalized()
			
			# Se il dash va contro la faccia anteriore dello scudo (prodotto scalare negativo)
			if dir_davanti.dot(dir_dash) < -0.15:
				effetto_rimbalzo_scudo(body)
			else:
				# Colpito di lato o alle spalle: Muore!
				subisci_danno()
		elif body.has_method("puo_subire_danno") and body.puo_subire_danno():
			if body.has_method("ricevi_danno"):
				body.ricevi_danno()

func effetto_rimbalzo_scudo(player):
	if not player or not is_instance_valid(player): return
	
	# Respinge il giocatore indietro
	var dir_respinta = (player.global_position - global_position).normalized()
	dir_respinta.y = 0
	player.velocity = dir_respinta * 35.0
	
	# --- FLASH DEL COLORE DELLO SCUDO ---
	if materiale_scudo:
		materiale_scudo.albedo_color = Color(1, 1, 0.8)
		materiale_scudo.emission = Color(1, 1, 0.8)
		materiale_scudo.emission_energy_multiplier = 6.0
		
		var tween = create_tween()
		tween.tween_interval(0.15)
		tween.tween_callback(func():
			if materiale_scudo:
				materiale_scudo.albedo_color = Color(0, 1, 0.2)
				materiale_scudo.emission = Color(0, 1, 0.2)
				materiale_scudo.emission_energy_multiplier = 3.0
		)

func subisci_danno():
	if has_node("/root/SFX"):
		SFX.suona("enemydead", -1.0, true) # Il true finale fa fare quel fantastico pitch casuale alle uccisioni!
		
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
	mat.albedo_color = Color(0, 1, 0.3) 
	mat.emission_enabled = true
	mat.emission = Color(0, 1, 0.3)
	mat.emission_energy_multiplier = 3.0 # Calibrato per il Tonemap
	particelle.material_override = mat
	
	var mini_mesh = PrismMesh.new()
	mini_mesh.size = Vector3(0.25, 0.25, 0.25)
	particelle.mesh = mini_mesh
	
	particelle.amount = 40
	particelle.lifetime = 0.6
	particelle.one_shot = true
	particelle.explosiveness = 1.0
	particelle.direction = Vector3.UP
	particelle.spread = 180.0
	particelle.initial_velocity_min = 10.0
	particelle.initial_velocity_max = 16.0
	particelle.emitting = true

	var timer_pulizia = get_tree().create_timer(1.0)
	timer_pulizia.timeout.connect(particelle.queue_free)
