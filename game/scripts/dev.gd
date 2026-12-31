class_name Dev
## The developer menu's own rules (Rob, 0.1.2.02). Three presses of F1 on the main menu ask
## for a password; after it every code is a switch. Nothing here is saved: the password is
## asked again and every code is off again when the game is next opened. The two cheats work
## in whatever orchard is open, real saves included. Keep all of this out of public notes.

const PASS_HASH := "49d2dc07acd9eff540ded01867adfbcbc4139f5fd7cb0eed6c717edb10ffa8fd"   ## the password, hashed, so it is not readable in the files

const PLENTY := 1.0e15      ## what 2026infrss keeps of every Yield
const PENNIES := 9999999
const GRAFTS := 9999
const JEWELS := 999
const ITEMS := 99           ## what 2026maxitem keeps of every item and Music Box
const CUTTINGS := 9


static func right(said: String) -> bool:
	return said.strip_edges().sha256_text() == PASS_HASH


## Every spendable thing topped up. A piece that adds one (a new Yield comes by itself
## through yields_all) adds it here.
static func fill(sim: Sim) -> void:
	for y: String in sim.yields_all():
		sim.s["yield"][y] = maxf(float(sim.s["yield"].get(y, 0.0)), PLENTY)
	sim.town.t.pennies = maxi(int(sim.town.t.pennies), PENNIES)
	sim.s.grafts = maxi(int(sim.s.grafts), GRAFTS)
	sim.s.jewels = maxi(int(sim.s.jewels), JEWELS)
	for id: String in sim.s.trees:
		if sim.trees.planted(id):
			sim.s.trees[id].grafts = maxi(int(sim.s.trees[id].grafts), GRAFTS)
	# The Spark Coil is held at its peak, ready to throw.
	if sim.coil and sim.coil.built():
		sim.coil.c.charge = 1.0
		sim.coil.c.peak_t = 0.0


## The most of every item. A piece that adds a kind of item adds it here.
static func max_items(sim: Sim) -> void:
	for id: String in sim.bal.items:
		sim.s.items[id] = maxi(int(sim.s.items.get(id, 0)), ITEMS)
	for tier: String in sim.bal.boxes:
		sim.s.boxes[tier] = maxi(int(sim.s.boxes.get(tier, 0)), ITEMS)
	for k: Dictionary in sim.orchard.cfg.kinds:
		sim.orchard.o.cuttings[k.id] = maxi(int(sim.orchard.o.cuttings.get(k.id, 0)), CUTTINGS)
	for d: Dictionary in sim.skies.cfg.tools:
		if sim.skies.tool_open(d.id) and not d.id in sim.skies.k.tools:
			sim.skies.k.tools.append(d.id)
