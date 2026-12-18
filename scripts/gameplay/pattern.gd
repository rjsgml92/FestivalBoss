class_name ExamPattern
extends Resource

enum Kind { BEAM, CODE, ZONE }

@export var kind: Kind
@export var title: String
@export var warning_ticks: int
@export var active_ticks: int
@export var recovery_ticks: int
@export var damage: int
@export var sweep_degrees := 45.0
@export var projectile_speed := 175.0
@export var cell_size := 42.0
