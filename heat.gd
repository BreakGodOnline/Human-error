extends RefCounted

const MODES := ["Network","Adoption","Pressure"]
const SIZE := Vector2i(224,108)
var image := Image.create_empty(SIZE.x,SIZE.y,false,Image.FORMAT_R8)
var texture := ImageTexture.create_from_image(image)
var samples: Array[PackedVector3Array] = []

# Cache local footprints. Only nearby pixels change when a region's reading changes.
func build(points: PackedVector2Array) -> void:
	for uv in points:
		var center := uv*Vector2(SIZE)
		var footprint := PackedVector3Array()
		for y in range(maxi(0,int(center.y)-16),mini(SIZE.y,int(center.y)+17)):
			for x in range(maxi(0,int(center.x)-16),mini(SIZE.x,int(center.x)+17)):
				var d := center.distance_to(Vector2(x+.5,y+.5))
				if d < 16:
					footprint.append(Vector3(x,y,1-smoothstep(2,16,d)))
		samples.append(footprint)

func update(nodes: Array, mode: int) -> void:
	image.fill(Color.BLACK)
	for i in nodes.size():
		var value: float = nodes[i].use if mode==1 else nodes[i].pressure
		if value <= 0:
			continue
		for sample_point in samples[i]:
			var x := int(sample_point.x)
			var y := int(sample_point.y)
			var weight := sample_point.z*value*.01
			if image.get_pixel(x,y).r < weight:
				image.set_pixel(x,y,Color(weight,0,0))
	texture.update(image)

# This texture partitions land by the nearest regional signal, not national borders.
var cells := Image.create_empty(448,216,false,Image.FORMAT_R8)
var borders := ImageTexture.create_from_image(cells)
var palette := Image.create_empty(30,1,false,Image.FORMAT_RGBA8)
var states := ImageTexture.create_from_image(palette)

func partition(points: PackedVector2Array) -> void:
	var positions := PackedVector2Array()
	for p in points:
		positions.append(p*Vector2(cells.get_size()))
	for y in cells.get_height():
		for x in cells.get_width():
			var nearest := INF
			var owner := 0
			var pos := Vector2(x+.5,y+.5)
			for i in positions.size():
				var distance := pos.distance_squared_to(positions[i])
				if distance<nearest:
					owner = i
					nearest = distance
			cells.set_pixel(x,y,Color(owner/255.0,0,0))
	borders.update(cells)

func update_states(s: Dictionary) -> void:
	for i in s.nodes.size():
		var n: Dictionary = s.nodes[i]
		var state := Color("284467")
		if n.use>0:
			state = Color("3cdafd").lerp(Color("fa6232"),n.pressure*.01)
		if i in s.orders:
			state = Color("ffb72b")
		if n.closed>s.day or n.ban>s.day:
			state = Color("ff224f")
			state.a = .25
		palette.set_pixel(i,0,state)
	states.update(palette)
