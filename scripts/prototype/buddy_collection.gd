extends RefCounted
## Lifetime discoveries are independent of run slots, settings and telemetry.
const Catalog = preload("res://scripts/prototype/buddy_catalog.gd")
const PATH := "user://buddy_compendium.json"
var levels := {}
var latest := ""
var error := ""
var _path: String

func _init(path := PATH) -> void:
 _path = path
 if not path.is_empty() and not _read():
  error = "Could not read the collection. Original file kept."

func _read() -> bool:
 if not FileAccess.file_exists(_path): return true
 var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(_path))
 if not data is Dictionary or data.get("version") != 1 or not data.get("levels") is Dictionary:
  return false
 for value: Variant in data.levels.values():
  if not (value is int or value is float) or value < 1 or value != int(value): return false
 # Merge higher levels from another session. Keep retired IDs without counting them.
 for id: String in data.levels:
  levels[id] = maxi(levels.get(id, 0), int(data.levels[id]))
 var last: Variant = data.get("latest")
 if latest.is_empty() and last is String and last in Catalog.ENTRIES and levels.has(last): latest = last
 return true

func count(tier := "") -> int:
 var total := 0
 for id: String in Catalog.ENTRIES:
  if levels.has(id) and (tier.is_empty() or Catalog.gameplay_rarity(id) == tier): total += 1
 return total

func completion() -> float:
 return float(count()) / Catalog.ENTRIES.size()

func record(id: String, level: int) -> bool:
 if not Catalog.ENTRIES.has(id) or level < 1 or level > Catalog.ENTRIES[id].max_level: return false
 if level <= levels.get(id, 0) and error.is_empty(): return false
 var readable := _path.is_empty() or _read()
 var improved: bool = level > levels.get(id, 0)
 if improved:
  levels[id] = level
  latest = id
 if not readable:
  error = "Could not read the collection. Original file kept. New finds last only this session."
 elif not _path.is_empty() and (improved or not error.is_empty()):
  error = "" if _save() else "Collection could not be saved. New finds last only this session."
 return improved

func _save() -> bool:
 var path := ProjectSettings.globalize_path(_path)
 var temp := path + ".tmp"
 var file := FileAccess.open(temp, FileAccess.WRITE)
 if file == null: return false
 file.store_string(JSON.stringify({"version": 1, "levels": levels, "latest": latest}, "  "))
 file.flush()
 var written := file.get_error() == OK
 file.close()
 if not written: return false
 if FileAccess.file_exists(path) and DirAccess.copy_absolute(path, path + ".bak") != OK: return false
 return DirAccess.rename_absolute(temp, path) == OK
