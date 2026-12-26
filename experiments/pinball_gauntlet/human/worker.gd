extends "res://experiments/pinball_gauntlet/felix/audit/audit.gd"
var meter := preload("res://experiments/pinball_gauntlet/human/measure.gd").new()

func begin() -> void:
 super.begin()
 meter.begin(self)

func observe() -> void:
 meter.observe(self)
 super.observe()
 meter.sent(self)

func record(result: Dictionary) -> bool:
 if not super.record(result): return false
 meter.record(self)
 return true
