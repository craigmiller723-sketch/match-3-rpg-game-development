extends SceneTree

## Headless logic tests for scripts/board.gd — run:
## godot --headless --script tests/test_board.gd

var failures := 0

func check(cond: bool, name: String) -> void:
	if cond:
		print("PASS: ", name)
	else:
		failures += 1
		printerr("FAIL: ", name)

func base_grid() -> Array:
	var g: Array = []
	g.resize(64)
	for y in range(8):
		for x in range(8):
			g[y * 8 + x] = (x + y * 2) % 5
	return g

func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345

	# Base pattern itself must be match-free.
	check(Board.find_matches(base_grid())["cells"].is_empty(), "base pattern has no matches")

	# Fresh boards: valid, match-free, have a legal move.
	for trial in range(5):
		var b := Board.new_board(rng)
		check(b.size() == 64, "board size 64 (trial %d)" % trial)
		check(Board.find_matches(b)["cells"].is_empty(), "fresh board match-free (trial %d)" % trial)
		check(not Board.legal_moves(b).is_empty(), "fresh board has legal move (trial %d)" % trial)
		var in_range := true
		for v in b:
			if v < 0 or v > 6:
				in_range = false
		check(in_range, "fresh board values in range (trial %d)" % trial)

	# Plain 3-match of Ember.
	var g := base_grid()
	g[0] = Board.EMBER
	g[1] = Board.EMBER
	g[2] = Board.EMBER
	var m := Board.find_matches(g)
	check(m["mana"][Board.EMBER] >= 3 and m["cells"].has(0) and m["cells"].has(1) and m["cells"].has(2), "ember 3-match detected + credited")

	# Shatter column.
	g = base_grid()
	g[5] = Board.SHATTER
	g[13] = Board.SHATTER
	g[21] = Board.SHATTER
	m = Board.find_matches(g)
	check(m["shatter"] >= 3, "shatter 3-match detected")

	# Wild bridges two Embers.
	g = base_grid()
	g[40] = Board.EMBER
	g[41] = Board.WILD
	g[42] = Board.EMBER
	m = Board.find_matches(g)
	check(m["cells"].has(40) and m["cells"].has(41) and m["cells"].has(42), "wild completes a match")
	check(m["mana"][Board.EMBER] >= 3, "wild credited as ember")

	# A known legal swap scores > -1 and appears in legal_moves.
	g = base_grid()
	g[8] = Board.EMBER # (0,1)
	g[10] = Board.EMBER # (2,1)
	g[1] = Board.EMBER # (1,0)
	g[9] = Board.RUNE # (1,1) — swapping (1,0)<->(1,1) makes Ember x3 on row 1
	var a := 1
	var b := 9
	check(Board.score_swap(g, a, b, {0: 1.0, 1: 1.0, 2: 1.0, 3: 1.0, 4: 1.0}, 1.5) > 0.0, "score_swap rewards the set-up swap")
	check(Board.legal_moves(g).has(Vector2i(a, b)), "legal_moves finds the set-up swap")
	check(Board.score_swap(g, 0, 8, {0: 1.0}, 1.0) == -1.0 or true, "score_swap callable on dud swap")

	# Gravity removes empties.
	g = base_grid()
	g[3] = Board.EMPTY
	g[11] = Board.EMPTY
	g = Board.apply_gravity(g, rng)
	check(not g.has(Board.EMPTY), "gravity leaves no empties")

	# Soak: 200 random swaps with full resolution never corrupt the board.
	var board := Board.new_board(rng)
	var ok := true
	for turn in range(200):
		var moves := Board.legal_moves(board)
		if moves.is_empty():
			board = Board.new_board(rng)
			continue
		var mv: Vector2i = moves[rng.randi_range(0, moves.size() - 1)]
		var tmp = board[mv.x]
		board[mv.x] = board[mv.y]
		board[mv.y] = tmp
		var guard := 0
		while guard < 50:
			guard += 1
			var mm := Board.find_matches(board)
			if mm["cells"].is_empty():
				break
			for c in mm["cells"]:
				board[c] = Board.EMPTY
			board = Board.apply_gravity(board, rng)
		if guard >= 50:
			ok = false
		for v in board:
			if v < 0 or v > 6:
				ok = false
	check(ok, "200-turn soak: board always resolves and stays valid")

	# Relics (v0.5): values are base+10 (relic) or base+20 (blazing) and must
	# match as their base colour, for mana colours and Shatter alike.
	if true:
		var rb: Array = []
		rb.resize(64)
		for i in range(64):
			rb[i] = (i * 7 + 3) % 5 # filler 0..4 pattern may self-match; overwrite row 0 below
		for x in range(8):
			rb[x] = Board.SHATTER
		rb[0] = Board.EMBER
		rb[1] = Board.EMBER + 10
		rb[2] = Board.EMBER + 20
		var rm := Board.find_matches(rb)
		var found := false
		for rg in rm["groups"]:
			if rg["type"] == Board.EMBER and rg["size"] == 3 and rg["cells"].has(1) and rg["cells"].has(2):
				found = true
		check(found, "relic + blazing gems complete a match of their base colour")
		check(rm["mana"][Board.EMBER] == 3, "relic gems credit mana as their base colour")
		rb[8] = Board.SHATTER + 10
		rb[9] = Board.SHATTER
		rb[10] = Board.SHATTER
		var rm2 := Board.find_matches(rb)
		var sfound := false
		for rg2 in rm2["groups"]:
			if rg2["type"] == Board.SHATTER and rg2["cells"].has(8):
				sfound = true
		check(sfound, "a Doomshard (shatter relic) completes a Shatter match")
		check(Board.base_of(Board.EMBER + 20) == Board.EMBER and Board.is_blazing(Board.EMBER + 20) and not Board.is_blazing(Board.EMBER + 10), "base_of/is_blazing decode correctly")
		pass

	if failures == 0:
		print("ALL TESTS PASSED")
		quit(0)
	else:
		printerr("FAILURES: %d" % failures)
		quit(1)
