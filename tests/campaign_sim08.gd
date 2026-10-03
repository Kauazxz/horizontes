extends "res://scripts/expansion_simulation.gd"
# Economic campaign fixture: combat and victory are isolated. Resources,
# gathering, construction, recipes, research, transport and population are real.
func is_allied(_a: int,_b: int) -> bool: return true
func global_victory() -> void: pass
