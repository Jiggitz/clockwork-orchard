class_name WrenBody
extends TwinBody
## Wren the archivist, in the world (Act II, scene 2.7 on): bright and quick, at her desk in the
## Archive. She stands and moves as the twins do (TwinBody's acts); her moods choose among them.

## The act that goes with each mood the talks give Wren.
const MOOD_ACT := {"amazed": "eager", "laughing": "talk", "teasing": "akimbo", "tender": "idle", "worried": "hang", "flustered": "talk", "tearful": "hang", "neutral": "idle"}


## Wren's body, or null in the demo, where the model is not shipped.
static func create() -> WrenBody:
	if not Data.full():
		return null
	var path := "res://art/later/models/wren_rig.glb"
	if not ResourceLoader.exists(path):
		return null
	var b := WrenBody.new()
	b.who = "wren"
	b._build(load(path))
	return b


## Stands as the mood asks.
func feel(mood: String) -> void:
	act = MOOD_ACT.get(mood, "talk")
