extends Node

var effects_volume:=.6
var music_volume:=.3
var clips: Dictionary={}
var voices: Array=[]
var music: AudioStreamPlayer
var recent: Dictionary={}
var last_event:=""
var next_voice:=0
var action_clock:=0.0

func _ready() -> void:
	for id in ["click","order","chop","build","shot","boom","complete","alert"]:
		clips[id]=load("res://assets/audio/"+id+".wav")
	for i in range(12):
		var player:=AudioStreamPlayer.new()
		add_child(player)
		voices.append(player)
	music=AudioStreamPlayer.new()
	music.stream=load("res://assets/audio/ambient.wav")
	add_child(music)
	music.finished.connect(func(): music.play())
	set_volumes(effects_volume,music_volume)

func _exit_tree() -> void:
	shutdown()

func shutdown() -> void:
	if music!=null:
		music.stop()
		music.stream=null
	for voice in voices:
		voice.stop()
		voice.stream=null
	clips.clear()

func set_volumes(effects: float,score: float) -> void:
	effects_volume=clampf(effects,0,1)
	music_volume=clampf(score,0,1)
	if music!=null:
		music.volume_db=linear_to_db(music_volume)
		if music_volume<=0: music.stop()
		elif not music.playing: music.play()

func play(id: String,strength: float=1) -> void:
	if effects_volume<=0 or voices.is_empty() or id not in clips: return
	var voice: AudioStreamPlayer=voices[next_voice%voices.size()]
	next_voice+=1
	voice.stream=clips[id]
	voice.volume_db=linear_to_db(effects_volume*clampf(strength,0,1))
	voice.pitch_scale=1
	voice.play()

func listen(sim,focus: Vector2,delta: float) -> void:
	for effect in sim.effects:
		if effect.to.distance_to(focus)>800: continue
		var key:=str([effect.from,effect.to,effect.get("at",0)])
		if recent.has(key): continue
		recent[key]=sim.elapsed
		play("boom" if effect.get("damage",0)>=40 else "shot",.75)
	for key in recent.keys():
		if sim.elapsed-recent[key]>2: recent.erase(key)
	if not sim.events.is_empty():
		var message: String=str(sim.events.back())
		if message!=last_event:
			last_event=message
			play("complete",.6)
	action_clock-=delta
	if action_clock<=0:
		action_clock=.8
		for unit in sim.entities:
			if unit.owner!=0 or unit.building or unit.pos.distance_to(focus)>360: continue
			if unit.action in ["build","repair"]:
				play("build",.25)
				break
			if unit.action=="gather" and unit.cargo>0:
				play("chop",.2)
				break
