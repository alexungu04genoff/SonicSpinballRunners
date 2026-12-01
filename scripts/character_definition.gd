class_name CharacterDefinition
extends Resource
## Identity and presentation reference shared Type gameplay and Team passives.
@export var display_name := "Sonic"
@export var type_action: TypeAction
@export var team: TeamDefinition
@export var color := Color("5fbaff")
@export var boost_color := Color("1378ff")
@export var ball_color := Color("075dd2")
## Read-only adapters preserve consumers without allowing per-character physics.
var profile: PhysicsProfile:
 get: return type_action.profile
var meter_capacity: float:
 get: return type_action.meter_capacity
var meter_cost: float:
 get: return type_action.meter_cost
var ring_charge: float:
 get: return type_action.ring_charge
var bumper_charge: float:
 get: return type_action.bumper_charge
var character_type: String:
 get: return type_action.type_id()
var selection_label: String:
 get: return "%s · %s · Team %s" % [display_name, type_action.label(), team.display_name]
var team_label: String:
 get: return "Team %s · %s" % [team.display_name, team.passive_description()]
var description: String:
 get: return "%s: %s Costs %d meter.\n%s" % [type_action.label(), type_action.description, meter_cost, team_label]
