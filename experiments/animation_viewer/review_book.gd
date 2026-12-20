extends RefCounted
## Local development notes. Stable IDs survive renames and reordered pickers.
const Catalog = preload("level_catalog.gd")
const PASSES := ["Major issues", "Polish"]
const PASS_IDS := ["major", "polish"]
const STATUSES := ["Not Reviewed", "Needs Fixes", "Approved"]
const PATH := "user://animation_viewer/visual_reviews.json"
var combinations := {}
var entries := {}
var last := {}
var error := ""
var path: String
var _can_write := true

func _init(file_path := PATH) -> void:
 path = file_path
 var library := Catalog.Variants.new()
 for zone: String in Catalog.Registry.IDS:
  var records := {}
  for variant: Dictionary in library.authored_records(zone): records[variant.id] = variant
  combinations[zone] = records
 if not FileAccess.file_exists(path): return
 var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
 if not data is Dictionary or data.get("version") != 1 or not data.get("entries") is Dictionary or not data.get("last") is Dictionary:
  _read_error()
  return
 for record: Variant in data.entries.values():
  if not record is Dictionary or record.get("status") not in STATUSES or not record.get("notes") is String:
   _read_error()
   return
 entries = data.entries
 last = data.last

func _read_error() -> void:
 _can_write = false
 error = "Cannot read reviews. Original kept."

func record(zone: String, variant: String, stage: int) -> Dictionary:
 var key := "/".join([zone, variant, PASS_IDS[stage]])
 return entries.get(key, {"status": STATUSES[0], "notes": ""})

func update(zone: String, variant: String, stage: int, state: int, notes: String) -> void:
 var key := "/".join([zone, variant, PASS_IDS[stage]])
 if state == 0 and notes.is_empty():
  entries.erase(key)
 else:
  entries[key] = {"status": STATUSES[state], "notes": notes}

func counts(stage: int, only_zone := "") -> Array[int]:
 var totals: Array[int] = [0, 0, 0]
 for zone: String in combinations:
  if not only_zone.is_empty() and zone != only_zone: continue
  for variant: String in combinations[zone]:
   totals[STATUSES.find(record(zone, variant, stage).status)] += 1
 return totals

func save() -> bool:
 if not _can_write: return false
 error = "Save failed. Check review folder."
 var absolute := ProjectSettings.globalize_path(path)
 if DirAccess.make_dir_recursive_absolute(absolute.get_base_dir()) != OK: return false
 var temp := absolute + ".tmp"
 var file := FileAccess.open(temp, FileAccess.WRITE)
 if not file: return false
 file.store_string(JSON.stringify({"version": 1, "entries": entries, "last": last}, "  ", false, true))
 file.flush()
 var ok := file.get_error() == OK
 file.close()
 if not ok: return false
 if FileAccess.file_exists(absolute) and DirAccess.copy_absolute(absolute, absolute + ".bak") != OK: return false
 if DirAccess.rename_absolute(temp, absolute) != OK: return false
 error = ""
 return true
