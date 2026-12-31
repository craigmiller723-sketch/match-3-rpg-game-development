class_name Board
extends RefCounted

## Pure match-3 board logic for Everwood: Singing Stones (M0).
## Grid is a flat Array[int], 8x8, index = y*8 + x. -1 = empty (during resolution).
## Types: 0 Ember, 1 Leaf, 2 Rune, 3 Dawn, 4 Shadow, 5 Shatter, 6 Wild (Singing Stone).

const SIZE := 8
const CELLS := 64
const EMBER := 0
const LEAF := 1
const RUNE := 2
const DAWN := 3
const SHADOW := 4
const SHATTER := 5
const WILD := 6
const EMPTY := -1

## Relic encoding (v0.5): a matched 4/5 leaves a Relic on the board — stored
## as base type + 10, or + 20 for a "blazing" relic born of a 5-match.
## Relics match as their base colour everywhere.
static func base_of(t: int) -> int:
	if t >= 20:
		return t - 20
	if t >= 10:
		return t - 10
	return t

static func is_relic(t: int) -> bool:
	return t >= 10

static func is_blazing(t: int) -> bool:
	return t >= 20

const WEIGHTS := [17, 17, 17, 17, 16, 13, 3] # sums to 100; wild is rare

## Live spawn weights. The party-pick screen zeroes the benched companion's
## colour and redistributes its share (see main._apply_party). Defaults to
## WEIGHTS, which is what the tests exercise.
static var active_weights: Array = [17, 17, 17, 17, 16, 13, 3]

static func rand_type(rng: RandomNumberGenerator) -> int:
	var total := 0
	for t in range(7):
		total += active_weights[t]
	var roll := rng.randi_range(0, total - 1)
	var acc := 0
	for t in range(7):
		acc += active_weights[t]
		if roll < acc:
			return t
	return EMBER

static func idx(x: int, y: int) -> int:
	return y * SIZE + x

static func new_board(rng: RandomNumberGenerator) -> Array:
	var grid: Array = []
	grid.resize(CELLS)
	for i in range(CELLS):
		grid[i] = rand_type(rng)
	# Clear any starting matches by re-rolling matched cells.
	for _pass in range(300):
		var m := find_matches(grid)
		if m["cells"].is_empty():
			break
		for c in m["cells"]:
			grid[c] = rand_type(rng)
	# A fresh board must offer at least one legal move.
	if legal_moves(grid).is_empty():
		return new_board(rng)
	return grid

## Returns {cells: Array[int] matched indices, groups: Array of {type, cells, size},
## mana: Dictionary type->count credited, shatter: int}
static func find_matches(grid: Array) -> Dictionary:
	var matched := {}
	var groups: Array = []
	var mana := {EMBER: 0, LEAF: 0, RUNE: 0, DAWN: 0, SHADOW: 0}
	var wild_credited := {}
	# Mana colours: wild counts as any mana colour (never as Shatter).
	for colour in range(5):
		var lines: Array = []
		for y in range(SIZE):
			var row: Array = []
			for x in range(SIZE):
				row.append(idx(x, y))
			lines.append(row)
		for x in range(SIZE):
			var col: Array = []
			for y in range(SIZE):
				col.append(idx(x, y))
			lines.append(col)
		for line in lines:
			var run: Array = []
			for cell in line:
				var v: int = grid[cell]
				if base_of(v) == colour or v == WILD:
					run.append(cell)
				else:
					if run.size() >= 3:
						groups.append({"type": colour, "cells": run.duplicate(), "size": run.size()})
					run = []
			if run.size() >= 3:
				groups.append({"type": colour, "cells": run.duplicate(), "size": run.size()})
	# Shatter runs: shatter only.
	var shatter_count := 0
	var slines: Array = []
	for y in range(SIZE):
		var row: Array = []
		for x in range(SIZE):
			row.append(idx(x, y))
		slines.append(row)
	for x in range(SIZE):
		var col: Array = []
		for y in range(SIZE):
			col.append(idx(x, y))
		slines.append(col)
	for line in slines:
		var run: Array = []
		for cell in line:
			if base_of(grid[cell]) == SHATTER:
				run.append(cell)
			else:
				if run.size() >= 3:
					groups.append({"type": SHATTER, "cells": run.duplicate(), "size": run.size()})
				run = []
		if run.size() >= 3:
			groups.append({"type": SHATTER, "cells": run.duplicate(), "size": run.size()})
	# Tally.
	for g in groups:
		for cell in g["cells"]:
			matched[cell] = true
			if g["type"] == SHATTER:
				shatter_count += 1
			elif grid[cell] == WILD:
				if not wild_credited.has(cell):
					wild_credited[cell] = true
					mana[g["type"]] += 1
			else:
				mana[g["type"]] += 1
	return {"cells": matched.keys(), "groups": groups, "mana": mana, "shatter": shatter_count}

static func legal_moves(grid: Array) -> Array:
	var moves: Array = []
	for y in range(SIZE):
		for x in range(SIZE):
			var neighbours: Array[Vector2i] = []
			if x + 1 < SIZE:
				neighbours.append(Vector2i(x + 1, y))
			if y + 1 < SIZE:
				neighbours.append(Vector2i(x, y + 1))
			for n in neighbours:
				var a := idx(x, y)
				var b := idx(n.x, n.y)
				if grid[a] == grid[b]:
					continue
				var copy := grid.duplicate()
				var tmp = copy[a]
				copy[a] = copy[b]
				copy[b] = tmp
				if not find_matches(copy)["cells"].is_empty():
					moves.append(Vector2i(a, b))
	return moves

## Score a swap for an actor who values mana by `weights` (Dictionary type->float)
## and Shatter by shatter_w. Returns -1.0 if the swap makes no match.
static func score_swap(grid: Array, a: int, b: int, weights: Dictionary, shatter_w: float) -> float:
	var copy := grid.duplicate()
	var tmp = copy[a]
	copy[a] = copy[b]
	copy[b] = tmp
	var m := find_matches(copy)
	if m["cells"].is_empty():
		return -1.0
	var score := 0.0
	for t in m["mana"].keys():
		score += float(m["mana"][t]) * float(weights.get(t, 0.3))
	score += float(m["shatter"]) * shatter_w
	for g in m["groups"]:
		if g["size"] == 4:
			score += 6.0 # extra turn is valuable
		elif g["size"] >= 5:
			score += 12.0
	return score

static func apply_gravity(grid: Array, rng: RandomNumberGenerator) -> Array:
	var out := grid.duplicate()
	for x in range(SIZE):
		var stack: Array = []
		for y in range(SIZE - 1, -1, -1):
			var v: int = out[idx(x, y)]
			if v != EMPTY:
				stack.append(v)
		var write_y := SIZE - 1
		for v in stack:
			out[idx(x, write_y)] = v
			write_y -= 1
		while write_y >= 0:
			out[idx(x, write_y)] = rand_type(rng)
			write_y -= 1
	return out
