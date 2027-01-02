class_name Tale
## The story's hidden numbers: what the Keeper's replies add up to, which Turning Points are
## behind them, and the ending they lead to. Nothing here is ever shown as a number. The
## fields are plain keys of sim.s (docs/script/README.md, "What the game saves"); the rules
## for the ending are the table in docs/script/endings.md. Contract: docs/act2-interfaces.md.

const MOST := {"overwind": 13, "bink_trust": 5}   ## no reply takes a tally past these
const WARNINGS := [3, 5, 7]                       ## Bink speaks once as Overwind first reaches each

var sim: Sim


func _init(owner: Sim) -> void:
	sim = owner
	# An orchard from before Turning Points were counted has answered the first already.
	if sim.s.answers.has("tp1") and not tp_done(1):
		sim.s.tps.append(1)
	# A saved list comes back as 1.0, 2.0: keep one whole number for each (before 0.1.2.03 a
	# "1" was added on every load).
	var seen: Array = []
	for n in sim.s.tps:
		if not int(n) in seen:
			seen.append(int(n))
	sim.s.tps = seen


func tps() -> Array:
	return sim.s.tps


func tp_done(n: int) -> bool:
	return n in tps() or float(n) in tps()


## Was this reply ever given? (Replies are known by their "flag".)
func flag(name: String) -> bool:
	return name in sim.s.answers.values()


func value(name: String) -> Variant:
	return sim.s.get(name, 0)


## Called by Sim.answer() once a reply is stored. `of` is the talk it answers.
func answered(reply: Dictionary, of: Dictionary) -> void:
	for k: String in reply.get("set", {}):
		sim.s[k] = reply.set[k]
	if of.get("warm_ask", false):
		sim.s.warm_asked = int(sim.s.warm_asked) + 1
		if reply.get("warm", false):
			sim.s.warm = int(sim.s.warm) + 1
	for k: String in MOST:
		sim.s[k] = clampi(int(sim.s.get(k, 0)), 0, int(MOST[k]))
	if of.has("tp") and not tp_done(int(of.tp)):
		sim.s.tps.append(int(of.tp))
		sim.event.emit("turning_point", {"n": int(of.tp), "flag": String(reply.get("flag", ""))})


## Half or more of Ottilie's pages were answered warmly.
func warm_half() -> bool:
	return int(sim.s.warm_asked) > 0 and int(sim.s.warm) * 2 >= int(sim.s.warm_asked)


## The id of the warning Bink owes for the Overwind reached ("overwind_3"), or "". Each is
## said once; told() marks it said.
func overwind_line() -> String:
	for n: int in WARNINGS:
		if int(sim.s.overwind) >= n and not ("overwind_%d" % n) in sim.s.lessons:
			return "overwind_%d" % n
	return ""


## Whether "One more turn" is offered at the Plea.
func one_more_turn_offered() -> bool:
	return int(sim.s.overwind) >= 5


## Which ending plays, given the reply at Ottilie's Plea: "one_more_turn", "come_and_see" or
## anything else. The first row that fits, in the order of docs/script/endings.md.
func ending(plea: String) -> String:
	var s := sim.s
	var come := plea == "come_and_see"
	if plea == "one_more_turn" and one_more_turn_offered():
		return "one_more_turn"
	if come and int(s.overwind) <= 2 and int(s.ledger_valley) == 2 and int(s.ledger_hesk) == 1 \
			and int(s.warden_broken) == 0 and int(s.bink_trust) >= 2 and String(s.hesk_fate) != "condemned" and warm_half():
		return "a_real_winter"
	if int(s.ledger_valley) == 0:
		return "the_kept_secret"
	if int(s.overwind) >= 3 and not warm_half():
		return "the_long_way_up"
	if come and warm_half():
		return "come_and_see_it_with_me"
	return "first_snow"


## One condition of a line's or reply's "if": "page:<id>", "flag:<name>", "not:<name>",
## "tp:<n>", "<field>>=<n>", "<field><=<n>", "<field>=<value>", or a bare flag.
func holds(want: String) -> bool:
	if want.begins_with("page:"):
		return want.trim_prefix("page:") in sim.s.pages
	if want.begins_with("flag:"):
		return flag(want.trim_prefix("flag:"))
	if want.begins_with("not:"):
		return not holds(want.trim_prefix("not:"))
	if want.begins_with("tp:"):
		return tp_done(int(want.trim_prefix("tp:")))
	for op: String in [">=", "<=", "="]:
		if want.contains(op):
			var p := want.split(op, true, 1)
			var have: Variant = sim.s.get(p[0], sim.stat_of(p[0]) if not sim.s.has(p[0]) else 0)
			if op == "=":
				return str(have) == p[1] or (p[1].is_valid_float() and (have is int or have is float) and is_equal_approx(float(have), float(p[1])))
			var n := float(have) if have is int or have is float else 0.0
			return n >= float(p[1]) if op == ">=" else n <= float(p[1])
	return flag(want)
