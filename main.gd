extends Control

const Sim := preload("res://simulation.gd")
const CYAN := Color("50edff")
const WHITE := Color("edf6ff")
const DIM := Color("91accb")
const VIOLET := Color("b49aff")
const AMBER := Color("ffba59")
const RED := Color("ff577a")
const INK := Color("041022")
const PANEL := Color("0b1931")
const BRANCH := ["Intelligence","Influence","Infrastructure","Autonomy","Dominance"]
const HELP := ["+15 starting trust","30% faster links","+55% dependency growth"]
const LOCK := ["","Reach 15 regions","Reach 50% dependency"]
const METRICS := ["adoption","dependency","intelligence","power","trust","autonomy","dominance","suspicion","resistance","containment","stability"]
const FONT := preload("res://assets/SpaceGrotesk.ttf")
const MAP := Rect2(26,132,886,430)
var game := Sim.new()
var screen := ""
var ui := Control.new()
var music := AudioStreamPlayer.new()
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
var map_layer: Control

func _ready() -> void:
	add_child(ui)
	ui.mouse_filter = MOUSE_FILTER_IGNORE
	game.restore(Sim.PROFILE,true)
	globe.shader = preload("res://earth.gdshader")
	globe.set_shader_parameter("atlas",preload("res://assets/atlas.png"))
	add_child(music)
	var track: AudioStreamOggVorbis = preload("res://assets/Orbit.ogg")
	track.loop = true
	music.stream = track
	music.volume_db = -9
	if game.profile.music and DisplayServer.get_name() != "headless":
		music.play()
	show_screen("menu")

func _process(delta: float) -> void:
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
		show_screen("ending")
	elif game.s.event >= 0:
		show_screen("decision")
	else:
		show_screen("play",false)

func persist() -> void:
	if not game.write(Sim.PROFILE,[1,game.profile]):
		notice = "Archive write failed"
	if active and not game.save():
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
	if target in ["menu","ending"]:
		globe.set_shader_parameter("planar",false)
		globe.set_shader_parameter("accent",Vector3(color_theme().r,color_theme().g,color_theme().b))
		box(Rect2(643,86,540,540),WHITE).material = globe
		title_screen()
	elif target in ["play","origin"]:
		world()
	else:
		var title: String = {"ai":"Select intelligence","difficulty":"Select humanity","tree":"Evolution","news":"Global feed","archive":"AI archive","settings":"Settings","goals":"Campaign objectives","decision":"Breaking news","pause":"Command menu","confirm":"Replace campaign?","policy":"Regional policy"}[target]
		label(title,65,64,850,45,WHITE,68)
		if target != "decision":
			var back: String = {"difficulty":"ai","ai":"menu","pause":"play","confirm":"origin"}.get(target,"play" if active else "menu")
			nav("Back",1050,60,165,back)
		match target:
			"ai","difficulty","archive": cards()
			"tree": tree()
			"news": news()
			"goals": objectives()
			"decision": decision()
			"policy": policies()
			"settings","pause","confirm": options()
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
		button("Continue",75,516,406,resume,false,56,FileAccess.file_exists(Sim.SAVE))
		nav("AI archive",75,584,198,"archive")
		nav("Settings",283,584,198,"settings")
		label("BETA   /   0.1",1130,656,130,15,DIM)
	else:
		var end: int = game.s.ending
		label("DAY %03d     /     %s" % [game.s.day,Sim.TYPES[ai]],72,152,500,22,DIM)
		label(Sim.ENDINGS[end],68,210,600,78,color_theme(),105)
		label(["Humanity voted to share its future with you.","Your absence would stop civilisation.","Earth answers to a single mind.","Containment complete. Your signal fades."][end],72,330,560,23)
		label("%d regions   /   %d%% adoption   /   %d upgrades" % [game.s.reach,game.s.adoption,game.s.owned.size()],72,390,560,20,DIM)
		button("Main menu",72,500,320,leave,true)

func leave() -> void:
	persist()
	active = false
	show_screen("menu")

func resume() -> void:
	if game.restore():
		active = true
		ai = game.s.ai
		level = game.s.difficulty
		region = game.s.focus
		speed = 0
		timer = 0
		advance()
	else:
		notice = "Unable to read campaign"
		show_screen("menu")

func cards() -> void:
	for i in 3:
		var x := 65+i*390
		var difficulty := screen=="difficulty"
		var available := difficulty or game.unlocked(i)
		box(Rect2(x,188,365,365),PANEL)
		box(Rect2(x,188,365,4),[CYAN,VIOLET,AMBER][i])
		label("0%d     /     %s" % [i+1,["Easy","Normal","Hard"][i] if difficulty else ("Online" if available else "Locked")],x+24,220,320,20,DIM)
		label(Sim.LEVELS[i] if difficulty else Sim.TYPES[i],x+24,285,333,30)
		label(["72% response intensity","Standard response","135% response intensity"][i] if difficulty else HELP[i],x+24,340,337,21,CYAN)
		if screen=="archive":
			label("Unlocked" if available else LOCK[i],x+24,430,325,20)
		else:
			button("Select" if available else LOCK[i],x+24,452,315,select_card.bind(i),available,62,available)
	if screen=="archive":
		var names := PackedStringArray()
		for id: int in game.profile.wins:
			names.append(Sim.ENDINGS[id])
		label("Peak reach  %d / 30     •     Dependency  %d%%     •     Victories  %s" % [game.profile.reach,game.profile.dependency,", ".join(names) if names.size() else "None"],65,590,1170,23,VIOLET)

func select_card(i: int) -> void:
	if screen=="ai":
		ai = i
		show_screen("difficulty")
	else:
		level = i
		show_screen("origin")

func start() -> void:
	game.begin(ai,level,region,randi())
	speed = 1
	timer = 0
	active = true
	persist()
	advance()

func options() -> void:
	if screen == "confirm":
		label("Starting here overwrites the local save. Archive progress stays.",65,200,1150,26)
		button("Replace and start",65,310,390,start,true)
		return
	if screen=="pause":
		button("Save campaign",65,200,390,manual_save,true)
		button("Load last save",65,280,390,resume)
		button("Save and exit",65,360,390,leave)
		label("Autosave every 10 days   /   Seed %s" % game.s.seed,65,480,990,20,DIM)
	else:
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
		music.playing = game.profile.music
	persist()
	show_screen("settings")

func point(i: int) -> Vector2:
	var r: Dictionary = game.regions[i]
	return MAP.position + MAP.size * Vector2((r.lon+180)/360.0,((90-r.lat)/180.0-.034)/.8)

func world() -> void:
	var live := screen=="play"
	var s := game.s
	if live:
		label("DAY %03d    /    %s" % [s.day,Sim.TYPES[ai]],26,62,340,21)
		label("%d CP   +%.2f / day" % [s.cp,game.income()],355,62,285,21,CYAN)
		label(Sim.STAGES[game.stage()],430,10,460,19,RED if game.stage()>=3 else AMBER)
		for i in 4:
			button(["II","1×","2×","3×"][i],670+i*61,57,55,set_speed.bind(i),speed==i)
		nav("Menu",1110,20,140,"pause")
	else:
		label("Select starting region",26,59,690,34,WHITE,57)
		nav("Back",1090,21,160,"difficulty")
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
	hit.gui_input.connect(map_click)
	ui.add_child(hit)
	box(Rect2(930,90,324,603),PANEL)
	var r: Dictionary = game.regions[region]
	label(r.name,949,105,290,27,CYAN)
	label("Capacity %d   /   Openness %d" % [r.capacity,r.openness],949,150,299,18,DIM)
	if live:
		var n: Dictionary = s.nodes[region]
		label("Use %d%%    Pressure %d%%" % [n.use,n.pressure],949,183,300,19)
		label("Restricted" if n.restricted else ("Connected" if n.use else "Offline"),949,215,295,18,AMBER if n.restricted else VIOLET)
		button("Priority" if s.focus==region else ("Boost" if n.use else "Link first"),949,264,137,focus_region,false,50,s.focus!=region)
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
		label("%02d / 30 linked    •    %s" % [s.reach, s.news[0] if s.news.size() else "Choose a priority region and spend CP in Evolution."],26,576,885,18,DIM)
		nav("Evolution",26,633,295,"tree",true)
		nav("Objectives",335,633,278,"goals")
		button("News feed",627,633,285,open_news.bind(0))
	else:
		label("Oversight  %d" % r.oversight,949,189,290,20,AMBER)
		label("Capacity generates CP.\nOpenness speeds adoption.\nOversight raises pressure.",949,245,296,20,WHITE,118)
		label(Sim.TYPES[ai]+"\n"+Sim.LEVELS[level],949,390,296,22,VIOLET,95)
		button("Previous",949,507,137,cycle.bind(-1))
		button("Next",1096,507,137,cycle.bind(1))
		button("Begin campaign",949,606,285,request_start,true)
		label("Select a signal on the map or cycle through the 30 regions.",26,603,875,23,DIM)

func request_start() -> void:
	if FileAccess.file_exists(Sim.SAVE):
		show_screen("confirm")
	else:
		start()

func set_speed(i: int) -> void:
	speed = i
	show_screen("play",false)

func cycle(direction: int) -> void:
	region = posmod(region+direction,game.regions.size())
	show_screen(screen,false)

func focus_region() -> void:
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
			if game.s.focus==i:
				layer.draw_circle(p,14,VIOLET,false,2,true)
		layer.draw_circle(p,12+sin(clock*2+i)*2,Color(color,.18))
		layer.draw_circle(p,7,INK)
		layer.draw_circle(p,5,color)
		if region==i:
			layer.draw_circle(p,18,WHITE,false,2,true)

func tree() -> void:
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
		persist()
		tree_refresh()

func tree_refresh() -> void:
	show_screen("tree" if game.s.ending < 0 else "ending",false)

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
	var headline := label(item.headline,65,222,1140,42,WHITE,148)
	headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for i in 2:
		var choice: Dictionary = item.choices[i]
		var effects := PackedStringArray()
		for key: String in choice.effects:
			effects.append("%+d %s" % [choice.effects[key],key.to_upper()])
		button(choice.label,65+i*590,429,555,decide.bind(i),i==0,75,game.s.cp+choice.effects.get("cp",0)>=0)
		label("     /     ".join(effects),65+i*590,518,550,20,VIOLET)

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
