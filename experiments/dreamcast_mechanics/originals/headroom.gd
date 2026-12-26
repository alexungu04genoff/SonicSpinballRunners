extends "res://tests/geometry_budget_regression.gd"
## Reuse the production budget counter without running a bake or altering its inputs.
const RESULT := "res://experiments/dreamcast_mechanics/review/headroom.json"

func run() -> void:
 var docs := {}
 var inventory := {}
 var zones := {}
 for path: String in Plan.source_paths():
  var act = Doc.load_document(path).document
  docs[path] = act
  var counts := {}
  for item: Dictionary in act.gameplay_objects:
   var key: String = item.type
   var props := ActGameplayObjects.properties(item)
   if key == "launch_tube" and props.presentation == "tunnel": key = "covered_tube"
   if key == "elevated_rail" and props.get("terrain_ramp", false): key = "terrain_ramp"
   if key.ends_with("_flipper") and props.get("length_multiplier", 1) < 1.5: key = "aux_flipper"
   counts[key] = int(counts.get(key, 0)) + 1
  inventory[path.get_file().get_basename()] = counts
 for id: String in Themes.IDS:
  var stamp := Bake.pipeline_hash(id)
  var theme = ResourceLoader.load(Bake.theme_path(id), "", ResourceLoader.CACHE_MODE_IGNORE)
  if not theme or not theme.visual_recipe:
   fail("No local backdrop for " + id)
   continue
  var backdrop := recipe_triangles(theme.visual_recipe)
  var stale := 0
  var totals := {}
  for path: String in docs:
   var act = ResourceLoader.load(Bake.path_for(path, id), "", ResourceLoader.CACHE_MODE_IGNORE)
   if not act or not act.visual_recipe:
    fail("No local bake for " + path + " / " + id)
    continue
   if not act.matches(docs[path], id, stamp) or not theme.matches_pipeline(id, stamp): stale += 1
   var total := recipe_triangles(act.visual_recipe) + backdrop
   totals[path.get_file().get_basename()] = total
   await process_frame
  zones[id] = {"totals": totals, "stale": stale}
  print("%s | %d Acts | %d stale | %d peak" % [id, totals.size(), stale, totals.values().max()])
 if failures or inventory.is_empty():
  quit(1)
  return
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(RESULT.get_base_dir()))
 var file := FileAccess.open(RESULT, FileAccess.WRITE)
 file.store_line(JSON.stringify({"limit": ACT_LIMIT, "zones": zones, "inventory": inventory}))
 file.close()
 quit()
