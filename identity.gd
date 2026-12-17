extends Control

const PALETTE := [Color("50edff"),Color("b49aff"),Color("ffba59"),Color("65ffba"),Color("7eb5ff"),Color("ff6588"),Color("73ffc2"),Color("ff784b"),Color("b6ecff"),Color("fa85ff")]
var traits: Array = []
var kind := 0
var phase := 0.0
var motion := true

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process(motion)

func _process(delta: float) -> void:
	phase += delta
	queue_redraw()

func _draw() -> void:
	var tint: Color = PALETTE[kind]
	var radius := minf(size.x,size.y)*.46
	draw_set_transform(size*.5,0,Vector2.ONE*radius/80)
	for i in 14:
		draw_circle(Vector2.ZERO,80-i*5,Color(tint,.016))
	for i in 36:
		var dir := Vector2.from_angle(TAU*i/36+phase*.09)
		draw_line(dir*74,dir*(80 if i%3==0 else 76),Color(tint,.48),1.5,true)
	match kind:
		0:
			# A breathing iris of interwoven petals.
			for i in 16:
				var path := PackedVector2Array()
				for j in 97:
					var angle := TAU*j/96
					var r := 43 + 18*sin(5*angle+phase*.75+i*.19)+5*cos(phase*2)
					path.append(Vector2.from_angle(angle+i*.012)*r)
				draw_polyline(path,Color(tint,.18+i*.028),1.3,true)
		1:
			# Two nested, counter-rotating wireframe cubes.
			for ring in 2:
				var verts := PackedVector2Array()
				var tilt := Basis(Vector3.UP,phase*(1 if ring==0 else -1)+.5)*Basis(Vector3.RIGHT,.62)
				for i in 8:
					var p := tilt*Vector3(1 if i&1 else -1,1 if i&2 else -1,1 if i&4 else -1)
					verts.append(Vector2(p.x,p.y)*(36-ring*17)/(1.0+p.z*.12))
				for i in 8:
					draw_circle(verts[i],2.6,Color.WHITE)
					for mask: int in [1,2,4]:
						if i&mask:
							draw_line(verts[i],verts[i^mask],tint,1.8,true)
		2:
			# Offset coin rings orbit a shared clearing point.
			for i in 9:
				var path := PackedVector2Array()
				var angle := i*PI/9+phase*.27
				for j in 65:
					var a := TAU*j/64
					path.append(Vector2(cos(a)*63,sin(a)*(19+7*sin(phase+i))).rotated(angle))
				draw_polyline(path,Color(tint,.78),1.6,true)
				draw_circle(path[int(phase*14+i*7)%64],3,Color.WHITE)
		3:
			for i in 6:
				var center := Vector2.from_angle(i*TAU/6 + phase*.24)*29
				draw_circle(center,30+4*sin(phase*2),Color(tint,.7),false,2,true)
				draw_circle(center,3,Color.WHITE)
		4:
			for i in 7:
				var angle := phase*.32 + i*(.12+.13*sin(phase))
				var path := PackedVector2Array()
				for j in 5:
					path.append(Vector2.from_angle(angle+j*PI/2)*(64-i*7))
				draw_polyline(path,tint,1.6,true)
		5:
			for i in 12:
				var angle := i*TAU/12+phase*.2
				var tip := Vector2.from_angle(angle)*(58+8*cos(phase*2+i*PI))
				for side in [-1,1]:
					draw_line(Vector2.from_angle(angle+side*.24)*24,tip,tint,2,true)
				draw_circle(tip,2.8,Color.WHITE)
		6,7,8,9:
			for i in 12:
				var path := PackedVector2Array()
				for j in 121:
					var a := TAU*j/120
					var r := 42+17*cos((kind-3)*a+phase+i*.16)
					path.append(Vector2.from_angle(a+i*.17)*r)
				draw_polyline(path,Color(tint,.55),1.6,true)
	if not traits.is_empty():
		for i in 4:
			var a := i*PI*.5+phase*.2
			draw_arc(Vector2.ZERO,69,a,a+.01+traits[i]*.015,36,PALETTE[6+i],4,true)
	draw_circle(Vector2.ZERO,9+sin(phase*3),Color(tint,.48))
	draw_circle(Vector2.ZERO,5,Color.WHITE)
