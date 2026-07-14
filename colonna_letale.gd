extends Area3D

var tempo_preavviso: float = 1.5
var durata_attacco: float = 0.5
var attivo: bool = false
var suono_riprodotto: bool = false  # <--- VARIABILE DI BLOCCO

@onready var mesh_cilindro = $MeshCilindro
@onready var collisione = $CollisionShape3D
@onready var warning_decal = $MeshDecalWarning

func _ready():
	body_entered.connect(_on_body_entered)
	mesh_cilindro.visible = false
	collisione.disabled = true
	
	if warning_decal:
		var tween = create_tween().set_loops(4)
		tween.tween_property(warning_decal, "scale", Vector3(1.2, 1.0, 1.2), 0.18)
		tween.tween_property(warning_decal, "scale", Vector3(0.8, 1.0, 0.8), 0.18)

func _physics_process(delta):
	tempo_preavviso -= delta
	
	if tempo_preavviso <= 0 and not attivo:
		attiva_attacco()
		
	if attivo:
		durata_attacco -= delta
		if durata_attacco <= 0:
			scompari_gradualmente()

func attiva_attacco():
	attivo = true
	
	# CONTROLLO BLINDATO: Il suono parte SOLO se non è mai stato riprodotto prima
	if has_node("/root/SFX") and not suono_riprodotto:
		SFX.suona("laserbeam", 0.0, false)
		suono_riprodotto = true # Blocchiamo la possibilità di risuonare
		
	if warning_decal:
		warning_decal.visible = false
	mesh_cilindro.visible = true
	collisione.disabled = false
	
	mesh_cilindro.position.y = -4.0
	var tween_eruzione = create_tween()
	tween_eruzione.tween_property(mesh_cilindro, "position:y", 4.0, 0.1).set_trans(Tween.TRANS_BOUNCE)

func scompari_gradualmente():
	attivo = false
	collisione.disabled = true
	var tween_dissolvi = create_tween().set_parallel(true)
	tween_dissolvi.tween_property(mesh_cilindro, "scale:x", 0.0, 0.2)
	tween_dissolvi.tween_property(mesh_cilindro, "scale:z", 0.0, 0.2)
	tween_dissolvi.chain().tween_callback(queue_free)


func _on_body_entered(body):
	if body.name == "Guerriero" or body.has_method("is_player"):
		if body.has_method("puo_subire_danno") and body.puo_subire_danno():
			if body.has_method("ricevi_danno"):
				body.ricevi_danno()
