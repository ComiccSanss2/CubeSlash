extends Area3D

@export var velocita_inseguimento: float = 2.0
@export var distanza_evocazione: float = 14.0 # Sta molto lontano rispetto agli altri
@export var tempo_ricarica_evocazione: float = 3.5

var scena_colonna = preload("res://ColonnaLetale.tscn")
var giocatore: Node3D = null
var timer_evocazione: float = 2.0

func _ready():
	# Cerca il Guerriero in modo sicuro in tutto l'albero!
	var nodo_guerriero = get_tree().root.find_child("Guerriero", true, false)
	if nodo_guerriero:
		giocatore = nodo_guerriero
	else:
		if get_tree().root.get_child(0).has_node("Guerriero"):
			giocatore = get_tree().root.get_child(0).get_node("Guerriero")
			
	body_entered.connect(_on_body_entered)

func _physics_process(delta):
	if giocatore and is_instance_valid(giocatore):
		var distanza_attuale = global_position.distance_to(giocatore.global_position)
		var dir = (giocatore.global_position - global_position).normalized()
		dir.y = 0
		
		# Tenta di mantenere una distanza di sicurezza siderale
		if distanza_attuale > distanza_evocazione + 1.0:
			global_position += dir * velocita_inseguimento * delta
		elif distanza_attuale < distanza_evocazione - 1.0:
			global_position -= dir * velocita_inseguimento * delta
		
		# Animazione fluttuante (va su e giù dolcemente per sembrare un mago)
		global_position.y = 0.5 + sin(Engine.get_frames_drawn() * 0.05) * 0.15
		rotate_y(1.2 * delta)
		
		# Gestione evocazione
		timer_evocazione -= delta
		if timer_evocazione <= 0:
			evoca_colonna_sotto_giocatore()
			timer_evocazione = tempo_ricarica_evocazione

func evoca_colonna_sotto_giocatore():
	if not giocatore or not is_instance_valid(giocatore): return
	
	# 1. Suoniamo l'allarme sonoro nel momento in cui appare il preavviso della colonna!
	if has_node("/root/SFX"):
		SFX.suona("telegraphalert", 1.0, false)
	
	# 2. Evochiamo direttamente la colonna (che gestirà il suo MeshDecalWarning e il tempo di 1.5s in autonomia)
	var colonna = scena_colonna.instantiate()
	get_parent().add_child(colonna)
	colonna.global_position = Vector3(giocatore.global_position.x, 0.0, giocatore.global_position.z)

func _on_body_entered(body):
	if body.name == "Guerriero" or body.has_method("is_player"):
		if body.get("sta_shottando_dash") == true:
			subisci_danno()
		elif body.has_method("puo_subire_danno") and body.puo_subire_danno():
			# Infligge danno invece di ricaricare la scena rovinando i controlli!
			if body.has_method("ricevi_danno"):
				body.ricevi_danno()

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
	mat.albedo_color = Color(0.6, 0, 1) # Frammenti viola neon
	mat.emission_enabled = true
	mat.emission = Color(0.6, 0, 1)
	mat.emission_energy_multiplier = 3.0 # Aggiustato per non abbagliare il Tonemap
	particelle.material_override = mat
	
	var mini_mesh = PrismMesh.new()
	mini_mesh.size = Vector3(0.2, 0.2, 0.2)
	particelle.mesh = mini_mesh
	
	particelle.amount = 30
	particelle.lifetime = 0.5
	particelle.one_shot = true
	particelle.explosiveness = 1.0
	particelle.direction = Vector3.UP
	particelle.spread = 180.0
	particelle.initial_velocity_min = 8.0
	particelle.initial_velocity_max = 14.0
	particelle.emitting = true
	
	var timer_pulizia = get_tree().create_timer(1.0)
	timer_pulizia.timeout.connect(particelle.queue_free)
