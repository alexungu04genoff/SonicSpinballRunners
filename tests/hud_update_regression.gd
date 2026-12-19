extends SceneTree
## Exercise the production HUD through shared streaming without constructing a level.
const Art = preload("res://scripts/prototype/menu_style.gd")

class HudAct extends RefCounted:
 # Slow-frame diagnostics can request the current Zone even in a HUD-only run.
 var plan := {"zone": 0, "act": 0}

class Fixture extends "res://scripts/prototype/zone_run.gd":
 var breakdown_calls := 0
 func _ready() -> void: add_child(terrain_shadows)
 func _physics_process(_delta: float) -> void: pass
 func _prefetch_next_theme() -> void: pass
 func _update_backgrounds() -> void: pass
 func _retire_behind() -> void: pass
 func progress_text() -> String: return "ACT TEST"
 func act_title(_act: RefCounted) -> String: return "HUD fixture"
 func scoring_breakdown_text() -> String:
  breakdown_calls += 1
  return super.scoring_breakdown_text()

class GoalOverlay extends "res://scripts/prototype/score_overlay.gd":
 var pointer := Vector2.ZERO
 var caption := ""
 func _draw_goal_pointer(direction: Vector2) -> void: pointer = direction
 func _text(value: String, _at: Vector2, _font_size: int, _tint: Color) -> void: caption = value

var checks := 0
var failures := 0

func _initialize() -> void: run.call_deferred()

func check(value: bool, label: String) -> void:
 checks += 1
 if not value:
  failures += 1
  push_error("FAIL | " + label)

func run() -> void:
 var game := Fixture.new()
 root.add_child(game)
 game.set_process(false)
 game.scorecraft = Scorecraft.new()
 game.specials = CharacterSpecials.new()
 game.ball = PlaygroundBall.new()
 game._build_hud()
 game.player_hud.show_location("Switchyard Spiral", "Ice Cap", "Cool Edge · Night · Authored")
 check(game.player_hud.variant.text == "Ice Cap  ·  Cool Edge · Night", "Only the authoring suffix is hidden from the location")
 game.player_hud.show_location("Moonpool Orbit", "Stardust Speedway", "Default")
 check(game.player_hud.variant.text == "Stardust Speedway  ·  Default", "Unmarked atmospheres keep their names")
 check(game.loading_panel.visible and game.loading_panel.is_processing(), "The loading indicator animates during setup")
 game.loading_panel.hide()
 check(not game.loading_panel.is_processing(), "The loading indicator stops during play")
 game.library = game.Library.new()
 game.add_child(game.library)
 game.library_ready = true
 game.active = HudAct.new()
 game.started = true
 game.active_sequence = 0
 game.run_plan.assign([{}, {}, {}])
 game.act_score_target = 1000
 game.exit_unlocked = false
 game.diagnostics.text = "hidden"
 game._process(0.01)
 check(game.heading.text == "000" and game.player_hud.lives.text == "× 3" and game.detail.text.contains("ACT 1 / 3"), "Shared processing dispatches the icon HUD without needing Endless title data")
 var bounds := Rect2(Vector2.ZERO, game.player_hud.size)
 check(bounds.encloses(game.player_hud.action_name.get_rect()) and bounds.encloses(game.player_hud.action_status.get_rect()), "Both Special labels fit inside the HUD at startup")
 var icon: Art.TypeIcon = game.player_hud.action_icon
 var track: Rect2 = game.player_hud.ACTION_TRACK
 track.position += Vector2(0, bounds.size.y) + game.player_hud.ACTION_ORIGIN
 check(is_equal_approx(icon.position.x, track.position.x) and icon.get_rect().end.y <= track.position.y, "The Type icon sits above the left end of the charge track")
 check(is_equal_approx(game.player_hud.action_status.get_rect().end.x, track.end.x), "The charge status aligns with the right end of the track")
 check(bounds.encloses(icon.get_rect()) and icon.get_rect().end.x < game.player_hud.action_name.position.x, "The Type icon has its own space beside the action")
 check(icon.kind == "speed" and icon.self_modulate == Art.TypeIcon.COLORS.speed, "The initial action shows the blue Speed shoe")
 check(icon.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "Type icons use filtered mipmaps at HUD scale")
 for kind: String in ["speed", "fly", "power"]:
  var source: Texture2D = Art.TypeIcon.ICONS[kind]
  check(source.get_width() == source.get_height() and source.get_width() >= 4 * icon.size.x, "The %s icon has a high-resolution square source" % kind)
 check(game.player_hud.action_name.get_rect().end.x < game.player_hud.action_status.position.x, "Target Boost leaves space for its charge status")
 check(game.player_hud.action_name.text == "Target Boost" and game.player_hud.action_status.text == "0%", "The bar starts with the equipped action and zero charge")
 check(game.diagnostics.text == "hidden" and game.breakdown_calls == 0, "Hidden diagnostics do no formatting work")
 var original := game.detail.text
 game._process(0.01)
 check(game.detail.text == original, "Unchanged game state preserves the HUD")
 game.special_meter = 29.0
 game._process(0.01)
 check(game.player_hud.action_status.text == "29%", "A whole charge percentage never loses a point to rounding")
 game.act_score = 150
 game.score = 250
 game.special_meter = 99.9
 game._process(0.01)
 check(game.player_hud.score.text == "250" and game.detail.text.contains("150 / 1000") and is_equal_approx(game.player_hud.charge, 0.999), "Run score, Act score and gauge changes appear in the same update")
 check(not game.player_hud.charged and game.player_hud.action_status.text == "99%", "A nearly full Special never rounds up to Ready")
 game.score = 260
 game._process(0.01)
 check(game.player_hud.score.text == "260", "A run score change alone refreshes the counter")
 game.special_meter = 100.0
 game.balls_remaining = 2
 game._process(0.01)
 check(game.player_hud.charged and game.player_hud.action_status.text == "READY" and game.player_hud.lives.text == "× 2", "Full Special marks the action ready and updates remaining Balls")
 check(icon.texture == Art.TypeIcon.ICONS.speed and icon.self_modulate == Color.WHITE, "Ready turns the same shoe white")
 check(is_equal_approx(game.player_hud.target_progress, 0.15), "The target bar shows Act points independently of run score")
 game.character_id = "tails"
 game._process(0.01)
 check(game.player_hud.action_name.text == "Flight" and game.player_hud.action_status.text == "READY", "Switching runner changes the action label and retains charge")
 check(icon.kind == "fly" and icon.self_modulate == Color.WHITE, "Switching to Flight while ready shows a white wing")
 var has_prompt := game.player_hud.find_children("*", "Label", true, false).any(func(label: Label) -> bool: return label.text == "FLIGHT" or label.text.contains("SPACE / A"))
 check(not has_prompt, "The charged meter leaves the playfield clear of Special prompts")
 game.special_meter = 0.0
 game._process(0.01)
 check(not game.player_hud.charged and game.player_hud.charge == 0.0 and game.player_hud.action_status.text == "0%", "Spending the Special resets the fill and charge text")
 check(icon.texture == Art.TypeIcon.ICONS.fly and icon.self_modulate == Art.TypeIcon.COLORS.fly, "Spending the Special restores the amber wing")
 game.character_id = "knuckles"
 game._process(0.01)
 check(icon.kind == "power" and icon.self_modulate == Art.TypeIcon.COLORS.power and game.player_hud.action_name.text == "Table Smash", "Power shows the red spiked glove beside Table Smash")
 check(game.player_hud.action_name.get_rect().end.x < game.player_hud.action_status.position.x, "Table Smash leaves space for its charge status")
 game.practice_mode = true
 game.exit_unlocked = true
 game._process(0.01)
 check(game.player_hud.lives.text.contains("∞") and game.detail.text.contains("GOAL READY"), "Practice and Goal readiness invalidate cached text")
 check(game.player_hud.target_progress == 1.0, "An unlocked goal fills the Act target bar")
 game.buddies.choose("chip")
 game._process(0.01)
 check(not game.detail.text.contains("rescue ready"), "Buddy details stay out of the compact HUD")
 game.buddies.rescue()
 game._process(0.01)
 check(not game.detail.text.contains("rescue used"), "Rescue details remain in the Buddy and Results screens")
 game.scorecraft.combo_feedback = "COMBO ×2"
 game.scorecraft.combo_feedback_remaining = 1.0
 game._process(0.01)
 check(not game.detail.text.contains("COMBO ×2"), "The on-ball combo display owns temporary combo feedback")
 game.scorecraft.combo_feedback_remaining = 0.0
 game._process(0.01)
 check(not game.detail.text.contains("COMBO ×2"), "Expired feedback disappears without a score change")
 game.respawn_time = 0.5
 game._process(0.01)
 check(game.hint.visible and game.hint.text == "BALL LOST · Retrying…", "Drain hint updates independently of cached score text")
 game.respawn_time = -1.0
 game._process(0.01)
 check(not game.hint.visible and game.hint.text.is_empty(), "Resolved drain clears the hint")
 game.diagnostics.show()
 game._process(0.01)
 var diagnostics := game.diagnostics.text
 check(game.breakdown_calls == 1 and diagnostics.contains("Seed 18"), "Opening diagnostics refreshes immediately")
 game.run_seed = 44
 game._process(0.01)
 check(game.breakdown_calls == 1 and game.diagnostics.text == diagnostics, "Visible diagnostics are throttled")
 game._process(0.3)
 check(game.breakdown_calls == 2 and game.diagnostics.text.contains("Seed 44"), "Visible diagnostics refresh after the interval")
 game.diagnostics.hide()
 game._process(0.01)
 game.run_seed = 99
 game.diagnostics.show()
 game._process(0.01)
 check(game.breakdown_calls == 3 and game.diagnostics.text.contains("Seed 99"), "Reopening diagnostics refreshes immediately")
 check_goal_pointer(game)
 game.specials.free()
 game.scorecraft.free()
 game.ball.free()
 game.free()
 print("HUD_UPDATE_REGRESSION | ", checks, " checks | ", failures, " failures")
 quit(1 if failures else 0)

func check_goal_pointer(game: Fixture) -> void:
 game.view = SubViewport.new()
 game.view.size = Vector2i(640, 450)
 game.add_child(game.view)
 game.presentation = TablePresentation.new()
 game.view.add_child(game.presentation)
 game.presentation.camera = Camera3D.new()
 game.presentation.add_child(game.presentation.camera)
 var spy := GoalOverlay.new()
 spy.game = game
 game.hud.add_child(spy)
 var goal := preload("res://scripts/prototype/goal_ring.gd").new()
 game.presentation.add_child(goal)
 for projection: int in [Camera3D.PROJECTION_PERSPECTIVE, Camera3D.PROJECTION_ORTHOGONAL]:
  game.presentation.camera.projection = projection
  goal.center = Vector2(5000, -200)
  goal.position = TablePresentation.map_point(goal.center)
  goal.set_unlocked(false)
  spy.pointer = Vector2.ZERO
  spy.caption = ""
  spy._draw_goal(goal)
  check(spy.pointer == Vector2.ZERO and spy.caption.is_empty(), "Locked offscreen Goal stays quiet")
  goal.set_unlocked(true)
  spy._draw_goal(goal)
  check(spy.pointer.is_equal_approx(Vector2.RIGHT), "Unlocked offscreen Goal points toward its camera edge")
  goal.center = Vector2(-5000, 200)
  goal.position = TablePresentation.map_point(goal.center)
  spy._draw_goal(goal)
  check(spy.pointer.is_equal_approx(Vector2.LEFT), "A Goal behind the camera keeps its left/right bearing")
  goal.center = Vector2(0, -200)
  goal.position = TablePresentation.map_point(goal.center)
  spy.pointer = Vector2.ZERO
  spy._draw_goal(goal)
  check(spy.pointer == Vector2.ZERO and spy.caption == "GOAL", "The in-view Goal owns its label when it returns")
