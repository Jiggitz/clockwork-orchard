class_name Town
## Hollowmere's side of the game: Pennies, the market, Marrow's Honey Cart, Bink's
## Errands, Seasonal Trials, the Harvest Fair, marked Fruit and the Fruit Almanac
## (docs/active-play.md sections 7 to 10). Saved state lives in sim.s.town; Pennies
## and the Almanac are kept through every reset.

var sim: Sim
var cfg: Dictionary
var t: Dictionary            ## saved state, sim.s.town


func _init(owner: Sim) -> void:
	sim = owner
	cfg = sim.bal.town
	if not sim.s.has("town") or not sim.s.town is Dictionary:
		sim.s.town = {}
	t = sim.s.town
	for key: String in fresh():
		if not t.has(key):
			t[key] = fresh()[key]


static func fresh() -> Dictionary:
	return {
		"pennies": 0, "pennies_total": 0, "price": 1.0, "prices": [], "price_season": -1,
		"demand": 1.0, "demand_season": -1,
		"fruit": [], "almanac": [],
		"cart": [], "cart_season": -1, "cart_bought": [],
		"standing": {},
		"errand": {}, "errands_done": 0, "cuttings": 0,
		"trial": {}, "trial_year": -1, "medals": {}, "trials_won": 0,
		"fair_year": -1, "fair_entry": {}, "fairs": 0, "ribbons": [],
	}


func year() -> int:
	return int(sim.s.seasons_seen) / 4


func market_open() -> bool:
	return int(sim.s.thaw) > 0


func cart_open() -> bool:
	return sim.s.favors.size() > 0


func tick(dt: float) -> void:
	if market_open():
		_tick_prices()
		_tick_errand(dt)
		_tick_trial()
	if cart_open():
		_tick_cart()
	_tick_fair()


func add_pennies(n: int) -> void:
	t.pennies = int(t.pennies) + n
	t.pennies_total = int(t.pennies_total) + n


# --- The market --------------------------------------------------------------------

## Prices drift each season between 0.6x and 1.6x. The stall keeps the last eight.
func _tick_prices() -> void:
	var at := int(sim.s.seasons_seen)
	if int(t.price_season) == at:
		return
	t.price_season = at
	var p := float(t.price) + sim.rng.randf_range(-1.0, 1.0) * float(cfg.price_step)
	t.price = clampf(p, maxf(float(cfg.price_min), sim.valley.price_floor() if sim.valley else 0.0), float(cfg.price_max))
	t.prices.append(snappedf(float(t.price), 0.01))
	while t.prices.size() > 8:
		t.prices.pop_front()
	if int(t.demand_season) < at:
		t.demand = 1.0


## A crate is a fair amount of Fruit for how far the tree has come.
func crate() -> float:
	return maxf(float(cfg.crate_min), sim.potential("bloom") * float(cfg.crate_bloom_ticks))


func crate_pay() -> int:
	return maxi(1, roundi(float(cfg.crate_pennies) * float(t.price) * float(t.demand) * sim.stat("pennies")))


func crates_held() -> int:
	return int(float(sim.s["yield"].fruit) / crate())


func sell_crates(n: int) -> int:
	n = mini(n, crates_held())
	if n <= 0 or not market_open():
		return 0
	sim.s["yield"].fruit = float(sim.s["yield"].fruit) - crate() * n
	var got := crate_pay() * n
	add_pennies(got)
	sim.tally("crates_sold", n)
	sim.event.emit("sold", {"pennies": got})
	return got


# --- Marked Fruit --------------------------------------------------------------------

## A caught Fruit with Marks goes to the Satchel as a single Fruit.
func add_fruit(marks: Array) -> void:
	if marks.is_empty():
		return
	var c := Skies.combo(marks)
	var first: bool = not c in t.almanac
	if first:
		t.almanac.append(c)
	var f := {"marks": marks, "sealed": false}
	if t.fruit.size() >= int(sim.bal.skies.satchel_fruit_max):
		# The Satchel is full: the plainest Fruit goes to market by itself.
		_sell_fruit_at(_plainest())
	t.fruit.append(f)
	for m: String in marks:
		sim.tally("caught_" + m)
	sim.event.emit("marked", {"marks": marks, "first": first})


func _plainest() -> int:
	var best := 0
	for i in t.fruit.size():
		if sim.skies.value(t.fruit[i].marks) < sim.skies.value(t.fruit[best].marks):
			best = i
	return best


func fruit_pay(i: int) -> int:
	if i < 0 or i >= t.fruit.size():
		return 0
	return maxi(1, roundi(float(cfg.marked_pennies) * sim.skies.value(t.fruit[i].marks) * float(t.price) * sim.stat("pennies")))


func _sell_fruit_at(i: int) -> int:
	var n := fruit_pay(i)
	t.fruit.remove_at(i)
	add_pennies(n)
	return n


func sell_fruit(i: int) -> int:
	if not market_open() or i < 0 or i >= t.fruit.size():
		return 0
	var n := _sell_fruit_at(i)
	sim.event.emit("sold", {"pennies": n})
	return n


func seal_fruit(i: int) -> bool:
	if i < 0 or i >= t.fruit.size() or t.fruit[i].sealed or int(sim.s.items.get("wax_seal", 0)) <= 0:
		return false
	sim.s.items.wax_seal = int(sim.s.items.wax_seal) - 1
	t.fruit[i].sealed = true
	return true


## A villager's gift: Roots, more for a Mark they like.
func gift_fruit(i: int, who: String) -> int:
	if i < 0 or i >= t.fruit.size():
		return 0
	var likes: Array = cfg.likes.get(who, [])
	var n := 1
	for m: String in t.fruit[i].marks:
		if m in likes:
			n = 2
	t.fruit.remove_at(i)
	sim.grow_roots(who, n)
	return n


## Unsealed marked Fruit is sold at its value when you Prune, so nothing is lost.
func on_prune() -> void:
	var got := 0
	for i in range(t.fruit.size() - 1, -1, -1):
		if t.fruit[i].sealed:
			t.fruit[i].sealed = false
		else:
			got += _sell_fruit_at(i)
	if got > 0:
		sim.event.emit("sold", {"pennies": got, "prune": true})


func almanac_size() -> int:
	# Every combination of the Marks that can meet on one Fruit in Act I to V.
	return (1 << sim.bal.skies.marks.size()) - 1


# --- Marrow's Honey Cart -------------------------------------------------------------

func cart_item(id: String) -> Dictionary:
	for d: Dictionary in cfg.cart:
		if d.id == id:
			return d
	return {}


func item_name(id: String) -> String:
	var d := cart_item(id)
	match String(d.get("kind", "")):
		"tool": return sim.skies.tool(id).name
		"trinket":
			for f: Dictionary in sim.bal.trinkets:
				if f.id == id:
					return f.name
	return sim.bal.items[id].name if sim.bal.items.has(id) else id


func item_text(id: String) -> String:
	var d := cart_item(id)
	match String(d.get("kind", "")):
		"tool": return sim.skies.tool(id).text
		"trinket":
			for f: Dictionary in sim.bal.trinkets:
				if f.id == id:
					return f.text
	return sim.bal.items[id].text if sim.bal.items.has(id) else ""


## Four things each season, and the rare one once a Year. Anything that rotates out comes back.
func _tick_cart() -> void:
	var at := int(sim.s.seasons_seen)
	if int(t.cart_season) == at and not t.cart.is_empty():
		return
	t.cart_season = at
	var pool: Array = cfg.cart.filter(func(d: Dictionary) -> bool:
		return not d.get("rare", false) and not (d.kind in ["tool", "trinket"] and d.id in t.cart_bought))
	var pick: Array = []
	while pick.size() < cart_size() - 1 and not pool.is_empty():
		var d: Dictionary = pool.pop_at(sim.rng.randi() % pool.size())
		pick.append(d.id)
	# The featured rare comes in autumn, until it is bought.
	for d: Dictionary in cfg.cart:
		if d.get("rare", false) and not d.id in t.cart_bought and sim.season() == "autumn":
			pick.append(d.id)
	t.cart = pick


# --- Standing Orders -------------------------------------------------------------------------
# Lasting things Marrow brings for good once they are paid for ("standing" in the numbers).
# They are where a heavy purse goes: each has a few ranks, each dearer than the last.

func standing() -> Array:
	return cfg.get("standing", [])


func standing_def(id: String) -> Dictionary:
	for d: Dictionary in standing():
		if d.id == id:
			return d
	return {}


func standing_rank(id: String) -> int:
	return int(t.standing.get(id, 0))


## What the next rank costs, or -1 when every rank is bought.
func standing_price(id: String) -> int:
	var d := standing_def(id)
	var r := standing_rank(id)
	return int(d.prices[r]) if not d.is_empty() and r < d.prices.size() else -1


func can_stand(id: String) -> bool:
	var p := standing_price(id)
	return cart_open() and p >= 0 and int(t.pennies) >= p


func buy_standing(id: String) -> bool:
	if not can_stand(id):
		return false
	t.pennies = int(t.pennies) - standing_price(id)
	t.standing[id] = standing_rank(id) + 1
	sim.recalc()
	sim.event.emit("standing_bought", {"id": id, "name": standing_def(id).name, "rank": standing_rank(id)})
	return true


## The cheapest Standing Order the purse can pay for now, or nothing.
func standing_ready() -> String:
	var best := ""
	for d: Dictionary in standing():
		if can_stand(d.id) and (best == "" or standing_price(d.id) < standing_price(best)):
			best = d.id
	return best


func cart_size() -> int:
	var n := int(cfg.cart_size)
	for d: Dictionary in standing():
		n += int(d.get("cart", 0)) * standing_rank(d.id)
	return n


## What the Standing Orders in hand do for the tree (Sim.recalc).
func fx() -> Dictionary:
	var out := {}
	for d: Dictionary in standing():
		for k: String in d.get("fx", {}):
			out[k] = float(out.get(k, 1.0)) * pow(float(d.fx[k]), standing_rank(d.id))
	return out


func buy(id: String) -> bool:
	var d := cart_item(id)
	if d.is_empty() or not id in t.cart or int(t.pennies) < int(d.price):
		return false
	if d.kind in ["tool", "trinket"] and id in t.cart_bought:
		return false
	t.pennies = int(t.pennies) - int(d.price)
	match String(d.kind):
		"item", "seal":
			sim.give_item(id)
		"tool":
			sim.skies.k.bought.append(id)
			t.cart_bought.append(id)
			t.cart.erase(id)
		"trinket":
			sim.s.trinkets.append(id)
			t.cart_bought.append(id)
			t.cart.erase(id)
			sim.recalc()
	sim.event.emit("bought", {"name": item_name(id)})
	return true


# --- Bink's Errands -------------------------------------------------------------------

func errand_def(id: String) -> Dictionary:
	for d: Dictionary in cfg.errands:
		if d.id == id:
			return d
	return {}


## An errand with a "need" (a stat that must be 1 or more) is there once that holds: this is
## what brings its Lesson due. One with an "unlock" also waits its turn in the line of unlocks.
func errand_ready(d: Dictionary) -> bool:
	return not d.is_empty() and (not d.has("need") or sim.stat_of(String(d.need)) >= 1.0)


func errand_open(d: Dictionary) -> bool:
	return errand_ready(d) and (not d.has("unlock") or sim.pace.may_open(String(d.unlock)))


## The errands Bink can be sent on now.
func errands() -> Array:
	return cfg.errands.filter(errand_open)


func send(id: String) -> bool:
	var d := errand_def(id)
	if d.is_empty() or not t.errand.is_empty() or not market_open() or not errand_open(d):
		return false
	t.errand = {"id": id, "left": float(d.hours) * 3600.0}
	sim.hands.note_errand(id)
	sim.event.emit("errand_out", {"name": d.name})
	return true


func errand_left() -> float:
	return float(t.errand.get("left", 0.0))


## Errands keep going while the game is closed.
func _tick_errand(dt: float) -> void:
	if t.errand.is_empty():
		return
	t.errand.left = float(t.errand.left) - dt
	if float(t.errand.left) > 0.0:
		return
	var d := errand_def(t.errand.id)
	t.errand = {}
	t.errands_done = int(t.errands_done) + 1
	var got := {}
	var p := sim.rng.randi_range(int(d.pennies[0]), int(d.pennies[1]))
	add_pennies(p)
	got.pennies = p
	if d.get("demand", false):
		t.demand = float(cfg.demand_mul)
		t.demand_season = int(sim.s.seasons_seen)
		got.demand = true
	if d.has("item"):
		var id: String = d.item[sim.rng.randi() % d.item.size()]
		sim.give_item(id)
		got.item = sim.bal.items[id].name
	if d.has("cuttings"):
		var n := sim.rng.randi_range(int(d.cuttings[0]), int(d.cuttings[1]))
		sim.s.items.graft_cutting = int(sim.s.items.get("graft_cutting", 0)) + n
		got.cuttings = n
		if sim.rng.randf() < float(d.get("trinket_chance", 0.0)):
			sim.give_box("copper", false)
			got.box = "copper"
	sim.event.emit("errand_back", {"name": d.name, "got": got})


# --- Seasonal Trials ------------------------------------------------------------------

## One Trial a Year, with Bronze, Silver and Gold. Targets grow with each Year met.
func _tick_trial() -> void:
	if int(t.trial_year) == year():
		return
	if not t.trial.is_empty():
		_close_trial()
	t.trial_year = year()
	var pool: Array = cfg.trials
	var d: Dictionary = pool[year() % pool.size()]
	t.trial = {"id": d.id, "start": sim.stat_of(d.stat), "best": 0, "scale": pow(float(cfg.trial_scale), int(t.trials_won))}


func trial_def() -> Dictionary:
	for d: Dictionary in cfg.trials:
		if not t.trial.is_empty() and d.id == t.trial.id:
			return d
	return {}


func trial_target(tier: int) -> float:
	return ceilf(float(trial_def().tiers[tier]) * float(t.trial.scale))


func trial_done() -> float:
	var d := trial_def()
	return 0.0 if d.is_empty() else sim.stat_of(d.stat) - float(t.trial.start)


## 0 for none yet, then 1 Bronze, 2 Silver, 3 Gold.
func trial_tier() -> int:
	if t.trial.is_empty():
		return 0
	var n := 0
	for i in 3:
		if trial_done() >= trial_target(i):
			n = i + 1
	return n


func _close_trial() -> void:
	var d := trial_def()
	var tier := trial_tier()
	t.trial = {}
	if tier <= 0 or d.is_empty():
		return
	# A medal: a small boost for good to the Trial's Yield.
	t.trials_won = int(t.trials_won) + 1
	var k: String = d.fx
	t.medals[k] = float(t.medals.get(k, 1.0)) * float(cfg.trial_fx[tier - 1])
	sim.recalc()
	if tier == 3:
		sim.give_box("copper", false)
	sim.event.emit("trial", {"text": d.text, "tier": tier})


# --- The Harvest Fair ------------------------------------------------------------------

## The first autumn after Marrow arrives, and every autumn after.
func fair_open() -> bool:
	return "marrow" in sim.s.lessons and sim.season() == "autumn" and sim.pace.may_open("fair")


func enter_fair(i: int) -> bool:
	if not fair_open() or i < 0 or i >= t.fruit.size() or int(t.fair_year) == year():
		return false
	if not t.fair_entry.is_empty():
		t.fruit.append(t.fair_entry)
	t.fair_entry = t.fruit.pop_at(i)
	return true


func fair_score(f: Dictionary) -> float:
	return sim.skies.value(f.marks) * (1.0 + 0.25 * f.marks.size())


## What the villagers' best entries score this Year, best first.
func rivals() -> Array:
	# The villagers get better each Year, but only so far within an act.
	var base := float(cfg.fair_base) * pow(float(cfg.fair_growth), mini(int(t.fairs), 4 + 3 * (sim.act() - 1)))
	return [base * 2.0, base * 1.3, base]


## Judged when autumn ends.
func _tick_fair() -> void:
	if t.fair_entry.is_empty() or sim.season() == "autumn" or int(t.fair_year) == year():
		return
	var score := fair_score(t.fair_entry)
	var r := rivals()
	var place := 3
	for i in 3:
		if score >= float(r[i]):
			place = i
			break
	t.fair_entry = {}
	t.fair_year = year()
	t.fairs = int(t.fairs) + 1
	var ribbon: String = ["Gold", "Silver", "Bronze", ""][place]
	if ribbon != "":
		t.ribbons.append(ribbon)
		sim.give_box(["brass", "copper", "tin"][place], false)
		sim.grow_roots("marrow", 3 - place)
	sim.event.emit("fair", {"ribbon": ribbon, "score": score})
