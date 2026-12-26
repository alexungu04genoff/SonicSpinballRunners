extends Control
## Shield the table from input until the first live CRT frames are ready.
var app
var scene
var caption: Label
var bar: Panel
var seconds := 0.0

func setup(host,sky):
	app=host
	scene=sky
	name="BoardLoading"
	z_index=65
	mouse_filter=Control.MOUSE_FILTER_STOP
	app.box(self,0,0,1440,900,app.INK,0)
	app.picture(self,"ui_result_pattern",0,0,1440,900,true).modulate.a=.12
	app.picture(self,"ui_star_medallion",558,115,324,324)
	app.portrait(self,"froggy" if sky.has_froggy else "cheese",618,171,205)
	app.txt(self,"BUMPER SHOT",265,453,910,93,65,app.GOLD)
	var zone=sky.Zones.NAMES[sky.Zones.IDS.find(sky.zone)]
	caption=app.txt(self,"Loading "+zone+"…",221,566,998,56,28,app.PAPER)
	var rail=app.box(self,460,648,520,8,app.BLUE,4)
	bar=app.box(rail,0,0,109,8,app.MINT,4)
	app.txt(self,"Your first visit to a zone can take a little longer.",170,705,1100,48,20,app.QUIET)
	sky.board_ready.connect(reveal,CONNECT_ONE_SHOT)
	sky.board_failed.connect(failed,CONNECT_ONE_SHOT)

func _process(delta):
	seconds+=delta
	bar.position.x=205.5*(1.0-cos(seconds*3.1))

func reveal():
	caption.text=scene.caption
	# Both nested viewports must have drawn, including the first shader pass.
	for i in 3:
		await RenderingServer.frame_post_draw
		if not is_inside_tree(): return
	scene.self_modulate.a=1
	var fade=create_tween()
	fade.tween_property(self,"modulate:a",0,.28)
	fade.tween_callback(queue_free)

func failed():
	set_process(false)
	caption.text="Couldn’t load the scenery."
	app.btn(self,"Try again",439,783,263,61,app.go.bind(app.page,app.scenario),app.MINT,21)
	app.btn(self,"Continue",718,783,263,61,queue_free,app.BLUE,21)
