extends Control
## Geographic preview only: players choose a color, not a spawn location.
const Geography=preload("res://scripts/geography.gd")
const WORLD=Geography.EARTH_SIZE
var slots: Array=[]
## Mapa clássico gerado (terra, lagos, bases e tamanho). Vazio = desenha a Terra.
var custom: Dictionary={}
var colors: Array=[Color("4c9bdf"),Color("db6654"),Color("d8b652"),Color("73b871"),Color("ab81cf"),Color("55c5c1"),Color("e38f4f"),Color("d874ae")]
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

func ellipse(center: Vector2,radius: Vector2) -> PackedVector2Array:
	var points:=PackedVector2Array()
	for i in range(32): points.append(center+Vector2(cos(i*TAU/32),sin(i*TAU/32))*radius)
	return points

## Mapas clássicos: terra e água do gerador, na proporção 4:3, com a posição de cada participante.
func draw_custom() -> void:
	var sea:=Color("163c4c")
	var land:=Color("718259")
	var extent: Vector2=custom.size
	var area:=Rect2(Vector2((size.x-size.y*extent.x/extent.y)/2,0),Vector2(size.y*extent.x/extent.y,size.y))
	var scale_value: float=area.size.x/extent.x
	draw_rect(Rect2(Vector2.ZERO,size),Color("0f2a36"))
	draw_rect(area,land if custom.kind in Geography.LAND_KINDS else sea)
	for shape in custom.get("land",[]):
		var outline:=ellipse(area.position+shape.center*scale_value,shape.radius*scale_value)
		draw_colored_polygon(outline,land)
		outline.append(outline[0])
		draw_polyline(outline,Color("bdc299"),1,true)
	for lake in custom.get("lakes",[]): draw_colored_polygon(ellipse(area.position+lake.center*scale_value,lake.radius*scale_value),sea)
	var bases: Array=custom.get("bases",[])
	for index in range(bases.size()):
		var point: Vector2=area.position+Vector2(bases[index][0],bases[index][1])*scale_value
		var tone: Color=colors[int(slots[index].get("color_id",index))%colors.size()] if index<slots.size() else Color("d9d2bd")
		draw_circle(point,7,Color(0,0,0,.55))
		draw_circle(point,5.5,tone)
	draw_rect(area,Color(1,1,1,.16),false,1)

func _draw() -> void:
	if not custom.is_empty():
		draw_custom()
		return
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
	draw_rect(Rect2(Vector2.ZERO,size),Color(1,1,1,.16),false,1)
