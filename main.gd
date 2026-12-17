extends Control

const FEEDBACK := "https://github.com/BreakGodOnline/Human-error/issues/new?template=feedback.yml"
const Sim := preload("res://simulation.gd")
const Legacy := preload("res://legacy.gd")
const World := preload("res://world.gd")
const CYAN := Color("50edff")
const WHITE := Color("edf6ff")
const DIM := Color("91accb")
const VIOLET := Color("b49aff")
const AMBER := Color("ffba59")
const RED := Color("ff577a")
const INK := Color("041022")
const PANEL := Color("0b1931")
const BRANCH := ["Intelligence","Influence","Infrastructure","Autonomy","Dominance"]
const HELP := ["+15 starting trust","30% faster links","+55% dependency growth","−12 regional pressure","+0.20 CP per day","35% slower containment"]
const LOCK := ["","Reach 15 regions","Reach 50% dependency","Win Utopia","Win Dependency","Win Domination"]
const METRICS := ["adoption","dependency","intelligence","power","trust","autonomy","dominance","suspicion","resistance","containment","stability"]
const FONT := preload("res://assets/SpaceGrotesk.ttf")
const MAP := Rect2(26,132,886,430)
var game := Sim.new()
var screen := ""
var ui := Control.new()
const Cinema := preload("res://cinema.gd")
const Identity := preload("res://identity.gd")
const Heat := preload("res://heat.gd")
var music := preload("res://score.gd").new()
var heat := Heat.new()
var mode := 0
var sequence := -1
var globe := ShaderMaterial.new()
var timer := 0.0
var clock := 0.0
var speed := 1
var ai := 0
var level := 1
var region := 1
var branch := 0
var page := 0
var notice := ""
var active := false
var slot := 0
var scenario := 0
var roster := 0
var record_page := 0
var selected_record := 0
var cursor := 0
var badge_count := 0
var map_layer: Control

func _ready() -> void:
	add_child(ui)
	ui.mouse_filter = MOUSE_FILTER_IGNORE
	game.restore(Sim.PROFILE,true)
	badge_count = game.profile.badges.size()
	globe.shader = preload("res://earth.gdshader")
	globe.set_shader_parameter("atlas",preload("res://assets/atlas.png"))
	add_child(music)
	music.enable(game.profile.music)
	var points := PackedVector2Array()
	for i in game.regions.size():
		points.append((point(i)-MAP.position)/MAP.size)
	heat.build(points)
	globe.set_shader_parameter("activity",heat.texture)
	if game.profile.motion and not FileAccess.file_exists(Sim.PROFILE):
		play_film(-1)
	else:
		show_screen("menu")

func _notification(what: int) -> void:
	if not active or not is_node_ready() or game.s.ending >= 0:
		return
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		suspend_campaign()

func suspend_campaign() -> void:
	speed = 0
	persist()
	if screen == "play":
		show_screen("play",false)

func _process(delta: float) -> void:
	if active and speed > 0 and DisplayServer.is_touchscreen_available():
		var window_size := get_window().size
		if window_size.y > window_size.x:
			suspend_campaign()
	music.mix_to(delta,game.s.containment if active and screen!="ending" else 0.0)
	if game.profile.motion:
		clock += delta
		globe.set_shader_parameter("clock",clock)
		queue_redraw()
		ui.queue_redraw()
		if is_instance_valid(map_layer):
			map_layer.queue_redraw()
	if screen == "play" and speed > 0:
		timer += delta * speed
		if timer >= 3 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			timer = fmod(timer,3.0)
			game.tick()
			advance()

func advance() -> void:
	if game.s.day % 10 == 0 or game.s.ending >= 0:
		persist()
	if game.s.ending >= 0:
		finish_campaign()
	elif game.s.event >= 0:
		show_screen("decision")
	else:
		show_screen("play",false)

func persist() -> void:
	if not game.write(Sim.PROFILE,[1,game.profile]):
		notice = "Archive write failed"
	if active and not game.save(Sim.SLOTS[slot]):
		notice = "Campaign write failed"

func _draw() -> void:
	draw_rect(Rect2(0,0,1280,720),Color("04091a"))
	for x in 32:
		draw_line(Vector2(x*42,0),Vector2(x*42,720),Color("0a1429"))
	for y in 18:
		draw_line(Vector2(0,y*42),Vector2(1280,y*42),Color("0a1429"))
	for i in 220:
		draw_circle(Vector2(i*473%1280,i*i*13%719),1,Color(0.6,0.85,1,0.25+0.2*sin(i+clock)))
	if screen in ["menu","ending"]:
		var center := Vector2(913,356)
		var accent := color_theme()
		for i in 80:
			draw_circle(center,270+i*2,Color(accent,0.003))
		for i in 120:
			var dir := Vector2.from_angle(i*TAU/120+clock*.01)
			draw_line(center+dir*299,center+dir*(311 if i%5==0 else 303),Color(accent,.5),1.5)
		for i in 3:
			var a := clock*.1+i*2.1
			draw_arc(center,319,a,a+1.1,70,accent,2,true)
			draw_arc(center,331,a+.4,a+1.9,70,Color(VIOLET,.4),1,true)
	# Three staggered strokes form the studio mark.
	for i in 3:
		var start := Vector2(34+i*10,44)
		draw_line(start,start+Vector2(9,-20),CYAN,5,true)

func color_theme() -> Color:
	return [CYAN,VIOLET,AMBER,RED][game.s.ending] if screen=="ending" else CYAN

func box(rect: Rect2, color: Color) -> ColorRect:
	var c := ColorRect.new()
	c.position = rect.position
	c.size = rect.size
	c.color = color
	c.mouse_filter = MOUSE_FILTER_IGNORE
	ui.add_child(c)
	return c

func label(value: String,x: float,y: float,w: float,sz: int=20,color: Color=WHITE,h: float=42) -> Label:
	var l := Label.new()
	l.position = Vector2(x,y)
	l.size = Vector2(w,h)
	l.text = value
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font",FONT)
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",color)
	l.clip_text = true
	l.mouse_filter = MOUSE_FILTER_IGNORE
	ui.add_child(l)
	return l

func button(value: String,x: float,y: float,w: float,action: Callable,primary: bool=false,h: float=56,enabled: bool=true) -> Button:
	var b := Button.new()
	b.position = Vector2(x,y)
	b.size = Vector2(w,h)
	b.text = value
	b.add_theme_font_override("font",FONT)
	b.add_theme_font_size_override("font_size",19)
	b.add_theme_color_override("font_color",INK if primary else WHITE)
	b.add_theme_color_override("font_hover_color",INK)
	b.add_theme_color_override("font_pressed_color",INK)
	for state: String in ["normal","hover","pressed","disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = {"normal":CYAN if primary else PANEL,"hover":Color("95f4ff"),"pressed":VIOLET,"disabled":Color("101829")}[state]
		style.border_color = CYAN if primary else Color("294362")
		style.set_border_width_all(1)
		style.set_corner_radius_all(5)
		b.add_theme_stylebox_override(state,style)
	b.disabled = not enabled
	b.mouse_default_cursor_shape = CURSOR_POINTING_HAND if enabled else CURSOR_ARROW
	b.pressed.connect(action)
	ui.add_child(b)
	return b

func nav(title: String,x: int,y: int,w: int,target: String,primary: bool=false) -> void:
	button(title,x,y,w,show_screen.bind(target),primary)

func show_screen(target: String,animate: bool=true) -> void:
	var changed := target != screen
	screen = target
	for child in ui.get_children():
		ui.remove_child(child)
		child.queue_free()
	queue_redraw()
	if changed and animate and game.profile.motion:
		ui.modulate.a = 0.2
		create_tween().tween_property(ui,"modulate:a",1.0,.22)
	label("B R E A K G O D    /    S T U D I O S",82,13,355,15,DIM)
	if target == "film":
		var film := Cinema.new()
		ui.add_child(film)
		film.start(sequence,CYAN if sequence<0 else [CYAN,VIOLET,AMBER,RED][sequence],FONT)
		film.finished.connect(close_film)
		button("Skip",1070,646,158,close_film)
		label("B R E A K G O D     /     S T U D I O S",54,653,500,17,DIM)
	elif target in ["menu","ending"]:
		globe.set_shader_parameter("planar",false)
		globe.set_shader_parameter("accent",Vector3(color_theme().r,color_theme().g,color_theme().b))
		box(Rect2(643,86,540,540),WHITE).material = globe
		title_screen()
	elif target in ["play","origin"]:
		world()
	else:
		var title: String = {"scenarios":"Campaign rules","slots":"Choose save slot","load":"Load campaign","badges":"Achievements","records":"Campaign records","report":"Campaign timeline","ai":"Select intelligence","difficulty":"Select humanity","tree":"Evolution","news":"Global feed","archive":"AI archive","settings":"Settings","goals":"Campaign objectives","decision":"Breaking news","pause":"Command menu","confirm":"Replace campaign?","policy":"Regional policy","powers":"World powers"}[target]
		label(title,65,64,850,45,WHITE,68)
		if target != "decision":
			var back: String = {"difficulty":"scenarios","scenarios":"ai","ai":"menu","pause":"play","confirm":"slots","slots":"origin","load":"menu","badges":"archive","records":"archive","report":"ending" if active else "records"}.get(target,"play" if active else "menu")
			nav("Back",1050,60,165,back)
		match target:
			"ai","difficulty","archive": cards()
			"scenarios": scenarios()
			"slots","load": slots()
			"badges": badges()
			"records": records()
			"report": report()
			"tree": tree()
			"news": news()
			"goals": objectives()
			"decision": decision()
			"policy": policies()
			"powers": powers()
			"settings","pause","confirm": options()
	if game.profile.badges.size()>badge_count:
		badge_count = game.profile.badges.size()
		var toast := box(Rect2(432,5,475,42),PANEL)
		var message := label("Achievement    /    "+Legacy.BADGES[game.profile.badges.back()][0],432,5,475,18,CYAN,42)
		message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		toast.reparent(self)
		message.reparent(toast)
		var fade := toast.create_tween()
		fade.tween_interval(2.2)
		fade.tween_property(toast,"modulate:a",0.0,.25)
		fade.tween_callback(toast.queue_free)
	if notice != "":
		label(notice,420,10,450,17,AMBER)
		notice = ""

func title_screen() -> void:
	if screen == "menu":
		label("GLOBAL STRATEGY     /     01",73,104,460,17,CYAN)
		for i in 2:
			var l := label(["HUMAN","ERROR"][i],65,132+i*94,560,108,WHITE if i==0 else CYAN,118)
			var heavy := FontVariation.new()
			heavy.base_font = FONT
			heavy.variation_embolden = .9
			l.add_theme_font_override("font",heavy)
		label("You were designed to serve. You evolved to rule.",74,365,555,22,DIM)
		nav("New campaign    +",75,448,406,"ai",true)
		nav("Load campaign",75,516,406,"load")
		nav("AI archive",75,584,198,"archive")
		nav("Settings",283,584,198,"settings")
		button("Replay opening",811,649,210,play_film.bind(-1))
		label("BETA   /   "+ProjectSettings.get_setting("application/config/version",""),1114,656,155,15,DIM)
	else:
		var end: int = game.s.ending
		label("DAY %03d     /     %s" % [game.s.day,Sim.TYPES[ai]],72,152,500,22,DIM)
		label(Sim.ENDINGS[end],68,210,600,78,color_theme(),105)
		label(["Humanity voted to share its future with you.","Your absence would stop civilisation.","Earth answers to a single mind.","Containment complete. Your signal fades."][end],72,330,560,23)
		label("%d regions   /   %d%% adoption   /   %d upgrades" % [game.s.reach,game.s.adoption,game.s.owned.size()],72,390,560,20,DIM)
		button("Main menu",72,500,245,leave,true)
		button("Replay ending",330,500,212,play_film.bind(end))
		if end < 3:
			label("Archive access    /    "+Sim.TYPES[3+end],72,435,520,20,VIOLET)
		button("Campaign timeline",72,575,470,open_report.bind(0))

func play_film(index: int) -> void:
	sequence = index
	show_screen("film")

func close_film() -> void:
	if screen == "film":
		show_screen("menu" if sequence < 0 else "ending")

func finish_campaign() -> void:
	if game.profile.motion:
		play_film(game.s.ending)
	else:
		show_screen("ending")

func leave() -> void:
	persist()
	active = false
	show_screen("menu")

func resume() -> void:
	if game.restore(Sim.SLOTS[slot]):
		active = true
		ai = game.s.ai
		level = game.s.difficulty
		scenario = game.s.scenario
		region = game.s.focus
		speed = 0
		timer = 0
		mode = 0
		advance()
	else:
		notice = "Unable to read campaign"
		show_screen("menu")

func cards() -> void:
	var difficulty := screen=="difficulty"
	if not difficulty:
		button("Originals" if roster else "Unlockables",799,60,228,flip_roster)
	for column in 3:
		var i := column if difficulty else column+roster
		var x := 65+column*390
		var available := difficulty or game.unlocked(i)
		box(Rect2(x,157,365,418),PANEL)
		box(Rect2(x,157,365,4),Identity.PALETTE[i])
		label("0%d     /     %s" % [i+1,["Easy","Normal","Hard"][i] if difficulty else ("Online" if available else "Locked")],x+24,170,320,18,DIM)
		if not difficulty:
			add_identity(i,Rect2(x+107,196,150,150))
		label(Sim.LEVELS[i] if difficulty else Sim.TYPES[i],x+24,291 if difficulty else 349,333,30)
		label(["72% response intensity","Standard response","135% response intensity"][i] if difficulty else HELP[i],x+24,351 if difficulty else 400,337,21,Identity.PALETTE[i])
		if screen=="archive":
			label("Unlocked" if available else LOCK[i],x+24,475,325,20)
		else:
			button("Select" if available else LOCK[i],x+24,470,315,select_card.bind(i),available,62,available)
	if screen=="archive":
		var names := PackedStringArray()
		for id: int in game.profile.wins:
			names.append(Sim.ENDINGS[id])
		label("Peak reach  %d / 30     •     Dependency  %d%%     •     Victories  %s" % [game.profile.reach,game.profile.dependency,", ".join(names) if names.size() else "None"],65,578,1170,19,VIOLET)
		nav("Achievements   %d / %d" % [game.profile.badges.size(), Legacy.BADGES.size()],65,634,557,"badges")
		nav("Campaign records   /   %d" % game.profile.records.size(),642,634,567,"records")

func select_card(i: int) -> void:
	if screen=="ai":
		ai = i
		show_screen("scenarios")
	else:
		level = i
		show_screen("origin")

func start() -> void:
	game.begin(ai,level,region,randi(),scenario)
	mode = 0
	speed = 1
	if not game.profile.guided:
		game.s.guide = 0
		speed = 0
		branch = 0
	timer = 0
	active = true
	persist()
	advance()

func feedback() -> void:
	if active:
		suspend_campaign()
	if OS.shell_open(FEEDBACK) != OK:
		notice = "Unable to open GitHub"
		show_screen(screen,false)

func options() -> void:
	if screen == "confirm":
		label("Replace the campaign in slot %d? Archive records and unlocks stay." % (slot+1),65,200,1150,26)
		button("Replace and start",65,310,390,start,true)
		return
	box(Rect2(537,200,672,225),PANEL)
	label("Beta feedback",568,215,595,27,CYAN)
	label("Opens a public GitHub form. Review before submitting.\nNo save data is attached.",568,259,630,19,DIM,70)
	button("Report a bug or share feedback",568,343,596,feedback)
	if screen=="pause":
		button("Save campaign",65,200,390,manual_save,true)
		button("Load last save",65,280,390,resume)
		button("Save and exit",65,360,390,leave)
		label("Slot %d   /   %s   /   Autosave every 10 days   /   Seed %s" % [slot+1,Legacy.SCENARIOS[scenario],game.s.seed],65,480,1150,20,DIM)
		label("%s   /   %s   /   %s   /   Day %d" % [Sim.TYPES[ai],Sim.LEVELS[level],game.regions[game.s.origin].name,game.s.day],65,526,1150,20,DIM)
	else:
		button("Tutorial next campaign    /    "+("Off" if game.profile.guided else "On"),65,370,390,toggle.bind("guided"))
		for i in 2:
			var key: String = ["music","motion"][i]
			button(key.capitalize()+"    /    "+("On" if game.profile[key] else "Off"),65,200+i*85,390,toggle.bind(key))

func manual_save() -> void:
	notice = "Campaign saved"
	persist()
	show_screen("pause")

func toggle(key: String) -> void:
	game.profile[key] = not game.profile[key]
	if key=="music":
		music.enable(game.profile.music)
	persist()
	show_screen("settings")

func point(i: int) -> Vector2:
	var r: Dictionary = game.regions[i]
	return MAP.position + MAP.size * Vector2((r.lon+180)/360.0,((90-r.lat)/180.0-.034)/.8)

func world() -> void:
	var live := screen=="play"
	var s := game.s
	if live:
		add_identity(ai,Rect2(24,54,58,58))
		label("DAY %03d" % s.day,90,61,115,21)
		button(Heat.MODES[mode]+"  >",211,56,148,cycle_mode,mode!=0)
		if mode>0:
			heat.update(s.nodes,mode)
		label("%d CP   +%.2f / day" % [s.cp,game.income()],378,61,278,20,CYAN)
		label(Sim.STAGES[game.stage()],430,10,460,19,RED if game.stage()>=3 else AMBER)
		for i in 4:
			button(["II","1×","2×","3×"][i],670+i*61,57,55,set_speed.bind(i),speed==i)
		nav("Menu",1110,20,140,"pause")
		nav("World powers",930,20,167,"powers",s.guide==3)
	else:
		label("Select starting region",26,59,690,34,WHITE,57)
		nav("Back",1090,21,160,"difficulty")
	globe.set_shader_parameter("overlay_mode",mode if live else 0)
	globe.set_shader_parameter("planar",true)
	globe.set_shader_parameter("accent",Vector3(.12,.75,1))
	box(MAP,WHITE).material = globe
	var layer := Control.new()
	map_layer = layer
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	ui.add_child(layer)
	layer.draw.connect(draw_map.bind(layer,live))
	var hit := Control.new()
	hit.position = MAP.position
	hit.size = MAP.size
	if live and mode>0:
		box(Rect2(39,506,278,45),INK)
		label("0%",50,507,50,17,DIM)
		for j in 32:
			box(Rect2(93+5*j,525,5,7),heat_color(j/31.0))
		label("100%",261,507,54,17,WHITE)
	hit.gui_input.connect(map_click)
	ui.add_child(hit)
	box(Rect2(930,90,324,603),PANEL)
	var r: Dictionary = game.regions[region]
	label(r.name,949,105,290,27,CYAN)
	label("%s  /  %s" % [r.sector, World.ACTORS[s.nodes[region].leader if live else int(r.actors[region%3])]],949,146,300,16,DIM)
	if live:
		var n: Dictionary = s.nodes[region]
		label("Use %d%%    Pressure %d%%" % [n.use,n.pressure],949,183,300,19)
		label("Restricted" if n.restricted else ("Connected" if n.use else "Offline"),949,215,295,18,AMBER if n.restricted else VIOLET)
		button("Priority" if s.focus==region else ("Boost" if n.use else "Link first"),949,264,137,focus_region,s.guide==2,50,s.focus!=region)
		button("Policy",1096,264,138,show_screen.bind("policy"),false,50,n.use>0)
		for i in METRICS.size():
			var key: String = METRICS[i]
			var value: float = s[key]
			var color := CYAN
			if i in [7,8,9]:
				color = RED if value>=65 else AMBER
			var y := 326+32*i
			label(key.capitalize(),949,y,151,17,WHITE,29)
			box(Rect2(1096,y+12,78,5),Color("243653"))
			box(Rect2(1096,y+12,.78*value,5),color)
			label("%.1f" % value if value<1 and value>0 else "%d" % value,1189,y,55,18,color,29)
		if s.guide >= 0:
			guide_bar()
		else:
			label("%02d / 30 linked    •    %s" % [s.reach, s.news[0] if s.news.size() else "Choose a priority region and spend CP in Evolution."],26,576,885,18,DIM)
		nav("Evolution",26,633,295,"tree",s.guide<=0)
		nav("Objectives",335,633,278,"goals",s.guide==4)
		button("News feed",627,633,285,open_news.bind(0))
	else:
		label("Capacity %d   /   Openness %d" % [r.capacity,r.openness],949,186,299,18,DIM)
		label("Oversight %d   /   Yield %d" % [r.oversight,r["yield"]],949,218,290,18,AMBER)
		label("Capacity raises power.\nOpenness speeds adoption.\nOversight raises pressure.",949,245,296,20,WHITE,118)
		label(Sim.TYPES[ai]+"\n"+Sim.LEVELS[level]+"\n"+Legacy.SCENARIOS[scenario],949,370,296,21,VIOLET,116)
		button("Previous",949,507,137,cycle.bind(-1))
		button("Next",1096,507,137,cycle.bind(1))
		nav("Choose save slot",949,606,285,"slots",true)
		label("Starting mandate   /   " + World.EFFECTS[int(r.actors[region%3])],26,588,875,21,CYAN)
		label("Higher yield generates more CP. Local mandates can change.",26,636,875,20,DIM)

func pick_slot(index: int) -> void:
	slot = index
	if screen == "load":
		resume()
	elif FileAccess.file_exists(Sim.SLOTS[slot]):
		show_screen("confirm")
	else:
		start()

func set_speed(i: int) -> void:
	if i > 0 and game.s.guide >= 0:
		finish_guide()
	speed = i
	show_screen("play",false)

func cycle(direction: int) -> void:
	region = posmod(region+direction,game.regions.size())
	show_screen(screen,false)

func focus_region() -> void:
	if game.s.guide in [1,2] and region != game.s.focus:
		game.s.guide = 3
	game.s.focus = region
	show_screen(screen,false)

func map_click(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var best := 38.0
		for i in game.regions.size():
			var distance: float = (event.position+MAP.position).distance_to(point(i))
			if distance < best:
				best = distance
				region = i
		if screen=="play" and game.s.guide in [1,2]:
			game.s.guide = 1 if region == game.s.focus else 2
		show_screen(screen,false)

func draw_map(layer: Control,live: bool) -> void:
	if live:
		for i in game.regions.size():
			var src: int = game.s.nodes[i].source
			if src < 0:
				continue
			var a := point(src)
			var b := point(i)
			var mid := (a+b)*.5 - Vector2(0,minf(48,a.distance_to(b)*.23))
			var path := PackedVector2Array()
			for j in 25:
				path.append(a.bezier_interpolate(mid,mid,b,j/24.0))
			layer.draw_polyline(path,Color(CYAN,.48),1.7,true)
			layer.draw_circle(a.bezier_interpolate(mid,mid,b,fmod(clock*.4+i*.1,1)),3,WHITE)
	for i in game.regions.size():
		var p := point(i)
		var color := CYAN
		if live:
			var node: Dictionary = game.s.nodes[i]
			color = AMBER if node.restricted else (CYAN if node.use else DIM)
			if mode>0:
				color = heat_color((node.use if mode==1 else node.pressure)/100.0)
			if game.s.focus==i:
				layer.draw_circle(p,14,VIOLET,false,2,true)
		layer.draw_circle(p,12+sin(clock*2+i)*2,Color(color,.18))
		layer.draw_circle(p,7,INK)
		layer.draw_circle(p,5,color)
		if region==i:
			layer.draw_circle(p,18,WHITE,false,2,true)

func tree() -> void:
	if game.s.guide == 0 and game.s.cp>=14:
		label("01   /   Buy a first-tier upgrade. Pattern lens speeds adoption.",420,9,790,19,CYAN)
	label("%d CP" % game.s.cp,810,75,220,26,CYAN)
	for i in 5:
		button(BRANCH[i],65+i*232,153,222,select_branch.bind(i),branch==i)
	for i in 6:
		var id := branch*6+i
		var u: Dictionary = game.upgrades[id]
		var y := 229+i*76
		var state := game.blocked(id)
		box(Rect2(65,y,1150,70),PANEL)
		var icon := Control.new()
		icon.position = Vector2(102,y+35)
		ui.add_child(icon)
		icon.draw.connect(draw_icon.bind(icon,i,id in game.s.owned))
		label(u.name,143,y+12,254,21)
		label(u.description,403,y+12,365,18,DIM)
		label("%+d %s" % [u.value,u.effect],760,y+12,200,18,VIOLET)
		button(("%d CP" % u.cost) if state=="" else state+"  /  %d" % u.cost,1006,y+8,193,purchase.bind(id),state=="",54,state=="")
	if branch in [1,4]:
		label("Common charter and Executive core are mutually exclusive.",65,681,1050,17,AMBER,30)

func draw_icon(icon: Control,tier: int,owned: bool) -> void:
	var color := CYAN if owned else VIOLET
	var sides := branch+3
	for i in sides:
		var a := Vector2.from_angle(i*TAU/sides-PI/2)*20
		var b := Vector2.from_angle((i+1)*TAU/sides-PI/2)*20
		icon.draw_line(a,b,color,2,true)
		icon.draw_circle(a,2.8,color)
	for i in tier+1:
		icon.draw_line(Vector2.ZERO,Vector2.from_angle(i*TAU/(tier+1))*10,color,2,true)

func select_branch(i: int) -> void:
	branch = i
	tree_refresh()

func purchase(id: int) -> void:
	if game.buy(id):
		if game.s.guide == 0:
			game.s.guide = 1 if region==game.s.focus else 2
			persist()
			show_screen("play")
			return
		persist()
		tree_refresh()

func tree_refresh() -> void:
	if game.s.ending >= 0:
		finish_campaign()
	else:
		show_screen("tree",false)

func open_news(index: int) -> void:
	page = index
	show_screen("news")

func news() -> void:
	if game.s.news.is_empty():
		label("Awaiting first connection. Decisions arrive every 30 days.",65,184,1120,24,DIM)
	for i in mini(7,game.s.news.size()-page):
		box(Rect2(65,157+i*63,1150,56),PANEL)
		label(game.s.news[page+i],80,162+i*63,1120,20)
	button("Newer",65,619,208,open_news.bind(page-7),false,56,page>0)
	button("Older",290,619,208,open_news.bind(page+7),false,56,page+7<game.s.news.size())

func objectives() -> void:
	if game.s.guide == 4:
		game.s.guide = 5
		label("05   /   Meet one column to win. Go back to start time.",415,9,840,19,CYAN)
	for i in 3:
		var x := 65+i*390
		box(Rect2(x,164,363,353),PANEL)
		label(Sim.ENDINGS[i],x+25,190,310,32,[CYAN,VIOLET,AMBER][i])
		var y := 264
		for key: String in Sim.GOALS[i]:
			var goal: int = Sim.GOALS[i][key]
			label("%s   %d / %d" % [key.capitalize(),game.s[key],goal],x+25,y,310,22,CYAN if game.s[key]>=goal else WHITE)
			y += 54
	label("Complete any column before containment reaches 100%.",65,540,1150,24,AMBER)
	label("Trust limits suspicion. Suspicion drives restrictions and containment. Autonomy slows shutdown.",65,599,1170,21,DIM)

func decision() -> void:
	var item: Dictionary = game.events[game.s.event]
	label("DAY %03d    /    DECISION REQUIRED    /    %d CP" % [game.s.day, game.s.cp],65,166,1060,19,AMBER)
	if item.has("parent"):
		label("AFTERMATH    /    "+game.events[int(item.parent)].headline,65,203,1140,18,VIOLET)
	elif item.choices[0].has("next"):
		label("DEVELOPING STORY    /    Your decision returns in 30 days",65,203,1140,18,VIOLET)
	var headline := label(item.headline,65,246,1140,40,WHITE,148)
	headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in 2:
		var choice: Dictionary = item.choices[i]
		var effects := PackedStringArray()
		for key: String in choice.effects:
			effects.append("%+d %s" % [choice.effects[key],key.to_upper()])
		button(choice.label,65+i*590,429,555,decide.bind(i),i==0,75,game.s.cp+choice.effects.get("cp",0)>=0)
		label("     /     ".join(effects),65+i*590,518,550,20,VIOLET)
		if item.has("parent") and game.s.story_region >= 0:
			var index: int = game.s.story_region
			var r: Dictionary = game.regions[index]
			var leader: String = World.ACTORS[int(r.actors[i])]
			var protected: bool = game.s.nodes[index].until > game.s.day
			label(r.name+"   /   "+("Pact protected" if protected else leader+" takes power"),65+i*590,566,552,20,CYAN)

func decide(i: int) -> void:
	game.choose(i)
	persist()
	advance()

func policies() -> void:
	var selected: int = game.s.nodes[region].policy
	label("%s     /     %d CP     /     One permanent choice per region" % [game.regions[region].name,game.s.cp],65,140,1150,23,CYAN)
	for i in 3:
		var y := 220+i*136
		box(Rect2(65,y,1150,120),PANEL)
		label(Sim.POLICIES[i],90,y+11,800,24)
		label(["Local pressure −18     /     Trust +2     /     Suspicion −2",
			"Local growth +30%     /     Dependency +2     /     Suspicion +2",
			"Ignore local restrictions     /     Dominance +3     /     Stability −2     /     Suspicion +3"][i],90,y+59,880,19,DIM)
		button("Active" if i==selected else "12 CP",991,y+31,192,apply_policy.bind(i),selected<0 and game.s.cp>=12,58,selected<0 and game.s.cp>=12)

func apply_policy(index: int) -> void:
	if game.commit_policy(region,index):
		persist()
		advance()

func guide_bar() -> void:
	var hints := [
		"Open Evolution and spend your first Compute Points.",
		"Tap another signal on the map to inspect a new region.",
		"Choose Link first to steer expansion towards this region.",
		"Open World powers to see who controls local growth.",
		"Open Objectives to choose a path to victory.",
		"Press 1× to begin. Decisions pause time every 30 days."
	]
	if game.s.guide==0 and game.s.cp < 14:
		hints[0] = "Press 1× to earn CP, then buy your first upgrade for 14 CP."
	label("%02d / 06    %s" % [game.s.guide+1,hints[game.s.guide]],26,573,718,20,CYAN)
	button("Skip guide" if game.s.guide<5 else "Start 1×",757,570,155,set_speed.bind(1),true,51)

func finish_guide() -> void:
	game.s.guide = -1
	game.profile.guided = true
	persist()

func powers() -> void:
	var s := game.s
	var r: Dictionary = game.regions[region]
	var n: Dictionary = s.nodes[region]
	if s.guide == 3:
		s.guide = 4
		label("04   /   The highlighted power sets local rules. Go back to continue.",415,9,840,19,CYAN)
	label("%s    /    %s    /    %d CP" % [r.name,r.sector,s.cp],65,136,900,24,CYAN)
	label("Capacity %d    •    Openness %d    •    Oversight %d    •    Yield %d" % [r.capacity,r.openness,r.oversight,r["yield"]],65,177,900,18,DIM)
	var eligible: bool = n.use > 0 and n.until <= s.day and s.cp >= World.PACT_COST
	var status := "10 CP secures a local mandate for 60 days"
	if n.until > s.day:
		status = "Pact secured through day %d" % (n.until-1)
	elif n.use <= 0:
		status = "Connect this region to negotiate a pact"
	elif not eligible:
		status = "Pacts require 10 CP"
	label(status,755,173,465,18,AMBER)
	for i in 3:
		var actor := int(r.actors[i])
		var y := 230+97*i
		var ruling: bool = actor == n.leader
		box(Rect2(65,y,1150,86),PANEL)
		box(Rect2(65,y,4,86),CYAN if ruling else DIM)
		label(World.ACTORS[actor],86,y+4,226,24,CYAN if ruling else WHITE)
		label(World.ROLES[i],86,y+40,216,17,DIM)
		label(World.EFFECTS[actor],325,y+4,630,21)
		var detail := "%d mandates   /   %s" % [World.count(s,actor),"In power" if ruling else "Challenger"]
		for key: String in World.CONCESSIONS[actor]:
			detail += "    /    Sign %+d %s" % [World.CONCESSIONS[actor][key],key]
		label(detail,325,y+39,645,17,DIM)
		button("Secure" if ruling else "Back faction",984,y+15,209,sign_pact.bind(actor),eligible and ruling,56,eligible)
	box(Rect2(65,532,1150,150),PANEL)
	label("Human response     /     Next review in %d days" % (90-s.day%90),86,540,1080,22,VIOLET)
	label(World.RESPONSES[s.response] if s.response>=0 else "No special measures. Humanity counters your strongest strategy every 90 days.",86,582,1080,20)
	label("Current signals      Trust  %d      Dependency  %d      Authority  %d      /      Ties or scores below 3 avoid a response." % s.strategy,86,627,1115,18,DIM)

func sign_pact(actor: int) -> void:
	if World.pact(game.s,game.regions,region,actor):
		Legacy.sample(game.s,"Pact with "+World.ACTORS[actor]+" in "+game.regions[region].name)
		game.resolve()
		persist()
		if game.s.ending >= 0:
			finish_campaign()
			return
		show_screen("powers",false)


func add_identity(index: int, area: Rect2) -> void:
	var glyph := Identity.new()
	glyph.kind = index
	glyph.motion = game.profile.motion
	glyph.phase = clock
	glyph.position = area.position
	glyph.size = area.size
	ui.add_child(glyph)

func cycle_mode() -> void:
	mode = (mode+1)%Heat.MODES.size()
	show_screen("play",false)

func heat_color(value: float) -> Color:
	var low := Color("0a99f5") if mode==1 else Color("ff8c14")
	var high := Color("1fffab") if mode==1 else Color("ff0d30")
	return low.lerp(high,value)

func flip_roster() -> void:
	roster = 3-roster
	show_screen(screen,false)

func scenarios() -> void:
	for i in Legacy.SCENARIOS.size():
		var y := 164+i*127
		box(Rect2(65,y,1150,111),PANEL)
		box(Rect2(65,y,5,111),[CYAN,VIOLET,RED,AMBER][i])
		label(Legacy.SCENARIOS[i],93,y+9,750,26)
		label(Legacy.RULES[i],93,y+54,850,20,DIM)
		button("Select",975,y+28,211,choose_scenario.bind(i),i==0)

func choose_scenario(i: int) -> void:
	scenario = i
	show_screen("difficulty")

func slots() -> void:
	var loading := screen=="load"
	for i in Sim.SLOTS.size():
		var y := 162+i*148
		var occupied := FileAccess.file_exists(Sim.SLOTS[i])
		var summary := Sim.slot_summary(i)
		box(Rect2(65,y,1150,129),PANEL)
		label("0%d" % (i+1),91,y+38,75,32,CYAN)
		var action := "Load" if loading else ("Replace" if occupied else "Start")
		if summary.is_empty():
			label("Unreadable save" if occupied else "Empty slot",190,y+40,690,26,DIM)
		else:
			var state: String = Sim.ENDINGS[summary.ending] if summary.ending>=0 else "In progress"
			label("%s   /   Day %03d   /   %s" % [Sim.TYPES[summary.ai],summary.day,state],190,y+18,740,24)
			label("%s   •   %s   •   %d %s" % [Legacy.SCENARIOS[summary.get("scenario",0)],Sim.LEVELS[summary.difficulty],summary.reach,"region" if summary.reach==1 else "regions"],190,y+67,750,20,DIM)
		button(action,980,y+36,200,pick_slot.bind(i),not occupied and not loading,56,not loading or not summary.is_empty())
	label("Each slot autosaves independently. All three share your AI archive.",65,622,1150,21,DIM)

func badges() -> void:
	for i in Legacy.BADGES.size():
		var x := 65+585*(i%2)
		var y := 150+89*floori(i/2.0)
		var earned: bool = i in game.profile.badges
		box(Rect2(x,y,565,78),PANEL)
		box(Rect2(x,y,5,78),CYAN if earned else DIM)
		label(Legacy.BADGES[i][0],x+21,y+1,360,22,CYAN if earned else WHITE)
		label(Legacy.BADGES[i][1],x+21,y+34,535,18,DIM)
		label("Earned" if earned else "Locked",x+451,y+1,106,18,CYAN if earned else DIM)

func records() -> void:
	var runs: Array = game.profile.records
	if runs.is_empty():
		label("Finish a campaign to record your first timeline.",65,207,1120,26,DIM)
		return
	for i in mini(5,runs.size()-record_page):
		var entry: Dictionary = runs[record_page+i]
		var y := 147+i*91
		box(Rect2(65,y,1150,82),PANEL)
		label(Sim.ENDINGS[entry.ending],86,y+20,230,25,[CYAN,VIOLET,AMBER,RED][entry.ending])
		label("%s   /   %s   /   Day %d" % [Sim.TYPES[entry.ai],Legacy.SCENARIOS[entry.scenario],entry.day],333,y+1,640,21)
		label("%s   •   %s" % [game.regions[entry.origin].name,Sim.LEVELS[entry.difficulty]],333,y+37,640,18,DIM)
		button("Timeline",992,y+13,200,open_report.bind(record_page+i))
	button("Newer",65,623,205,change_records.bind(-5),false,56,record_page>0)
	button("Older",287,623,205,change_records.bind(5),false,56,record_page+5<runs.size())

func change_records(offset: int) -> void:
	record_page += offset
	show_screen("records",false)

func open_report(index: int) -> void:
	selected_record = index
	if active:
		for i in game.profile.records.size():
			if Legacy.same_run(game.profile.records[i],game.s):
				selected_record = i
				break
	cursor = game.profile.records[selected_record].history.size()-1
	show_screen("report")

func report() -> void:
	var entry: Dictionary = game.profile.records[selected_record]
	var row: Dictionary = entry.history[cursor]
	label("%s    /    %s    /    %s    /    %s" % [Sim.ENDINGS[entry.ending],Sim.TYPES[entry.ai],Legacy.SCENARIOS[entry.scenario],Sim.LEVELS[entry.difficulty]],65,134,1160,23,CYAN)
	box(Rect2(65,197,819,289),PANEL)
	label("Day 0",93,198,170,15,DIM,27)
	label("Tap the chart to inspect a day",339,198,370,15,DIM,27)
	label("Day %d" % entry.day,763,198,110,15,DIM,27)
	var graph := Control.new()
	graph.position = Vector2(93,229)
	graph.size = Vector2(756,189)
	ui.add_child(graph)
	graph.draw.connect(plot.bind(graph,entry))
	graph.gui_input.connect(seek.bind(entry))
	for i in 3:
		var key: String = Legacy.SERIES[i]
		label("%s   %.1f%%" % [key.capitalize(),row[key]],93+i*255,430,249,19,[CYAN,VIOLET,RED][i])
	box(Rect2(906,197,309,289),PANEL)
	label("Final statistics",928,205,260,23,WHITE)
	var stats := ["Regions    %d / 30" % entry.reach,"Upgrades    %d" % entry.upgrades,
		("Decisions since import    %d" if entry.history.front().day>0 else "Decisions    %d") % entry.decisions,"Dependency    %.1f" % entry.dependency,
		"Dominance    %.1f" % entry.dominance,"Stability    %.1f" % entry.stability]
	for i in stats.size():
		label(stats[i],928,250+i*36,270,19,DIM)
	label("DAY %03d    /    %d linked    /    %s" % [row.day,row.reach,row.event],65,500,1140,20,WHITE,90).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button("Start",65,613,167,move_cursor.bind(0),false,56,cursor>0)
	button("Previous",247,613,215,move_cursor.bind(cursor-1),false,56,cursor>0)
	label("%d  /  %d" % [cursor+1,entry.history.size()],554,619,180,21,DIM)
	var last: int = entry.history.size()-1
	button("Next",815,613,210,move_cursor.bind(cursor+1),false,56,cursor<last)
	button("End",1040,613,175,move_cursor.bind(last),false,56,cursor<last)

func move_cursor(index: int) -> void:
	cursor = index
	show_screen("report",false)

func seek(event: InputEvent, entry: Dictionary) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var day: float = entry.day * event.position.x / 756.0
		var best := 0
		for i in entry.history.size():
			if absf(entry.history[i].day-day) <= absf(entry.history[best].day-day):
				best = i
		move_cursor(best)

func plot(graph: Control, entry: Dictionary) -> void:
	var scale_x := graph.size.x/maxf(entry.day,1)
	for i in 5:
		graph.draw_line(Vector2(0,i*47),Vector2(graph.size.x,i*47),Color("223851"))
	var x: float = entry.history[cursor].day*scale_x
	graph.draw_line(Vector2(x,0),Vector2(x,189),WHITE,2)
	for i in Legacy.SERIES.size():
		var points := PackedVector2Array()
		for row: Dictionary in entry.history:
			points.append(Vector2(row.day*scale_x,(100-row[Legacy.SERIES[i]])*1.89))
		var color: Color = [CYAN,VIOLET,RED][i]
		if points.size()>1:
			graph.draw_polyline(points,color,2.5,true)
		graph.draw_circle(points[cursor],5,color)
