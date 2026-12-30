class_name TreeJob
## The hand job and the gift of one kind of tree (scripts/trees.gd). A job's script extends
## this, keeps what it must remember in js() (it is saved with the orchard), and is named in
## Trees.JOBS. Contract: docs/act2-interfaces.md.

var sim: Sim
var id: String                      ## the kind this job belongs to


func cfg() -> Dictionary:
	return sim.trees.kind(id).get("job", {})


func gift() -> Dictionary:
	return sim.trees.kind(id).get("gift", {})


func js() -> Dictionary:
	return sim.s.trees[id].job


## What js() holds in a new orchard.
func fresh() -> Dictionary:
	return {}


## Called every tick while the Keeper is there.
func tick(_dt: float) -> void:
	pass


## Called in place of tick() for time away.
func away(_seconds: float) -> void:
	pass


## How well the job is kept: multiplies every branch of the kind.
func fit() -> float:
	return 1.0


## The gift: stat -> multiplier for the whole orchard ({"sap": 1.2}).
func fx() -> Dictionary:
	return {}
