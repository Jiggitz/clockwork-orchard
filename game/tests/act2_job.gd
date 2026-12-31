extends TreeJob
## A hand job for tests/act2.gd to try the tree machinery on: it can be told how well it is kept.


func fresh() -> Dictionary:
	return {"fit": 1.0, "ticks": 0, "aways": 0}


func tick(_dt: float) -> void:
	js().ticks += 1


func away(_s: float) -> void:
	js().aways += 1


func fit() -> float:
	return float(js().fit)


func fx() -> Dictionary:
	return {"sap": 1.0 + 0.5 * float(js().fit)}
