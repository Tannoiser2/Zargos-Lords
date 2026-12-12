extends SceneTree
## Prova dei gesti con le dita sulla mappa:
## la rotazione segue le dita, due dita inclinano la vista 3D, la mappa non salta quando si staccano le dita.

var errori := 0
var invia: Callable

func controlla(ok: bool, cosa: String) -> void:
	print(("OK    " if ok else "ERRORE ") + cosa)
	if not ok:
		errori += 1

func tocca(i: int, p: Vector2, giu: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = giu
	invia.call(e)

func trascina(i: int, da: Vector2, a: Vector2) -> void:
	# a piccoli passi, come le dita vere
	var passi := 10
	for k in passi:
		var e := InputEventScreenDrag.new()
		e.index = i
		var p0 := da.lerp(a, float(k) / passi)
		var p1 := da.lerp(a, float(k + 1) / passi)
		e.position = p1
		e.relative = p1 - p0
		invia.call(e)

## due dita che girano insieme attorno al loro centro (il punto medio resta fermo: niente spostamento)
func gira_due(c: Vector2, a: Vector2, b: Vector2, gradi: float) -> void:
	var passi := 10
	for k in passi:
		for coppia in [[0, a], [1, b]]:
			var e := InputEventScreenDrag.new()
			e.index = coppia[0]
			var p0 := ruota_intorno(c, coppia[1], gradi * k / passi)
			var p1 := ruota_intorno(c, coppia[1], gradi * (k + 1) / passi)
			e.position = p1
			e.relative = p1 - p0
			invia.call(e)

## due dita che salgono insieme di 100 px
func sali_due(c: Vector2) -> void:
	tocca(0, c + Vector2(-120, 100), true)
	tocca(1, c + Vector2(120, 100), true)
	trascina(0, c + Vector2(-120, 100), c + Vector2(-120, 0))
	trascina(1, c + Vector2(120, 100), c + Vector2(120, 0))
	tocca(0, c + Vector2(-120, 0), false)
	tocca(1, c + Vector2(120, 0), false)

## pizzico: le dita si allontanano
func pizzico(c: Vector2) -> void:
	tocca(0, c + Vector2(-100, 0), true)
	tocca(1, c + Vector2(100, 0), true)
	trascina(0, c + Vector2(-100, 0), c + Vector2(-160, 0))
	tocca(0, c + Vector2(-160, 0), false)
	tocca(1, c + Vector2(100, 0), false)

func ruota_intorno(c: Vector2, p: Vector2, gradi: float) -> Vector2:
	return c + (p - c).rotated(deg_to_rad(gradi))

func fine() -> void:
	print("PROVA TOCCO: ", "tutto a posto" if errori == 0 else "%d errori" % errori)
	quit(1 if errori > 0 else 0)

## godot --headless --path . -s tests/prova_tocco.gd
func _initialize() -> void:
	var t := ZTavolo.new()
	root.add_child(t)
	await process_frame
	await process_frame
	t.set_process(false)
	invia = func(e): t._unhandled_input(e)
	var aggiorna := func():
		# la telecamera insegue gli obiettivi: qui la si porta subito al punto d'arrivo
		t._centro = t._centro_obiettivo
		t._distanza = t._distanza_obiettivo
		t._yaw = t._yaw_obiettivo
		t._pitch = t._pitch_obiettivo
		t._aggiorna_camera()
	aggiorna.call()
	var c := Vector2(root.get_visible_rect().size) / 2.0
	var terra: Vector3 = t._centro + Vector3(1.5, 0, 0.8)
	var s0 := t.camera.unproject_position(terra)
	var a := c + Vector2(-150, 0)
	var b := c + Vector2(150, 0)
	tocca(0, a, true)
	tocca(1, b, true)
	gira_due(c, a, b, 20)
	aggiorna.call()
	var s1 := t.camera.unproject_position(terra)
	var giro := (s0 - c).angle_to(s1 - c)
	controlla(giro > 0.05, "il tavolo gira nello stesso verso delle dita (%.1f gradi)" % rad_to_deg(giro))
	tocca(0, ruota_intorno(c, a, 20), false)
	var prima := [t._centro_obiettivo, t._distanza_obiettivo, t._yaw_obiettivo, t._pitch_obiettivo]
	b = ruota_intorno(c, b, 20)
	trascina(1, b, b + Vector2(-90, 120))
	controlla(t._centro_obiettivo.distance_to(prima[0]) < 0.0001 and t._distanza_obiettivo == prima[1] and t._yaw_obiettivo == prima[2] and t._pitch_obiettivo == prima[3], "staccando un dito il tavolo non salta")
	tocca(1, b + Vector2(-90, 120), false)
	aggiorna.call()
	var c0 := t._centro_obiettivo
	tocca(0, c, true)
	trascina(0, c, c + Vector2(120, -80))
	tocca(0, c + Vector2(120, -80), false)
	controlla(t._centro_obiettivo.distance_to(c0) > 0.3, "un dito sposta il tavolo")
	var d0 := t._distanza_obiettivo
	pizzico(c)
	controlla(t._distanza_obiettivo < d0 * 0.85, "il pizzico ingrandisce (distanza %.1f -> %.1f)" % [d0, t._distanza_obiettivo])
	var p0 := t._pitch_obiettivo
	sali_due(c)
	# pitch negativo: piu' vicino a zero = camera piu' bassa e radente
	controlla(absf(t._pitch_obiettivo - p0) > 0.1 and absf(t._pitch_obiettivo) < absf(p0), "due dita che salgono insieme inclinano la vista (pitch %.2f -> %.2f)" % [p0, t._pitch_obiettivo])
	aggiorna.call()
	var cliccati := []
	t.esagono_cliccato.connect(func(h, _s): cliccati.append(h))
	tocca(0, c, true)
	tocca(0, c, false)
	controlla(cliccati.size() == 1, "un tocco semplice seleziona l'esagono")
	fine()
