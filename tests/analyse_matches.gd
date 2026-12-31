extends SceneTree
## Match-size analysis: how often are 4/5-matches available and made?
## Run: godot --headless --script tests/analyse_matches.gd -- <config 0-5> <greedy|random>
## (Ignores the v4.16 one-extra-turn cap: "longest" shows uncapped chains.)

const TURNS := 1500

func _settle(grid: Array, rng: RandomNumberGenerator) -> Dictionary:
	# Resolve cascades like the game: first wave decides the extra turn;
	# 4+ groups leave a relic seed. Returns stats.
	var first_big := 0
	var casc_big := 0
	var waves := 0
	var five := false
	while true:
		var m := Board.find_matches(grid)
		if m["cells"].is_empty():
			break
		waves += 1
		var seeds := {}
		for g in m["groups"]:
			if g["size"] >= 4:
				if waves == 1:
					first_big = maxi(first_big, g["size"])
				else:
					casc_big = maxi(casc_big, g["size"])
				if g["size"] >= 5:
					five = true
				seeds[g["cells"][g["cells"].size() / 2]] = g["type"] + (20 if g["size"] >= 5 else 10)
		for c in m["cells"]:
			grid[c] = seeds[c] if seeds.has(c) else Board.EMPTY
		var ng := Board.apply_gravity(grid, rng)
		for i in range(64):
			grid[i] = ng[i]
	return {"first": first_big, "casc": casc_big, "waves": waves, "five": five}

func _swap(grid: Array, mv: Vector2i) -> Array:
	var c := grid.duplicate()
	var t = c[mv.x]
	c[mv.x] = c[mv.y]
	c[mv.y] = t
	return c

func _best_size(grid: Array, mv: Vector2i) -> int:
	var m := Board.find_matches(_swap(grid, mv))
	var b := 0
	for g in m["groups"]:
		b = maxi(b, g["size"])
	return b

func run(label: String, w: Array, policy: String) -> void:
	Board.active_weights = w
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var grid := Board.new_board(rng)
	var avail4 := 0
	var avail5 := 0
	var made4 := 0
	var made5 := 0
	var casc4 := 0
	var any4 := 0
	var moves_total := 0
	var moves4 := 0
	var waves_total := 0
	var chain := 0
	var max_chain := 0
	var chains: Array = []
	for t in range(TURNS):
		var moves := Board.legal_moves(grid)
		if moves.is_empty():
			grid = Board.new_board(rng)
			continue
		var sizes: Array = []
		var best := 0
		for mv in moves:
			var s := _best_size(grid, mv)
			sizes.append(s)
			best = maxi(best, s)
			if s >= 4:
				moves4 += 1
		moves_total += moves.size()
		if best >= 4:
			avail4 += 1
		if best >= 5:
			avail5 += 1
		var pick: Vector2i
		if policy == "greedy":
			var cands: Array = []
			for k in range(moves.size()):
				if sizes[k] == best:
					cands.append(moves[k])
			pick = cands[rng.randi_range(0, cands.size() - 1)]
		else:
			pick = moves[rng.randi_range(0, moves.size() - 1)]
		var g2 := _swap(grid, pick)
		var r := _settle(g2, rng)
		grid = g2
		waves_total += r["waves"]
		if r["first"] >= 4:
			made4 += 1
			chain += 1
		else:
			if chain > 0:
				chains.append(chain)
			chain = 0
		max_chain = maxi(max_chain, chain)
		if r["first"] >= 5:
			made5 += 1
		if r["casc"] >= 4:
			casc4 += 1
		if r["first"] >= 4 or r["casc"] >= 4:
			any4 += 1
	var long_chains := 0
	for c in chains:
		if c >= 2:
			long_chains += 1
	print("%-34s %-6s | 4+ avail %5.1f%% | 5 avail %5.1f%% | 4+ moves %4.1f%% of legal | EXTRA TURN %5.1f%% | 5-match %4.1f%% | cascade 4+ %4.1f%% | any relic %5.1f%% | waves/turn %.2f | runs of 2+ extra: %d, longest %d" % [
		label, policy, 100.0 * avail4 / TURNS, 100.0 * avail5 / TURNS, 100.0 * moves4 / maxf(1, moves_total),
		100.0 * made4 / TURNS, 100.0 * made5 / TURNS, 100.0 * casc4 / TURNS, 100.0 * any4 / TURNS,
		float(waves_total) / TURNS, long_chains, max_chain])

func _init() -> void:
	var configs := [
		["v4.15 party of 3 (3 colours+shatter)", [28, 28, 28, 0, 0, 13, 3]],
		["all 5 colours (pre-v1.1)", [17, 17, 17, 17, 16, 13, 3]],
		["party 3, no wild", [29, 29, 29, 0, 0, 13, 0]],
		["party 3 + 1 bench colour", [21, 21, 21, 21, 0, 13, 3]],
		["v4.16 party 3 + benched colours at 9", [22, 22, 22, 9, 9, 13, 3]],
		["party 3 + 2 bench colours", [19, 19, 19, 14, 13, 13, 3]],
	]
	var ua := OS.get_cmdline_user_args()
	var ci := int(ua[0]) if ua.size() > 0 else 0
	var pol: String = ua[1] if ua.size() > 1 else "greedy"
	run(configs[ci][0], configs[ci][1], pol)
	quit()
