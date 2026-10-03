extends RefCounted
const CONTINENTS := ["América do Norte", "Ásia", "África", "América do Sul", "Oceania", "Europa"]
const STARTS := [Vector2(.20,.25),Vector2(.80,.29),Vector2(.50,.49),Vector2(.29,.60),Vector2(.85,.75),Vector2(.51,.22)]
const EARTH_SIZE := Vector2(38400,19200)
const START_MARGIN := 680.0
const START_DISTANCE := 4800.0

static func coast_distance(data: Dictionary, point: Vector2) -> float:
	var nearest := INF
	for polygon in data.polygons:
		for i in range(polygon.size()):
			nearest=minf(nearest,point.distance_to(Geometry2D.get_closest_point_to_segment(point,polygon[i],polygon[(i+1)%polygon.size()])))
	for lake in data.lakes:
		nearest=minf(nearest,point.distance_to(lake.center)-maxf(lake.radius.x,lake.radius.y))
	return nearest

static func safe_land(data: Dictionary,point: Vector2,margin: float) -> bool:
	return not water(data,point,0) and coast_distance(data,point)>=margin

static func random_starts(data: Dictionary,size: Vector2,count: int,rng: RandomNumberGenerator) -> Array:
	if count==0: return []
	# Continuous coordinates, chosen by the host. Every participant has the same safety constraints.
	var candidates: Array[Vector2]=[]
	for attempt in range(3500):
		var point:=Vector2(rng.randf_range(START_MARGIN,size.x-START_MARGIN),rng.randf_range(START_MARGIN,size.y*.82))
		if safe_land(data,point,START_MARGIN): candidates.append(point)
	for trial in range(40):
		var picked: Array=[]
		for side in range(count):
			var available:=candidates.filter(func(p): return picked.all(func(b): return p.distance_to(Vector2(b[0],b[1]))>=START_DISTANCE))
			if available.is_empty(): break
			var point: Vector2=available[rng.randi_range(0,available.size()-1)]
			if side>0:
				var best_distance:=-1.0
				for candidate in available:
					var nearest:=INF
					for other in picked: nearest=minf(nearest,candidate.distance_squared_to(Vector2(other[0],other[1])))
					if nearest>best_distance: best_distance=nearest; point=candidate
			picked.append([point.x,point.y])
		if picked.size()==count: return picked
	push_error("Earth generation has insufficient safe, separated starts (%d candidates)"%candidates.size())
	return []
## Deterministic terrain shared by movement, construction, rendering and network.

static func generate(kind: String, size: Vector2, count: int, seed_value: int, bases: Array) -> Dictionary:
	var data: Dictionary={"kind":kind,"land":[],"lakes":[],"polygons":[]}
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value
	if kind=="islands":
		bases.clear()
		for i in range(count):
			var angle:=PI+i*TAU/count
			var center:=size*.5+Vector2(cos(angle)*size.x*.32,sin(angle)*size.y*.32)
			bases.append([center.x,center.y])
			data.land.append({"center":center,"radius":Vector2.ONE*minf(size.x*.13,size.y*.18)})
		data.land.append({"center":size*.5,"radius":Vector2.ONE*minf(size.x,size.y)*.10})
	elif kind=="continents":
		data.land=[{"center":size*Vector2(.24,.5),"radius":size*Vector2(.20,.42)},{"center":size*Vector2(.76,.5),"radius":size*Vector2(.20,.42)}]
		bases.clear()
		for i in range(count):
			var center:=Vector2(size.x*(.24 if i%2==0 else .76),size.y*(.25+.5*(i/2+.5)/ceili(count/2.0)))
			bases.append([center.x,center.y])
	elif kind=="earth":
		var source: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/earth_land.json"))
		for shape in source.polygons:
			var polygon:=PackedVector2Array()
			for point in shape: polygon.append(Vector2(point[0],point[1])*size)
			data.polygons.append(polygon)
		# Additional explorable islands keep ocean routes useful without changing the main continents.
		for center in [Vector2(.36,.38),Vector2(.39,.49),Vector2(.28,.58),Vector2(.59,.66),Vector2(.66,.65),Vector2(.86,.57),Vector2(.90,.63)]:
			if not water(data,center*size,0): continue
			var island:=PackedVector2Array()
			for i in range(18):
				var angle:=i*TAU/18
				island.append(center*size+Vector2(cos(angle)*rng.randf_range(260,420),sin(angle)*rng.randf_range(240,380)))
			data.polygons.append(island)
		for point in [Vector2(.27,.26),Vector2(.28,.25),Vector2(.30,.22),Vector2(.40,.43),Vector2(.56,.51),Vector2(.59,.59),Vector2(.66,.20)]:
			var center: Vector2=point*size
			if safe_land(data,center,200): data.lakes.append({"center":center,"radius":Vector2(140,100)})
		bases.clear()
		data.size=size
		data.polygon_bins={}
		for index in range(data.polygons.size()):
			var polygon: PackedVector2Array=data.polygons[index]
			var bounds:=Rect2(polygon[0],Vector2.ZERO)
			for point in polygon: bounds=bounds.expand(point)
			var begin:=Vector2i(bounds.position/size*Vector2(32,16))
			var end:=Vector2i(bounds.end/size*Vector2(32,16))
			for y in range(begin.y,end.y+1):
				for x in range(begin.x,end.x+1):
					var key:=Vector2i(x,y)
					if not data.polygon_bins.has(key): data.polygon_bins[key]=[]
					data.polygon_bins[key].append(index)
		bases.append_array(random_starts(data,size,count,rng))
	elif kind=="lakes":
		for i in range(14):
			var center:=Vector2(rng.randf_range(.12,.88),rng.randf_range(.20,.88))*size
			var radius:=Vector2(rng.randf_range(160,320),rng.randf_range(140,260))*size.x/4800.0
			if bases.any(func(b): return center.distance_to(Vector2(b[0],b[1]))<radius.length()+560): continue
			data.lakes.append({"center":center,"radius":radius})
	return data

static func water(data: Dictionary, point: Vector2, shore: float) -> bool:
	for lake in data.get("lakes",[]):
		if ((point-lake.center)/lake.radius).length_squared()<1: return true
	if data.get("kind","coast") in ["coast","lakes"]:
		if point.y<shore: return true
		for lake in data.get("lakes",[]):
			if ((point-lake.center)/lake.radius).length_squared()<1: return true
		return false
	for shape in data.get("land",[]):
		if ((point-shape.center)/shape.radius).length_squared()<1: return false
	var polygons: Array=data.get("polygons",[])
	if data.has("polygon_bins"):
		var key:=Vector2i(point/data.size*Vector2(32,16))
		for index in data.polygon_bins.get(key,[]):
			if Geometry2D.is_point_in_polygon(point,polygons[index]): return false
		return true
	for polygon in polygons:
		if Geometry2D.is_point_in_polygon(point,polygon): return false
	return true
