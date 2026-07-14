extends Node

# Carichiamo in memoria tutti i tuoi file dalla cartella res://sfx
var suoni: Dictionary = {
	"bossimpact": preload("res://sfx/bossimpact.wav"),
	"dashcube": preload("res://sfx/dashcube.wav"),
	"enemydead": preload("res://sfx/enemydead.wav"),
	"laserbeam": preload("res://sfx/laserbeam.wav"),
	"telegraphalert": preload("res://sfx/telegraphalert.mp3")
}

# Creiamo un pool (una riserva) di 12 riproduttori audio simultanei per gestire il caos!
var numero_canali: int = 12
var canali: Array[AudioStreamPlayer] = []

func _ready():
	for i in range(numero_canali):
		var lettore = AudioStreamPlayer.new()
		add_child(lettore)
		canali.append(lettore)

# La funzione magica da chiamare da tutto il gioco!
func suona(nome_suono: String, volume_db: float = 0.0, variazione_pitch: bool = false):
	if not suoni.has(nome_suono) or suoni[nome_suono] == null:
		return
		
	# Cerca il primo canale audio che in questo millisecondo è libero (non sta suonando)
	for lettore in canali:
		if not lettore.playing:
			lettore.stream = suoni[nome_suono]
			lettore.volume_db = volume_db
			
			# Se attiviamo il pitch casuale, il suono varierà leggermente in acuto/grave
			if variazione_pitch:
				lettore.pitch_scale = randf_range(0.92, 1.08)
			else:
				lettore.pitch_scale = 1.0
				
			lettore.play()
			break
