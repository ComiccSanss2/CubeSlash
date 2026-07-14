extends CanvasLayer

var btn1: Button
var btn2: Button
var btn3: Button

var catalogo_base = [
	{"id": "lama_gigante", "titolo": "TITANIC BLADE", "desc": "Laser Sword size\nincreased by 35%!"},
	{"id": "turbina_dash", "titolo": "DASH TURBINE", "desc": "Dash Cooldown\nreduced by 0.06s!"},
	{"id": "combo_estesa", "titolo": "CYBER FLOW", "desc": "Combo window duration\nextended by 0.8s!"},
	{"id": "scudo_emergenza", "titolo": "SHIELD REPAIR", "desc": "Heal 1 HP instantly.\nIf full, +1 Max HP!"},
	{"id": "iper_velocita", "titolo": "HYPER ENGINES", "desc": "Movement speed +2\nand boosted Dash power!"},
	
	{"id": "scia_plasma", "titolo": "PLASMA TRAIL I", "desc": "Dashing leaves behind\nan explosive neon mine!"},
	{"id": "sonic_boom", "titolo": "SONIC BOOM I", "desc": "Ending a Dash releases\na destructive shockwave!"},
	{"id": "orbital_bit", "titolo": "ORBITAL BIT I", "desc": "A lethal neon cube\nconstantly orbits you!"},
	{"id": "vendetta_emp", "titolo": "EMP RETALIATION I", "desc": "Taking damage unleashes\na massive screen EMP!"},
	{"id": "crono_colpo", "titolo": "CHRONO STRIKE I", "desc": "Kills grant +2 Combo\nand brief slow-motion!"}
]

var scelte_attuali = []

func _ready():
	process_mode = PROCESS_MODE_ALWAYS
	visible = false
	btn1 = find_child("Button", true, false)
	btn2 = find_child("Button2", true, false)
	btn3 = find_child("Button3", true, false)
	
	if btn1: btn1.pressed.connect(func(): _on_bottone_cliccato(0))
	if btn2: btn2.pressed.connect(func(): _on_bottone_cliccato(1))
	if btn3: btn3.pressed.connect(func(): _on_bottone_cliccato(2))

func apri_menu():
	if has_node("/root/SFX"): SFX.suona("telegraphalert", 1.0, false)
		
	var pool = catalogo_base.duplicate(true)
	var guerriero = get_tree().root.find_child("Guerriero", true, false)
	
	# --- OBSTACLE HACKING: AGGIORNAMENTO DINAMICO DEI TESTI ---
	if guerriero:
		for carta in pool:
			match carta["id"]:
				"scia_plasma":
					if guerriero.livello_scia_plasma == 1:
						carta["titolo"] = "PLASMA TRAIL II"
						carta["desc"] = "Drops 3 MINES along\nyour Dash trajectory!"
					elif guerriero.livello_scia_plasma >= 2:
						carta["titolo"] = "PLASMA TRAIL III"
						carta["desc"] = "Mines are 50% LARGER\nand deal DOUBLE damage!"
				"sonic_boom":
					if guerriero.livello_sonic_boom == 1:
						carta["titolo"] = "SONIC BOOM II"
						carta["desc"] = "Shockwave radius is\nMASSIVELY expanded!"
					elif guerriero.livello_sonic_boom >= 2:
						carta["titolo"] = "SONIC BOOM III"
						carta["desc"] = "Triggers TWO shockwaves:\nAt Dash start AND end!"
				"orbital_bit":
					if guerriero.livello_orbital_bit == 1:
						carta["titolo"] = "ORBITAL BIT II"
						carta["desc"] = "Spawns a SECOND cube\nfor double protection!"
					elif guerriero.livello_orbital_bit >= 2:
						carta["titolo"] = "ORBITAL BIT III"
						carta["desc"] = "Spawns 3 CUBES spinning\nat hyper-velocity!"
	
	pool.shuffle()
	scelte_attuali = [pool[0], pool[1], pool[2]]
	
	if btn1: btn1.text = scelte_attuali[0]["titolo"] + "\n\n" + scelte_attuali[0]["desc"]
	if btn2: btn2.text = scelte_attuali[1]["titolo"] + "\n\n" + scelte_attuali[1]["desc"]
	if btn3: btn3.text = scelte_attuali[2]["titolo"] + "\n\n" + scelte_attuali[2]["desc"]
	
	visible = true

func _on_bottone_cliccato(indice: int):
	if has_node("/root/SFX"): SFX.suona("dashcube", 0.0, false)
	visible = false
	var guerriero = get_tree().root.find_child("Guerriero", true, false)
	if guerriero and guerriero.has_method("applica_potenziamento"):
		guerriero.applica_potenziamento(scelte_attuali[indice]["id"])
