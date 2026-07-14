extends Area3D

var direzione: Vector3 = Vector3.ZERO
var velocita: float = 8.5 # Rallentato per darti il tempo fisico di schivarlo
var durata_vita: float = 4.0 

func _ready():
	body_entered.connect(_on_body_entered)

func _physics_process(delta):
	global_position += direzione * velocita * delta
	durata_vita -= delta
	if durata_vita <= 0:
		queue_free()

func _on_body_entered(body):
	# Se colpisce il Guerriero, gli fa danno (come già fa il tuo codice)
	if body.name == "Guerriero" or body.has_method("is_player"):
		if body.has_method("ricevi_danno") and body.puo_subire_danno():
			body.ricevi_danno()
		queue_free() # Il proiettile si distrugge
		
	# --- NUOVO: SE COLPISCE UN OSTACOLO NEON O IL PAVIMENTO ---
	elif body is StaticBody3D:
		# Se l'oggetto ha la nostra funzione di reazione, facciamolo lampeggiare!
		if body.has_method("colpito_da_attacco"):
			body.colpito_da_attacco()
			
		# Qui se vuoi puoi creare una piccola particella di scintilla!
		queue_free() # Il proiettile si schianta e si distrugge sul muro!
