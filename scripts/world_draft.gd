extends Control
## Geographic preview only: players choose a color, not a spawn location.
const Geography=preload("res://scripts/geography.gd")
const WORLD=Geography.EARTH_SIZE
var slots: Array=[]
var colors: Array=[Color("4c9bdf"),Color("db6654"),Color("d8b652"),Color("73b871"),Color("ab81cf"),Color("55c5c1")]
var polygons: Array=[]
var lakes: Array=[]
var font:=ThemeDB.fallback_font

func _ready() -> void:
	var data:=Geography.generate("earth",WORLD,0,7319,[])
	for source in data.polygons:
		var polygon:=PackedVector2Array()
		for point in source: polygon.append(point/WORLD)
		polygons.append(polygon)
	for lake in data.lakes: lakes.append({"center":lake.center/WORLD,"radius":lake.radius/WORLD})
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	tooltip_text="Mapa da Terra. As posições iniciais são sorteadas somente ao começar."

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("163c4c"))
	for i in range(1,12): draw_line(Vector2(size.x*i/12,0),Vector2(size.x*i/12,size.y),Color(1,1,1,.055))
	for i in range(1,6): draw_line(Vector2(0,size.y*i/6),Vector2(size.x,size.y*i/6),Color(1,1,1,.055))
	for source in polygons:
		var shape:=PackedVector2Array()
		for point in source: shape.append(point*size)
		draw_colored_polygon(shape,Color("718259"))
		shape.append(shape[0])
		draw_polyline(shape,Color("bdc299"),1,true)
	for lake in lakes:
		var points:=PackedVector2Array()
		for i in range(16): points.append((lake.center+Vector2.from_angle(i*TAU/16)*lake.radius)*size)
		draw_colored_polygon(points,Color("163c4c"))
	var names: Array=["AMÉRICA DO NORTE","AMÉRICA DO SUL","ÁFRICA","EUROPA","ÁSIA","OCEANIA"]
	var centers: Array=[Vector2(.22,.28),Vector2(.34,.65),Vector2(.55,.56),Vector2(.53,.24),Vector2(.73,.30),Vector2(.88,.73)]
	for i in range(names.size()):
		var text: String=names[i]
		var width:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x
		draw_string(font,centers[i]*size-Vector2(width/2,0),text,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("f2e4bd"))
	draw_rect(Rect2(Vector2.ZERO,size).grow(-1),Color("a18b5a"),false,2)
