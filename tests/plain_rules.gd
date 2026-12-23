extends RefCounted
## Fixed rules for the checks: full damage both ways, no help, so the listed numbers hold.
const RULES := {"name": "검사", "taken": 1.0, "health": 1.0, "help": false, "ease": 1.0}

static func on(game: Node) -> void:
	game.set_mode(game.FESTIVAL)
	game.rules = RULES
	game._apply_mode()
