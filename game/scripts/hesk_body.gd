class_name HeskBody
extends TwinBody
## Hesk the ferryman, in the world (Act II, scene 2.6 on): old and slow, a long coat, a lantern at
## his belt. He stands and moves as the twins do (TwinBody's acts); his moods choose among them.

## The act that goes with each mood the talks give Hesk.
const MOOD_ACT := {"warm": "talk", "neutral": "idle", "sad": "hang", "serious": "akimbo", "happy": "talk"}


## Hesk's body, or null in the demo, where the model is not shipped.
static func create() -> HeskBody:
	if not Data.full():
		return null
	var path := "res://art/later/models/hesk_rig.glb"
	if not ResourceLoader.exists(path):
		return null
	var b := HeskBody.new()
	b.who = "hesk"
	b._build(load(path))
	return b


## Stands as the mood asks.
func feel(mood: String) -> void:
	act = MOOD_ACT.get(mood, "talk")
