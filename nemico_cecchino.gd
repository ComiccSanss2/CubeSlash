extends Area3D

@export var velocita_inseguimento: float = 2.5
@export var distanza_tiro: float = 10.0
@export var tempo_ricarica: float = 2.2

var scena_proiettile = preload("res://Proiettile.tscn")
var giocatore: Node3D = null
var timer_sparo: float = 1.5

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
		var distanza_attuale = global_position.distance_to(giocatore.global_position)
		var dir = (giocatore.global_position - global_position).normalized()
		dir.y = 0
		
		if distanza_attuale > distanza_tiro + 1.0:
			global_position += dir * velocita_inseguimento * delta
		elif distanza_attuale < distanza_tiro - 1.0:
			global_position -= dir * velocita_inseguimento * delta
		
		rotate_y(0.8 * delta)
		
		timer_sparo -= delta
		if timer_sparo <= 0:
			spara_proiettile()
			timer_sparo = tempo_ricarica

func spara_proiettile():
	if not giocatore or not is_instance_valid(giocatore): return
	var proiettile = scena_proiettile.instantiate()
	get_parent().add_child(proiettile)
	proiettile.global_position = global_position
	
	var dir_proiettile = (giocatore.global_position - global_position).normalized()
	dir_proiettile.y = 0 
	proiettile.direzione = dir_proiettile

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
	mat.albedo_color = Color(1, 1, 0) 
	mat.emission_enabled = true
	mat.emission = Color(1, 1, 0)
	mat.emission_energy_multiplier = 6.0
	particelle.material_override = mat
	
	var mini_mesh = PrismMesh.new()
	mini_mesh.size = Vector3(0.2, 0.2, 0.2)
	particelle.mesh = mini_mesh
	
	particelle.amount = 25
	particelle.lifetime = 0.5
	particelle.one_shot = true
	particelle.explosiveness = 1.0
	particelle.direction = Vector3.UP
	particelle.spread = 180.0
	particelle.initial_velocity_min = 8.0
	particelle.initial_velocity_max = 12.0
	particelle.emitting = true
	
	var timer_pulizia = get_tree().create_timer(1.0)
	timer_pulizia.timeout.connect(particelle.queue_free)
