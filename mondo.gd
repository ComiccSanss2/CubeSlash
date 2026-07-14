extends Node3D

@export var scena_nemico: PackedScene = preload("res://Nemico.tscn")
@export var scena_cecchino: PackedScene = preload("res://NemicoCecchino.tscn")
@export var scena_mago: PackedScene = preload("res://NemicoMago.tscn")
@export var scena_scudiero: PackedScene = preload("res://NemicoScudiero.tscn") # <- Nuova scena Scudiero
@export var scena_boss: PackedScene = preload("res://BossCuboMadre.tscn")     # <- Nuova scena Boss

var giocatore: Node3D = null
var timer_spawn: float = 0.0
var tempo_tra_spawn: float = 3.0

# --- CONTROLLO FASE BOSS ---
var boss_attivo: bool = false
var boss_evocato_in_questo_loop: bool = false
var contatore_per_prossimo_boss: int = 50

func _ready():
	if has_node("Guerriero"):
		giocatore = get_node("Guerriero")

func _process(delta):
	if not giocatore or not is_instance_valid(giocatore):
		return
		
	var uccisioni = giocatore.get("nemici_abbattuti") if "nemici_abbattuti" in giocatore else 0
	
	# --- INNESCO BOSS FIGHT ---
	if uccisioni >= contatore_per_prossimo_boss and not boss_attivo and not boss_evocato_in_questo_loop:
		evoca_boss()
		return
		
	# Se c'è un Boss in arena, blocchiamo la generazione di nemici normali per non far laggare o intasare lo schermo!
	if boss_attivo:
		return
	
	tempo_tra_spawn = max(0.65, 3.0 - (uccisioni * 0.04))
	
	timer_spawn -= delta
	if timer_spawn <= 0:
		# --- SMISTAMENTO NEMICI BILANCIATO ---
		if uccisioni >= 30:
			var sorte = randf()
			if sorte < 0.18:
				genera_nemico(scena_mago)
			elif sorte < 0.35:
				genera_nemico(scena_scudiero) # 17% probabilità Scudiero
			elif sorte < 0.50:
				genera_nemico(scena_cecchino) # 15% probabilità Cecchino
			else:
				genera_nemico(scena_nemico)
		elif uccisioni >= 15:
			var sorte = randf()
			if sorte < 0.20:
				genera_nemico(scena_scudiero)
			elif sorte < 0.40:
				genera_nemico(scena_cecchino)
			else:
				genera_nemico(scena_nemico)
		else:
			genera_nemico(scena_nemico)
			
		timer_spawn = tempo_tra_spawn

func evoca_boss():
	boss_attivo = true
	boss_evocato_in_questo_loop = true
	
	if scena_boss == null: return
	
	# Facciamo comparire il boss al centro dell'arena, calando dall'alto!
	var boss_inst = scena_boss.instantiate()
	add_child(boss_inst)
	boss_inst.global_position = Vector3(giocatore.global_position.x, 15.0, giocatore.global_position.z - 10.0)
	
	var tween_entrata = create_tween()
	tween_entrata.tween_property(boss_inst, "position:y", 2.0, 1.0).set_trans(Tween.TRANS_BOUNCE)

func boss_sconfitto():
	boss_attivo = false
	boss_evocato_in_questo_loop = false
	# Il prossimo boss arriverà tra altre 50 uccisioni (a quota 100, 150, ecc.)
	contatore_per_prossimo_boss += 50

func genera_nemico(tipo_scena: PackedScene):
	if tipo_scena == null: return
	var nemico_inst = tipo_scena.instantiate()
	add_child(nemico_inst)
	
	var angolo = randf_range(0.0, 6.28318)
	var distanza = 18.0 
	var offset_posizione = Vector3(cos(angolo) * distanza, 0.5, sin(angolo) * distanza)
	nemico_inst.global_position = giocatore.global_position + offset_posizione
	
	if tipo_scena == scena_nemico:
		var uccisioni = giocatore.get("nemici_abbattuti") if "nemici_abbattuti" in giocatore else 0
		var bonus_velocita = uccisioni * 0.08
		nemico_inst.set("velocita_inseguimento", 4.0 + bonus_velocita)
