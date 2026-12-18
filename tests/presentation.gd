extends SceneTree

const Console := preload("res://main.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func _init() -> void:
	run.call_deferred()

func run() -> void:
	var panel := Console.new()
	root.add_child(panel)
	panel.game.begin(0,1,1,42)
	panel.active = true
	panel.speed = 0
	panel.game.profile.motion = true
	var before := panel.game.s.duplicate(true)
	panel.play_film(-1)
	panel.close_film()
	check(panel.screen=="menu","opening skip")
	panel.show_screen("play")
	panel.cycle_mode()
	var origin := (panel.point(1)-panel.MAP.position)/panel.MAP.size
	var pixel := Vector2i(origin*Vector2(panel.heat.SIZE))
	check(absf(panel.heat.image.get_pixelv(pixel).r-.18)<.01,"18% adoption hotspot")
	panel.cycle_mode()
	check(panel.heat.image.get_pixelv(pixel).r==0,"pressure replaces adoption")
	panel.cycle_mode()
	check(panel.mode==0 and panel.game.s==before,"views preserve simulation")
	panel.music.enable(true)
	panel.music.mix_to(5,100)
	check(panel.music.players[2].volume_db > -10,"final layer rises")
	panel.music.mix_to(5,0)
	check(panel.music.players[1].volume_db < -70 and panel.music.players[2].volume_db < -70,"calm mix")
	for track: AudioStreamPlayer in panel.music.players:
		check(track.stream.loop and absf(track.stream.get_length()-48)<.05,"loop length")
	panel.play_film(8)
	var confrontation: Control = panel.ui.get_child(1)
	confrontation.set_process(false)
	confrontation.elapsed = 4
	confrontation.update_frame()
	check(confrontation.caption.text==confrontation.LINES[8][1],"confrontation broadcast")
	panel.close_film()
	check(panel.screen=="play","confrontation resumes campaign")
	for outcome in 8:
		panel.game.s.ending = outcome
		panel.finish_campaign()
		check(panel.screen=="film" and panel.sequence==outcome,"correct ending")
		var film: Control = panel.ui.get_child(1)
		film.set_process(false)
		for beat in 3:
			film.elapsed = 1+3*beat
			film.update_frame()
			check(film.caption.text==film.LINES[outcome][beat],"caption")
			await process_frame
		film._process(3)
		check(panel.screen=="ending","automatic results")
	panel.game.profile.motion = false
	panel.finish_campaign()
	check(panel.screen=="ending","reduced motion bypass")
	print("Presentation failures ",failures)
	quit(failures)
