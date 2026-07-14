extends CharacterBody3D

@export var sensibilita_mouse: float = 0.1
@export var velocita_movimento: float = 10.0 
@export var forza_dash: float = 45.0
@export var durata_dash: float = 0.15
@export var cooldown_dash: float = 0.3
@export var durata_finestra_combo: float = 2.0
@export var durata_invincibilita_post_dash: float = 0.15

@export var vite_massime: int = 3
@export var durata_invincibilita_danno: float = 1.5 

# --- VARIABILI ROGUELIKE & SPADA ---
var livello_attuale: int = 1
var xp_attuali: int = 0
var xp_richiesti: int = 15
var scala_spada: float = 1.0 # Memorizza la grandezza reale della lama!

# --- LIVELLI DEI POTENZIAMENTI EVOLUTIVI ---
var livello_scia_plasma: int = 0
var livello_sonic_boom: int = 0
var livello_orbital_bit: int = 0
var livello_emp: int = 0
var livello_crono: int = 0
var contenitore_satelliti: Node3D = null

var vite_attuali: int = 3
var sta_invincibile: bool = false
var timer_invincibilita: float = 0.0

var sta_shottando_dash: bool = false
var timer_dash: float = 0.0
var timer_cooldown: float = 0.0
var timer_scia: float = 0.0 

var punti: int = 0
var combo: int = 1
var timer_reset_combo: float = 0.0
var nemici_abbattuti: int = 0 
var tempo_trascorso: float = 0.0 

var posizione_originale_wrapper: Vector2 = Vector2.ZERO
var gravita: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var spring_arm = $SpringArm3D if has_node("SpringArm3D") else null
@onready var label_punti = $CanvasLayer/LabelPunti if has_node("CanvasLayer/LabelPunti") else null
@onready var label_vite = $CanvasLayer/LabelVite if has_node("CanvasLayer/LabelVite") else null
@onready var label_tempo = $CanvasLayer/LabelTempo if has_node("CanvasLayer/LabelTempo") else null        
@onready var label_uccisioni = $CanvasLayer/LabelUccisioni if has_node("CanvasLayer/LabelUccisioni") else null  

@onready var label_combo = $CanvasLayer/ComboWrapper/LabelCombo if has_node("CanvasLayer/ComboWrapper/LabelCombo") else ($CanvasLayer/LabelCombo if has_node("CanvasLayer/LabelCombo") else null)
@onready var combo_wrapper = $CanvasLayer/ComboWrapper if has_node("CanvasLayer/ComboWrapper") else null

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	Engine.time_scale = 1.0
	vite_attuali = vite_massime
	tempo_trascorso = 0.0
	
	if combo_wrapper:
		posizione_originale_wrapper = combo_wrapper.position
	elif label_combo:
		posizione_originale_wrapper = label_combo.position
		
	if label_combo:
		label_combo.pivot_offset = label_combo.get_combined_minimum_size() / 2.0
		
	aggiorna_interfaccia()
	
	# --- SETUP HITBOX DELLA SPADA LASER (FIX ANTI-CRASH det == 0) ---
	if has_node("SpadaLaser"):
		# Usiamo 0.001 invece di ZERO per non far fallire l'inversione della matrice fisica!
		$SpadaLaser.scale = Vector3(0.001, 0.001, 0.001)
		$SpadaLaser.monitoring = false # Spegniamo l'ascolto quando è invisibile
		if $SpadaLaser.has_signal("area_entered"):
			$SpadaLaser.area_entered.connect(_on_spada_colpisce)
		if $SpadaLaser.has_signal("body_entered"):
			$SpadaLaser.body_entered.connect(_on_spada_colpisce)

func _input(event):
	if spring_arm and event is InputEventMouseMotion and not sta_shottando_dash and Engine.time_scale > 0.2:
		rotate_y(deg_to_rad(-event.relative.x * sensibilita_mouse))
		spring_arm.rotate_x(deg_to_rad(event.relative.y * sensibilita_mouse))
		spring_arm.rotation.x = clamp(spring_arm.rotation.x, deg_to_rad(-50), deg_to_rad(30))

func _physics_process(delta):
	if Input.is_action_just_pressed("ui_cancel"):
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		else:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

	if Engine.time_scale > 0.1:
		tempo_trascorso += delta
		aggiorna_cronometro()

	if timer_dash > 0:
		timer_dash -= delta
		
		timer_scia -= delta
		if timer_scia <= 0:
			crea_fantasma_scia()
			timer_scia = 0.03 
			
		if timer_dash <= 0:
			sta_shottando_dash = false
			velocity = Vector3.ZERO
			
			if livello_sonic_boom >= 1:
				crea_mini_shockwave()
			
			sta_invincibile = true
			timer_invincibilita = durata_invincibilita_post_dash
			
			# --- FIX ANTI-CRASH: Rimpiccioliamo a 0.001 e spegniamo la collisione ---
			if has_node("SpadaLaser"):
				$SpadaLaser.monitoring = false
				var tween_nascondi = create_tween()
				tween_nascondi.tween_property($SpadaLaser, "scale", Vector3(0.001, 0.001, 0.001), 0.1)

	if timer_invincibilita > 0:
		var delta_reale = delta / (Engine.time_scale if Engine.time_scale > 0.01 else 1.0)
		timer_invincibilita -= delta_reale
		
		if has_node("MeshInstance3D"):
			$MeshInstance3D.visible = (Engine.get_frames_drawn() % 6 < 3)
			
		if timer_invincibilita <= 0:
			sta_invincibile = false
			if has_node("MeshInstance3D"):
				$MeshInstance3D.visible = true
			
	if timer_cooldown > 0:
		timer_cooldown -= delta
		
	if timer_reset_combo > 0:
		timer_reset_combo -= delta
		
		if label_combo and combo > 1:
			var percentuale_tempo = timer_reset_combo / durata_finestra_combo
			var bonus_dimensione = (float(combo) * 0.08) * percentuale_tempo
			var pulsazione_onda = sin(Engine.get_frames_drawn() * 0.15) * 0.05
			var scala_calcolata = 1.0 + bonus_dimensione + pulsazione_onda
			
			var scala_finale = clamp(scala_calcolata, 1.0, 2.2)
			label_combo.scale = Vector2(scala_finale, scala_finale)
			
			var target_nodo = combo_wrapper if combo_wrapper else label_combo
			if combo >= 3:
				var intensita_vibrazione = clamp(float(combo) * 1.0 * percentuale_tempo, 0.0, 15.0)
				var offset_casuale = Vector2(
					randf_range(-intensita_vibrazione, intensita_vibrazione),
					randf_range(-intensita_vibrazione, intensita_vibrazione)
				)
				target_nodo.position = posizione_originale_wrapper + offset_casuale
			else:
				target_nodo.position = posizione_originale_wrapper
				
		if timer_reset_combo <= 0:
			combo = 1
			var target_nodo = combo_wrapper if combo_wrapper else label_combo
			if target_nodo:
				target_nodo.position = posizione_originale_wrapper
			aggiorna_interfaccia()
	else:
		var target_nodo = combo_wrapper if combo_wrapper else label_combo
		if target_nodo:
			target_nodo.position = posizione_originale_wrapper

	var input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var avanti = -transform.basis.z
	var destra = -transform.basis.x 
	var direzione = (avanti * input_dir.y + destra * input_dir.x).normalized()

	if Input.is_action_just_pressed("ui_accept") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		if timer_cooldown <= 0 and not sta_shottando_dash:
			sta_shottando_dash = true
			timer_dash = durata_dash
			timer_cooldown = cooldown_dash
			timer_scia = 0.0 
			
			if has_node("/root/SFX"):
				SFX.suona("dashcube", -2.0, true)
			
			if livello_scia_plasma >= 1:
				crea_mina_plasma(global_position)
				if livello_scia_plasma >= 2:
					get_tree().create_timer(durata_dash * 0.45).timeout.connect(func(): if sta_shottando_dash: crea_mina_plasma(global_position))
					get_tree().create_timer(durata_dash * 0.85).timeout.connect(func(): if sta_shottando_dash: crea_mina_plasma(global_position))
			
			if livello_sonic_boom >= 3:
				crea_mini_shockwave()
			
			# --- FIX ANTI-CRASH: Accendiamo l'hitbox all'inizio dell'attacco ---
			if has_node("SpadaLaser"):
				var lama = $SpadaLaser
				lama.monitoring = true # Attiviamo la collisione solo durante il Dash!
				lama.scale = Vector3(scala_spada, scala_spada, scala_spada)
				lama.rotation.y = 0.0
				
				var tween_lama = create_tween()
				tween_lama.tween_property(lama, "rotation:y", float(2 * PI), durata_dash)
			
			var dir_dash = direzione if direzione.length() > 0.1 else avanti.normalized()
			velocity = dir_dash * forza_dash

	if not sta_shottando_dash:
		if direzione.length() > 0.1:
			velocity.x = direzione.x * velocita_movimento
			velocity.z = direzione.z * velocita_movimento
		else:
			velocity.x = move_toward(velocity.x, 0.0, velocita_movimento * 2)
			velocity.z = move_toward(velocity.z, 0.0, velocita_movimento * 2)
			
		if not is_on_floor():
			velocity.y -= gravita * delta
	else:
		velocity.y = 0 

	if has_node("MeshInstance3D"):
		var mesh_corpo = $MeshInstance3D
		if sta_shottando_dash:
			mesh_corpo.scale.y = move_toward(mesh_corpo.scale.y, 1.8, delta * 15.0)
			mesh_corpo.scale.x = move_toward(mesh_corpo.scale.x, 0.4, delta * 15.0)
			mesh_corpo.scale.z = move_toward(mesh_corpo.scale.z, 0.4, delta * 15.0)
		elif velocity.length() > 0.1:
			mesh_corpo.scale.y = move_toward(mesh_corpo.scale.y, 1.1, delta * 5.0)
			mesh_corpo.scale.x = move_toward(mesh_corpo.scale.x, 0.9, delta * 5.0)
			mesh_corpo.scale.z = move_toward(mesh_corpo.scale.z, 0.9, delta * 5.0)
		else:
			mesh_corpo.scale.y = move_toward(mesh_corpo.scale.y, 1.0, delta * 8.0)
			mesh_corpo.scale.x = move_toward(mesh_corpo.scale.x, 1.0, delta * 8.0)
			mesh_corpo.scale.z = move_toward(mesh_corpo.scale.z, 1.0, delta * 8.0)

	move_and_slide()
	
	for i in range(get_slide_collision_count()):
		var collisione = get_slide_collision(i)
		var collider = collisione.get_collider()
		if collider and collider.has_method("colpito_da_attacco"):
			if sta_shottando_dash:
				collider.colpito_da_attacco(self)

func ricevi_danno():
	if not puo_subire_danno():
		return
		
	vite_attuali -= 1
	combo = 1
	aggiorna_interfaccia()
	
	if livello_emp >= 1:
		crea_esplosione_emp()
	
	if vite_attuali <= 0:
		morte_giocatore()
		return
		
	sta_invincibile = true
	timer_invincibilita = durata_invincibilita_danno
	
	Engine.time_scale = 0.05
	var timer_reale = get_tree().create_timer(0.4, true, false, true)
	await timer_reale.timeout
	Engine.time_scale = 1.0

func morte_giocatore():
	Engine.time_scale = 1.0
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().call_deferred("reload_current_scene")

func puo_subire_danno() -> bool:
	return not sta_shottando_dash and not sta_invincibile

func crea_fantasma_scia():
	var fantasma = MeshInstance3D.new()
	if has_node("MeshInstance3D"):
		fantasma.mesh = $MeshInstance3D.mesh
		
	get_parent().add_child(fantasma)
	fantasma.global_transform = global_transform
	
	var mat_scia = StandardMaterial3D.new()
	mat_scia.albedo_color = Color(0, 0.8, 1) 
	mat_scia.emission_enabled = true
	mat_scia.emission = Color(0, 0.6, 1)
	mat_scia.emission_energy_multiplier = 8.0 
	fantasma.set_surface_override_material(0, mat_scia)
	
	var tween = fantasma.create_tween()
	tween.tween_property(fantasma, "scale", Vector3.ZERO, 0.25)
	tween.tween_callback(fantasma.queue_free)

func registra_uccisione():
	nemici_abbattuti += 1 
	
	if livello_crono >= 1:
		combo += 1
		punti += 10 * combo
		xp_attuali += 1 * combo
		Engine.time_scale = 0.6
		get_tree().create_timer(0.08, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
		
	punti += 10 * combo
	xp_attuali += 1 * combo
	combo += 1
	timer_reset_combo = durata_finestra_combo
	aggiorna_interfaccia()
	
	if label_combo:
		label_combo.scale = Vector2(1.5, 1.5)
		label_combo.pivot_offset = label_combo.get_combined_minimum_size() / 2.0
	
	if has_node("MeshInstance3D"):
		var mat = $MeshInstance3D.get_surface_override_material(0)
		if mat:
			mat.emission_energy_multiplier = 3.0 + (combo * 0.3)
			
	if xp_attuali >= xp_richiesti:
		innesca_level_up()

func innesca_level_up():
	livello_attuale += 1
	xp_attuali -= xp_richiesti
	xp_richiesti = int(xp_richiesti * 1.5)
	
	Engine.time_scale = 0.0
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	var menu = get_tree().root.find_child("MenuPotenziamenti", true, false)
	if menu and menu.has_method("apri_menu"):
		menu.apri_menu()

func applica_potenziamento(codice_potenziamento: String):
	match codice_potenziamento:
		"lama_gigante":
			scala_spada *= 1.35
		"turbina_dash":
			cooldown_dash = max(0.08, cooldown_dash - 0.06)
		"combo_estesa":
			durata_finestra_combo += 0.8
		"scudo_emergenza":
			if vite_attuali < vite_massime:
				vite_attuali += 1
			else:
				vite_massime += 1
				vite_attuali = vite_massime
		"iper_velocita":
			velocita_movimento += 2.0
			forza_dash += 8.0
			
		# --- ABILITÀ EVOLUTIVE ---
		"scia_plasma":
			livello_scia_plasma += 1
		"sonic_boom":
			livello_sonic_boom += 1
		"orbital_bit":
			livello_orbital_bit += 1
			aggiorna_satelliti()
		"vendetta_emp":
			livello_emp += 1
		"crono_colpo":
			livello_crono += 1
			
	aggiorna_interfaccia()
	get_tree().paused = false
	Engine.time_scale = 1.0
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

# ==============================================================================
# --- SISTEMA DI COLPO UNIVERSALE ANTI-BUG ---
# ==============================================================================

func colpisci_nemico(nodo) -> bool:
	if not nodo or not is_instance_valid(nodo):
		return false
	if nodo == self or nodo.has_method("is_player") or "Guerriero" in nodo.name:
		return false
		
	var target = nodo
	var colpito = false
	
	if target.has_method("subisci_danno"):
		target.subisci_danno()
		colpito = true
	elif target.has_method("ricevi_danno"):
		target.ricevi_danno()
		colpito = true
	elif target.has_method("colpito_da_attacco"):
		target.colpito_da_attacco(self)
		colpito = true
	elif target.get_parent():
		var genitore = target.get_parent()
		if genitore != self and not genitore.has_method("is_player") and not "Guerriero" in genitore.name:
			if genitore.has_method("subisci_danno"):
				genitore.subisci_danno()
				colpito = true
			elif genitore.has_method("ricevi_danno"):
				genitore.ricevi_danno()
				colpito = true
			elif genitore.has_method("colpito_da_attacco"):
				genitore.colpito_da_attacco(self)
				colpito = true
				
	return colpito

func _on_spada_colpisce(bersaglio):
	if not sta_shottando_dash or not bersaglio or not is_instance_valid(bersaglio):
		return
		
	if bersaglio.has_method("effetto_rimbalzo_scudo"):
		var dir_davanti = -bersaglio.transform.basis.z.normalized()
		var dir_dash = velocity.normalized()
		if dir_davanti.dot(dir_dash) < -0.15:
			bersaglio.effetto_rimbalzo_scudo(self)
			return
			
	colpisci_nemico(bersaglio)

# ==============================================================================
# --- MOTORE DI EVOLUZIONE PROCEDURALE ---
# ==============================================================================

func crea_mina_plasma(pos_iniziale: Vector3):
	var mina = Area3D.new()
	get_parent().add_child(mina)
	# Alziamo la mina a 0.5 per intercettare i nemici fluttuanti
	mina.global_position = Vector3(pos_iniziale.x, 0.5, pos_iniziale.z)
	
	mina.collision_layer = 0
	mina.collision_mask = 0xFFFFFFFF
	mina.monitoring = true
	mina.monitorable = false
	
	var scala_extra = 1.8 if livello_scia_plasma >= 3 else 1.2 # Più larghi!
	
	var mesh_inst = MeshInstance3D.new()
	var torus = TorusMesh.new()
	torus.inner_radius = 0.8 * scala_extra; torus.outer_radius = 1.0 * scala_extra
	mesh_inst.mesh = torus
	mina.add_child(mesh_inst)
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.0, 0.9, 1.0, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true; mat.emission = Color(0.0, 0.9, 1.0)
	mat.emission_energy_multiplier = 10.0
	mesh_inst.material_override = mat
	
	# COLLISIONE CILINDRICA VOLUMETRICA (Alta 1.5 metri per prendere i fluttuanti!)
	var col = CollisionShape3D.new()
	var shape = CylinderShape3D.new()
	shape.radius = 1.2 * scala_extra; shape.height = 1.5
	col.shape = shape
	mina.add_child(col)
	
	var esplosa = [false]
	var colpo_func = func(bersaglio):
		if esplosa[0]: return
		if colpisci_nemico(bersaglio):
			esplosa[0] = true
			if has_node("/root/SFX"): SFX.suona("enemydead", -2.0, true)
			if livello_scia_plasma >= 3: colpisci_nemico(bersaglio)
			crea_particelle_esplosione_mina(mina.global_position)
			mina.queue_free()
			
	mina.area_entered.connect(colpo_func)
	mina.body_entered.connect(colpo_func)
	
	var tween = mina.create_tween()
	tween.tween_property(mesh_inst, "scale", Vector3(1.0, 1.0, 1.0), 0.25).from(Vector3(0.1, 0.1, 0.1))
	tween.tween_interval(1.3)
	tween.tween_callback(func(): if is_instance_valid(mina): crea_particelle_esplosione_mina(mina.global_position); mina.queue_free())

func crea_particelle_esplosione_mina(pos: Vector3):
	var particelle = CPUParticles3D.new()
	get_parent().add_child(particelle)
	particelle.global_position = pos
	
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(0.0, 1.0, 1.0)
	mat.emission_enabled = true; mat.emission = Color(0.0, 1.0, 1.0)
	mat.emission_energy_multiplier = 6.0
	particelle.material_override = mat
	
	var mini_mesh = PrismMesh.new()
	mini_mesh.size = Vector3(0.2, 0.2, 0.2)
	particelle.mesh = mini_mesh
	
	particelle.amount = 20; particelle.lifetime = 0.4; particelle.one_shot = true
	particelle.explosiveness = 1.0; particelle.direction = Vector3.UP
	particelle.spread = 180.0; particelle.initial_velocity_min = 6.0; particelle.initial_velocity_max = 12.0
	particelle.emitting = true
	
	var timer_pulizia = get_tree().create_timer(0.6)
	timer_pulizia.timeout.connect(particelle.queue_free)

func crea_mini_shockwave():
	if has_node("/root/SFX"): SFX.suona("bossimpact", -6.0, true)
	
	var onda = Area3D.new()
	get_parent().add_child(onda)
	onda.global_position = Vector3(global_position.x, 0.5, global_position.z)
	
	# Parametri di sincronizzazione
	var raggio_finale = 4.0 * (1.0 + ((livello_sonic_boom - 1) * 0.4))
	var durata_espansione = 0.4
	
	# Mesh Visiva (Il Torus che vedi)
	var mesh_inst = MeshInstance3D.new()
	var torus = TorusMesh.new()
	torus.inner_radius = 0.1; torus.outer_radius = 0.3
	mesh_inst.mesh = torus
	onda.add_child(mesh_inst)
	
	var mat = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0, 1, 0.8, 0.6)
	mat.emission_enabled = true; mat.emission = Color(0, 1, 0.8)
	mesh_inst.material_override = mat
	
	# Collisione (L'Hitbox che fa danno)
	var col = CollisionShape3D.new()
	var shape = CylinderShape3D.new()
	shape.radius = 0.1 # Parte piccola
	shape.height = 2.0
	col.shape = shape
	onda.add_child(col)
	
	# LOGICA DI SINCRONIZZAZIONE:
	# Il danno avviene solo mentre l'onda visiva sta passando sul nemico
	var nemici_colpiti = []
	var colpo_func = func(bersaglio):
		if not bersaglio in nemici_colpiti:
			if colpisci_nemico(bersaglio):
				nemici_colpiti.append(bersaglio)
	onda.area_entered.connect(colpo_func)
	onda.body_entered.connect(colpo_func)
	
	# Animazione sincronizzata
	var tween = onda.create_tween().set_parallel(true)
	
	# La mesh si espande visivamente
	tween.tween_property(mesh_inst, "scale", Vector3(raggio_finale * 2, 1.0, raggio_finale * 2), durata_espansione)
	
	# La hitbox si espande ESATTAMENTE con la mesh
	tween.tween_method(func(val): shape.radius = val, 0.1, raggio_finale, durata_espansione)
	
	# Dissolvenza
	tween.tween_property(mat, "albedo_color:a", 0.0, durata_espansione)
	
	tween.chain().tween_callback(onda.queue_free)

func aggiorna_satelliti():
	if contenitore_satelliti and is_instance_valid(contenitore_satelliti):
		contenitore_satelliti.queue_free()
		remove_child(contenitore_satelliti)
		
	contenitore_satelliti = Node3D.new()
	add_child(contenitore_satelliti)
	
	var numero_cubi = clamp(livello_orbital_bit, 1, 8)
	var velocita_rotazione = max(0.5, 1.2 - (numero_cubi * 0.1))
	
	for i in range(numero_cubi):
		var area = Area3D.new()
		contenitore_satelliti.add_child(area)
		
		area.collision_layer = 0
		area.collision_mask = 0xFFFFFFFF
		area.monitoring = true
		area.monitorable = false
		
		var angolo = (float(i) / float(numero_cubi)) * (2 * PI)
		area.position = Vector3(cos(angolo) * 2.8, 0.5, sin(angolo) * 2.8)
		
		var mesh_inst = MeshInstance3D.new()
		var box = BoxMesh.new(); box.size = Vector3(0.45, 0.45, 0.45); mesh_inst.mesh = box
		area.add_child(mesh_inst)
		
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.2, 1, 0); mat.emission_enabled = true; mat.emission = Color(0.2, 1, 0)
		mat.emission_energy_multiplier = 6.0; mesh_inst.material_override = mat
		
		var col = CollisionShape3D.new()
		var shape = SphereShape3D.new(); shape.radius = 0.7; col.shape = shape
		area.add_child(col)
		
		var colpo_func = func(bersaglio):
			if colpisci_nemico(bersaglio):
				if has_node("/root/SFX"): SFX.suona("enemydead", -4.0, true)
		area.area_entered.connect(colpo_func)
		area.body_entered.connect(colpo_func)
	
	var tween = create_tween().set_loops()
	tween.tween_property(contenitore_satelliti, "rotation:y", float(2 * PI), velocita_rotazione).from(0.0)

func crea_esplosione_emp():
	if has_node("/root/SFX"): SFX.suona("telegraphalert", 2.0, false)
	var emp = Area3D.new()
	get_parent().add_child(emp)
	emp.global_position = global_position
	
	emp.collision_layer = 0
	emp.collision_mask = 0xFFFFFFFF
	emp.monitoring = true
	emp.monitorable = false
	
	var col = CollisionShape3D.new()
	var shape = SphereShape3D.new(); shape.radius = 16.0; col.shape = shape; emp.add_child(col)
	
	var colpo_func = func(bersaglio):
		colpisci_nemico(bersaglio)
	emp.area_entered.connect(colpo_func)
	emp.body_entered.connect(colpo_func)
	
	get_tree().create_timer(0.15).timeout.connect(emp.queue_free)

# ==============================================================================
# --- FUNZIONI UTILITY & INTERFACCIA ---
# ==============================================================================

func aggiorna_cronometro():
	if label_tempo:
		var minuti = int(tempo_trascorso) / 60
		var secondi = int(tempo_trascorso) % 60
		label_tempo.text = "TIME: %02d:%02d" % [minuti, secondi]

func aggiorna_interfaccia():
	if label_punti:
		label_punti.text = "POINTS: " + str(punti)
		
	if label_uccisioni:
		label_uccisioni.text = "KILLS: " + str(nemici_abbattuti)
		
	if label_combo:
		if combo > 1:
			label_combo.text = "COMBO: x" + str(combo)
			label_combo.visible = true
		else:
			label_combo.visible = false
			label_combo.scale = Vector2.ONE
			var target_nodo = combo_wrapper if combo_wrapper else label_combo
			if target_nodo:
				target_nodo.position = posizione_originale_wrapper
			
	if label_vite:
		var testo_vite = ""
		for i in range(vite_massime):
			if i < vite_attuali:
				testo_vite += "◆ "
			else:
				testo_vite += "◇ "
		label_vite.text = testo_vite.strip_edges()

func is_player():
	return true
