extends SceneTree
## Aviso de versão no menu: comparação de números e os três textos do rodapé.
## Com "-- --online" também faz a consulta real ao GitHub (precisa de internet).
var checks:=0
var failures:=0
func _initialize() -> void: call_deferred("run")
func check(value: bool,text: String) -> void:
	checks+=1
	if not value: failures+=1; printerr("FAIL: "+text)
func run() -> void:
	root.size=Vector2i(1440,900)
	var game=load("res://scripts/expansion_interface.gd").new()
	game.silent_test=true
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var installed: String=game.current_version()
	check(installed.split(".").size()>=2,"Installed version comes from the project settings")
	for case in [["0.8.2","0.8.1",true],["0.9","0.8.9",true],["1.0.0","0.99.9",true],["0.8.10","0.8.9",true],["0.8.1","0.8.1",false],["0.8","0.8.1",false],["0.7.9","0.8.1",false]]:
		check(game.version_newer(case[0],case[1])==case[2],"%s newer than %s is %s"%case)
	check(game.version_button.text=="Versão "+installed,"Tests never query the network")
	game.show_latest_version("v99.0.0")
	check("99.0.0" in game.version_button.text and "baixar" in game.version_button.text,"A newer release is announced with its number")
	game.show_latest_version("v"+installed)
	check("mais recente" in game.version_button.text,"The installed release is reported as current")
	game.show_latest_version("")
	check("página de download" in game.version_button.text,"Without an answer the footer still offers the download page")
	if "--online" in OS.get_cmdline_user_args():
		game.check_latest_version(true)
		await create_timer(9).timeout
		print("online: "+game.version_button.text)
		check(not game.version_button.text.contains("conferindo"),"The real query finishes")
		if "--shot" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://captures/interface-17-versao.png")
	game.network.close()
	game.free()
	print("Version notice: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
