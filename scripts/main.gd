extends Control

## Everwood: Singing Stones — M0 battle prototype (v0.3, Animation Pass)
## ONE battle: all 5 companions (test party, so every colour is in play)
## vs the Animated Armour from the Entrance Hall. Shared 8x8 board,
## party mana pools by colour, 3 spells per hero, enemy AI on the same board.
## v0.3: painted gem sprites (Craig-approved set) on an animated gem-node
## view — tweened swaps, pop + particles, animated gravity. board.gd logic
## is unchanged from v0.1/v0.2.

const VERSION := "M5 v4.23 — Stone Buttons"

const CNAME := {0: "Ember", 1: "Leaf", 2: "Rune", 3: "Dawn", 4: "Shadow", 5: "Shatter", 6: "Wild"}
const CHEX := {0: "#ff8a5c", 1: "#7dd87d", 2: "#6ab0ff", 3: "#ffd94d", 4: "#c39aff", 5: "#b9bec9", 6: "#ffffff"}
const STONE_TEX: Texture2D = preload("res://art/ui/stone_tablet.png")
# v4.7 fantasy UI (SpriteCook sheet art-src/spritecook/ui_frames.png, cut by
# tools/slice_ui_art.py into compact 9-slice textures; margins below).
const UI_CARD: Texture2D = preload("res://art/ui/frame_card.png") # 9-slice 39
const UI_BOARD: Texture2D = preload("res://art/ui/frame_board.png") # 9-slice 39
const UI_BTN: Texture2D = preload("res://art/ui/frame_button.png") # 9-slice 24 x 15
const UI_BTN_LIT: Texture2D = preload("res://art/ui/frame_button_lit.png")
const UI_BTN_DULL: Texture2D = preload("res://art/ui/frame_button_dull.png")
const UI_BANNER: Texture2D = preload("res://art/ui/frame_banner.png") # 9-slice 38 x 18
const GEM_FILES := ["ember", "leaf", "rune", "dawn", "shadow", "shatter", "singing"]
const GEM_TINT := {0: Color("#ff7a5c"), 1: Color("#7dd87d"), 2: Color("#6db3ff"), 3: Color("#ffd94d"), 4: Color("#c792ff"), 5: Color("#f0f0f0"), 6: Color("#ffffff")}
const PITCH := 62 # cell 58 + gap 4
const CELL := 58
const DESIGN_SIZE := Vector2(1280, 720)
var world: Control # the whole 1280x720 stage, centred in the window (v0.6.1)
var border_rect: TextureRect # v4.17: the painted frame around the stage
const BORDER_SIZE := Vector2(1823, 1025) # art/ui/border_frame.jpg
const BORDER_OPENING := Vector2(273, 152) # where its opening starts (= stage top-left)

var rng := RandomNumberGenerator.new()
var grid: Array = []
var busy := false:
	set(v):
		busy = v
		# v4.6: the enemy's eye is only valid on a settled board — recompute
		# whenever the board settles (some paths clear busy without a refresh).
		if not v and is_inside_tree():
			_refresh_enemy_eye.call_deferred()
var battle_over := false
var selected := -1
var drag_from := -1 # v4.19: the stone a drag / swipe started on
var drag_start := Vector2.ZERO
var hint_cells: Array = []
var mana := {0: 0, 1: 0, 2: 0, 3: 0, 4: 0}
var enemy_mana := {Board.EMBER: 0, Board.RUNE: 0}
var ward := 0
var lantern_on := true
var heroes: Array = []
var party_idx: Array = [0, 1, 2] # roster indices in the field party (3 of 5, since v1.1)
var pick_root: Control
var pick_cards: Array = []
var pick_go: Button
var pick_warn: Label
var enemy := {}
var log_lines: Array = []

# --- M1: data-driven enemies + Chapter 1 flow ---
var enemy_title_label: Label
var enemy_sub_label: Label
var enemy_tex: TextureRect
var mode := "battle" # "battle" or "sing"
var wave_keys: Array = []
var wave_idx := 0
var sing_need := {}
var sing_got := {}
var current_node := {}
var node_idx := 0 # next unfinished chapter node
var chapter_started := false
var party_level := 1
var last_won := false
var map_root: Control
var map_rows: Array = []
var map_note: Label
# v4.15 Painted Map: a painting per chapter, stops pinned to landmarks.
var map_bg: TextureRect
var map_layer: Control
var map_plates: Array = []
var map_token: Control
var map_token_face: TextureRect
var map_token_pos := Vector2.ZERO
var map_token_tw: Tween
var map_phase := 0.0
var map_last := Vector2i(-1, -1) # (chapter, node_idx) the map last showed
var map_card: PanelContainer
var map_card_title: Label
var map_card_kind: Label
var map_card_blurb: Label
var map_card_go: Button
var map_card_idx := -1
var dlg_root: Control
var dlg_portrait: TextureRect
var dlg_name: Label
var dlg_text: Label
var dlg_queue: Array = []
var dlg_idx := 0
var dlg_done: Callable
var finale_root: Control
var flow_btn: Button
var party_btn: Button
var enemy_artwork := false
var chapter := 1
var map_title: Label
var map_sub: Label
var finale_title: Label
var finale_bg: TextureRect # v4.22: Chapter 5 ends on the far side
var finale_dim: ColorRect
var finale_text: Label
var finale_level: Label
var finale_btn: Button
var fx_layer: Control

# Enemy definitions (M1): feeds = mana colours the enemy banks from its
# own matches; abilities spend them. Colours: 0 Ember, 1 Leaf, 2 Rune,
# 3 Dawn, 4 Shadow.
const ENEMY_DEFS := {
	"wolves": {"name": "Dire Wolves", "sub": "Forest Road pack — driven down from the high valley, hungry and strange", "hp": 80, "img": "wolves", "feeds": [1, 4],
		"weights": {0: 0.15, 1: 1.3, 2: 0.15, 3: 0.15, 4: 1.1},
		"abilities": [
			{"name": "Bite", "colour": 1, "cost": 6, "kind": "dmg", "amount": 7, "verb": "The pack lunges — BITE"},
			{"name": "Hamstring", "colour": 4, "cost": 8, "kind": "dmg", "amount": 9, "verb": "A wolf darts in low — HAMSTRING"}]},
	"rats": {"name": "Giant Rats", "sub": "Cave vermin, bold as cats and twice as quick", "hp": 40, "img": "rats", "feeds": [0, 4],
		"weights": {0: 1.2, 1: 0.15, 2: 0.15, 3: 0.15, 4: 1.1},
		"abilities": [
			{"name": "Gnaw", "colour": 0, "cost": 5, "kind": "dmg", "amount": 5, "verb": "The rats swarm and GNAW"},
			{"name": "Swarm", "colour": 4, "cost": 8, "kind": "dmg", "amount": 8, "verb": "The swarm boils over the party — SWARM"}]},
	"bats": {"name": "Giant Bats", "sub": "They drop from the dark like falling cloaks", "hp": 48, "img": "bats", "feeds": [1, 2],
		"weights": {0: 0.15, 1: 1.2, 2: 1.1, 3: 0.15, 4: 0.15},
		"abilities": [
			{"name": "Dive", "colour": 1, "cost": 6, "kind": "dmg", "amount": 7, "verb": "A bat folds its wings — DIVE"},
			{"name": "Screech", "colour": 2, "cost": 7, "kind": "dmg", "amount": 6, "verb": "The cave rings with — SCREECH"}]},
	"armour": {"name": "Animated Armour", "sub": "Entrance Hall guardian · still following its last orders", "hp": 135, "img": "armour", "feeds": [0, 2],
		"weights": {0: 1.3, 1: 0.15, 2: 1.1, 3: 0.15, 4: 0.15},
		"abilities": [
			{"name": "Mend", "colour": 2, "cost": 10, "kind": "heal", "amount": 12, "min_missing": 14, "verb": "The Armour Mends itself — old Vaelith craft"},
			{"name": "Slam", "colour": 0, "cost": 7, "kind": "dmg", "amount": 8, "verb": "The Armour SLAMS"}]},
	"porter": {"name": "Porter Construct", "sub": "A keeper of the Works — still on its rounds", "hp": 115, "img": "porter", "feeds": [2, 4], "surge": {2: 1},
		"weights": {0: 0.15, 1: 0.15, 2: 1.2, 3: 0.15, 4: 1.2},
		"abilities": [
			{"name": "Re-Knit", "colour": 4, "cost": 9, "kind": "heal", "amount": 12, "min_missing": 14, "verb": "The Construct pauses to re-knit its frame"},
			{"name": "Hoist", "colour": 2, "cost": 7, "kind": "dmg", "amount": 9, "verb": "The Construct hoists a crate high — and lets go"},
			{"name": "Set Down", "colour": 4, "cost": 6, "kind": "dmg", "amount": 6, "verb": "The Construct sets its burden down — hard"}]},
	# The second niche held the captain (Craig, Nov 15: two identical
	# Armour fights back-to-back were boring). Bigger, ember-tinted, and
	# it feeds on three colours, so starving it is a real puzzle.
	"warden": {"name": "Warden Armour", "sub": "Captain of the niches — its seals burn red", "hp": 160, "img": "warden", "feeds": [0, 2, 4], "surge": {0: 1},
		"weights": {0: 1.3, 1: 0.15, 2: 1.1, 3: 0.15, 4: 0.9},
		"abilities": [
			{"name": "Mend", "colour": 2, "cost": 10, "kind": "heal", "amount": 14, "min_missing": 16, "verb": "The Warden Mends itself — ember seals flare"},
			{"name": "Slam", "colour": 0, "cost": 7, "kind": "dmg", "amount": 11, "verb": "The Warden SLAMS — the hall rings like a bell"},
			{"name": "Seal Brand", "colour": 4, "cost": 6, "kind": "dmg", "amount": 7, "verb": "The Warden brands with a burning seal"}]},
	# Chapter 3 (M3): the avenue's own servants.
	"hounds": {"name": "Stone Hounds", "sub": "The avenue's patrol — two of them, moving as one", "hp": 170, "img": "hounds", "feeds": [0, 4], "surge": {0: 1, 4: 1},
		"weights": {0: 1.2, 1: 0.2, 2: 0.2, 3: 0.2, 4: 1.0},
		"abilities": [
			{"name": "Pounce", "colour": 0, "cost": 6, "kind": "dmg", "amount": 9, "verb": "The hounds POUNCE as one"},
			{"name": "Throat-Bite", "colour": 4, "cost": 7, "kind": "dmg", "amount": 11, "verb": "One hound darts low, for the throat"}]},
	"custodian": {"name": "The Custodian", "sub": "Keeper of the toll — it is still collecting", "hp": 230, "img": "custodian", "feeds": [2, 3, 4], "surge": {4: 2},
		"weights": {0: 0.15, 1: 0.15, 2: 1.25, 3: 0.9, 4: 1.0},
		"abilities": [
			{"name": "Tithe", "colour": 3, "cost": 9, "kind": "heal", "amount": 18, "min_missing": 18, "verb": "The Custodian collects its Tithe — seals knit closed"},
			{"name": "Reckon", "colour": 2, "cost": 8, "kind": "dmg", "amount": 12, "verb": "The Custodian Reckons the account — in force"},
			{"name": "Toll Bell", "colour": 4, "cost": 7, "kind": "dmg", "amount": 9, "verb": "The Toll Bell tolls — the sound lands like a blow"}]},
	# Chapter 4 (v4.3): what the road sends ahead of itself, and the road
	# itself. Wisps heal on Leaf, so starving Leaf is the trick; the
	# Outrider is pure pressure; the Wayfarer feeds on three colours.
	"wisps": {"name": "Lamp Wisps", "sub": "Road-lamps come loose of their posts — still lighting the way", "hp": 130, "img": "wisps", "feeds": [1, 3], "surge": {3: 2},
		"weights": {0: 0.2, 1: 1.2, 2: 0.2, 3: 1.1, 4: 0.2},
		"abilities": [
			{"name": "Kindle", "colour": 1, "cost": 9, "kind": "heal", "amount": 14, "min_missing": 14, "verb": "The wisps Kindle — green flame knits their glass whole"},
			{"name": "Glare", "colour": 3, "cost": 6, "kind": "dmg", "amount": 9, "verb": "Every lantern flares at once — GLARE"}]},
	"outrider": {"name": "Bronze Outrider", "sub": "The road's herald — it rides ahead of what is coming", "hp": 200, "img": "outrider", "feeds": [0, 3], "surge": {0: 2},
		"weights": {0: 1.25, 1: 0.2, 2: 0.2, 3: 1.0, 4: 0.2},
		"abilities": [
			{"name": "Lance", "colour": 0, "cost": 7, "kind": "dmg", "amount": 12, "verb": "The Outrider lowers its lance — and CHARGES"},
			{"name": "Trample", "colour": 3, "cost": 9, "kind": "dmg", "amount": 14, "verb": "Bronze hooves come down — TRAMPLE"}]},
	"wayfarer": {"name": "The Wayfarer", "sub": "The road's last carrier — unhurried, enormous, and not stopping", "hp": 290, "img": "wayfarer", "feeds": [1, 2, 4], "surge": {1: 1}, # v4.16: Shadow falls again, so no Shadow surge
		"weights": {0: 0.15, 1: 1.0, 2: 1.2, 3: 0.15, 4: 1.1},
		"abilities": [
			{"name": "Overhaul", "colour": 2, "cost": 10, "kind": "heal", "amount": 18, "min_missing": 18, "verb": "The Wayfarer pauses to Overhaul — runes re-seat, plates close"},
			{"name": "Haul", "colour": 1, "cost": 8, "kind": "dmg", "amount": 13, "verb": "The Wayfarer shifts its load — the tunnel shakes — HAUL"},
			{"name": "Waybell", "colour": 4, "cost": 8, "kind": "dmg", "amount": 10, "verb": "The Waybell rings down the tunnel — the sound lands like a wall"}]},
	# Chapter 5 (v4.22): the far road. The Moths eat brass and heal on
	# Shadow; the Sentinel is the bridge itself and feeds on three colours.
	"moths": {"name": "Brass Moths", "sub": "They eat the road's cargo — and anything else made of brass", "hp": 200, "img": "moths", "feeds": [3, 4], "surge": {4: 2},
		"weights": {0: 0.2, 1: 0.2, 2: 0.2, 3: 1.1, 4: 1.25},
		"abilities": [
			{"name": "Gorge", "colour": 4, "cost": 9, "kind": "heal", "amount": 14, "min_missing": 14, "verb": "The moths Gorge on cargo brass — torn wings knit whole"},
			{"name": "Corrode", "colour": 3, "cost": 7, "kind": "dmg", "amount": 12, "verb": "The moths settle on blade and buckle — CORRODE"},
			{"name": "Dust Storm", "colour": 4, "cost": 6, "kind": "dmg", "amount": 9, "verb": "Wingbeats fill the tunnel with stinging rust — DUST STORM"}]},
	"sentinel": {"name": "The Span Sentinel", "sub": "Built into the bridge — it decides who crosses", "hp": 290, "img": "sentinel", "feeds": [0, 1, 3], "surge": {3: 1},
		"weights": {0: 1.1, 1: 1.1, 2: 0.15, 3: 1.0, 4: 0.15},
		"abilities": [
			{"name": "Rebuild", "colour": 1, "cost": 10, "kind": "heal", "amount": 16, "min_missing": 18, "verb": "Stones climb the Sentinel's arm from the parapet — it Rebuilds"},
			{"name": "Stonefist", "colour": 0, "cost": 8, "kind": "dmg", "amount": 12, "verb": "The Sentinel's fist comes down on the span — STONEFIST"},
			{"name": "Rune Flare", "colour": 3, "cost": 9, "kind": "dmg", "amount": 11, "verb": "The runes on its chest flare in three colours at once — RUNE FLARE"}]},
}

const NODES := [
	{"id": "everwood", "title": "Everwood", "kind": "story", "blurb": "The council, the bell, and a child's impossible story."},
	{"id": "road", "title": "Forest Road", "kind": "battle", "waves": ["wolves"], "blurb": "Something has driven the wolves down to the road."},
	{"id": "cave", "title": "The Cave", "kind": "battle", "waves": ["rats", "bats"], "blurb": "Wren's way in. It is not empty."},
	{"id": "hall", "title": "Entrance Hall", "kind": "battle", "waves": ["armour"], "blurb": "A guardian still holds its post after a hundred years."},
	{"id": "door", "title": "The Sealed Door", "kind": "sing", "finale": true, "blurb": "It is listening. Sing back."},
]

const CH2_NODES := [
	{"id": "town2", "title": "Everwood — The Second Charge", "kind": "story", "blurb": "The council argues. Maera charges. Open nothing else."},
	{"id": "niches", "title": "The Niche Guards", "kind": "battle", "waves": ["armour", "warden"], "blurb": "The dormant Armours wake — and the second niche held their captain."},
	{"id": "works", "title": "The Keeping Rooms", "kind": "battle", "waves": ["porter", "porter"], "blurb": "Something in the Works is still doing its rounds."},
	{"id": "ward", "title": "The Ward Glyph", "kind": "sing", "blurb": "A knot, not a lock. Unwind it gently.", "sing_img": "ward", "sing_enemy": "The Ward Glyph", "sing_name": "THE WARD GLYPH", "sing_sub": "It hums in your party's colours — unwind it gently, the Vaelith way", "sing_bar": "The ward unravels", "sing_log": "The ward hums in your party's colours: %s. Unwind it with those — Shatter is only noise here.", "sing_banner": "THE WARD UNRAVELS", "sing_header": "UNWIND THE WARD — no enemy here, only the song", "sing_winlog": "The glyph sighs open. Beyond: the vault, and a hundred years of kept promises."},
	{"id": "vault", "title": "The Seed Vault", "kind": "story", "finale": true, "blurb": "What the Vaelith kept. And for whom."},
]

const CH3_NODES := [
	{"id": "town3", "title": "Everwood — The Third Charge", "kind": "story", "blurb": "Maera has had her day with the name. Now she spends it."},
	{"id": "avenue", "title": "The Avenue of Lamps", "kind": "battle", "waves": ["hounds"], "blurb": "The road's patrol is awake, and it herds as much as it hunts."},
	{"id": "toll", "title": "The Toll House", "kind": "battle", "waves": ["custodian"], "blurb": "The toll is a name presented. The keeper is still collecting."},
	{"id": "choir", "title": "The Chime Arch", "kind": "sing", "blurb": "The road was an instrument. Sing your names into it.", "sing_img": "choir", "sing_enemy": "The Chime Arch", "sing_name": "THE CHIME ARCH", "sing_sub": "It hums in your party's colours — sing your names into the register", "sing_bar": "The arch takes the song", "sing_log": "The arch hums in your party's colours: %s. Sing those — Shatter is only noise here.", "sing_banner": "THE ARCH REMEMBERS YOU", "sing_header": "SING TO THE ARCH — no enemy here, only the register", "sing_winlog": "The arch answers chord by chord. Far below, the Terminus gate wakes at the sound of new names."},
	{"id": "terminus", "title": "The Terminus", "kind": "story", "finale": true, "blurb": "Where the road ends. Or doesn't."},
]

const CH4_NODES := [
	{"id": "town4", "title": "Everwood — The Fourth Charge", "kind": "story", "blurb": "Something is coming up the road. Maera means to meet it."},
	{"id": "gate", "title": "Beyond the Gate", "kind": "battle", "waves": ["wisps", "outrider"], "blurb": "The lamps have left their posts. Something rides ahead of them."},
	{"id": "wayfarer", "title": "The Wayfarer", "kind": "battle", "waves": ["wayfarer"], "blurb": "Unhurried, enormous, and on its last route."},
	{"id": "hold", "title": "The Sealed Hold", "kind": "sing", "blurb": "Five rings, five colours, keyed to the names in the arch.", "sing_img": "hold", "sing_enemy": "The Sealed Hold", "sing_name": "THE SEALED HOLD", "sing_sub": "Its rings hum in your party's colours — the names the arch remembers", "sing_bar": "The rings turn", "sing_log": "The hold's rings hum in your party's colours: %s. Sing those — Shatter is only noise here.", "sing_banner": "THE HOLD OPENS", "sing_header": "OPEN THE HOLD — no enemy here, only your names", "sing_winlog": "Ring by ring, the hatch turns. Inside: a hundred years of mail."},
	{"id": "letters", "title": "The Return Manifest", "kind": "story", "finale": true, "blurb": "What the road carried back."},
]

const CH5_NODES := [
	{"id": "town5", "title": "Everwood — The Fifth Charge", "kind": "story", "blurb": "Everwood has mail to answer. The Wayfarer takes passengers."},
	{"id": "deep", "title": "The Long Dark", "kind": "battle", "waves": ["moths"], "blurb": "Something is eating the cargo."},
	{"id": "span", "title": "The Great Span", "kind": "battle", "waves": ["sentinel"], "blurb": "A bridge over nothing, and the bridge is awake."},
	{"id": "fargate", "title": "The Far Gate", "kind": "sing", "blurb": "Five rings, and daylight in the seams.", "sing_img": "fargate", "sing_enemy": "The Far Gate", "sing_name": "THE FAR GATE", "sing_sub": "Its rings hum in your party's colours — the road knows your names now", "sing_bar": "The gate wakes", "sing_log": "The far gate hums in your party's colours: %s. Sing those — Shatter is only noise here.", "sing_banner": "THE FAR GATE OPENS", "sing_header": "OPEN THE FAR GATE — no enemy here, only your names", "sing_winlog": "Ring by ring, the gate draws back — and the tunnel fills with morning."},
	{"id": "farside", "title": "The Far Side", "kind": "story", "finale": true, "blurb": "Where the letters came from."},
]

const CH_META := {
	1: {"map_title": "CHAPTER 1 — WHAT THE CHILD FOUND",
		"map_sub": "Everwood's first expedition in a hundred years. Clear each stop to open the next.",
		"ftitle": "CHAPTER 1 COMPLETE",
		"ftext": "Below the Sealed Door, a city under the mountain keeps its hundred-year silence — lit, waiting,\nand now expecting you. The party closes the door gently, and walks home under a sky full of stars.",
		"fbtn": "Begin the Second Expedition"},
	2: {"map_title": "CHAPTER 2 — THE UPPER WORKS",
		"map_sub": "The second expedition: through the door, to what the Vaelith kept. Clear each stop to open the next.",
		"ftitle": "CHAPTER 2 COMPLETE",
		"ftext": "The vault is sealed again, the constructs rest, and the party climbs home carrying one name\nwritten in a stranger's hand: HALLOWAY. Whatever the Vaelith were keeping, Everwood is part of it.",
		"fbtn": "Begin the Third Expedition"},
	3: {"map_title": "CHAPTER 3 — THE LOWER AVENUE",
		"map_sub": "The third expedition: down the side-stair, along the road the Vaelith could not carry. Clear each stop to open the next.",
		"ftitle": "CHAPTER 3 COMPLETE",
		"ftext": "The trust had terms, and Everwood is one of them: the town was never what the road left behind —\nit is what the road kept. Maera reads the manifest twice, and says nothing for a long time.",
		"fbtn": "Begin the Fourth Expedition"},
	4: {"map_title": "CHAPTER 4 — THE ROAD GOES ON",
		"map_sub": "The fourth expedition: through the Terminus gate, to meet what is coming. Clear each stop to open the next.",
		"ftitle": "CHAPTER 4 COMPLETE",
		"ftext": "A hundred years of letters, carried to a closed gate and carried away again — until today. The Wayfarer rests\nat the Terminus, its hold empty, and Everwood reads its mail by lantern-light until dawn.",
		"fbtn": "Begin the Fifth Expedition"},
	5: {"map_title": "CHAPTER 5 — THE FAR SIDE",
		"map_sub": "The fifth expedition: aboard the Wayfarer, down the road to where the letters came from. Clear each stop to open the next.",
		"ftitle": "CHAPTER 5 COMPLETE",
		"ftext": "The far side was real, and kind, and it had been waiting. The Wayfarer runs both ways now —\nand every week it carries a sack marked EVERWOOD, and every week it carries one back.",
		"fbtn": "Return to Everwood"},
}

## v4.17 road skirmishes (Craig: "mini encounters between the major
## points"). Key "chapter:stop" = the road INTO that stop. One weaker foe
## (fixed HP), a line to set the scene; winning clears the road and the
## next stop's fight opens with +2 mana for each hero.
const SKIRMISHES := {
	"1:2": {"foe": "wolves", "name": "Wolf Straggler", "sub": "One of the pack, too stubborn to run", "hp": 40,
		"intro": "Halfway to the cave, a lone wolf limps back onto the road — hackles up, teeth bared. It will not let you pass."},
	"1:4": {"foe": "rats", "name": "Rats in the Walls", "sub": "The hall's real tenants", "hp": 40,
		"intro": "Behind the hall's carved panels, the walls are moving. The rats have lived here longer than anyone."},
	"2:1": {"foe": "rats", "name": "Stair Rats", "sub": "Bold now that the door stands open", "hp": 45,
		"intro": "The stair down is busier than last time. The rats have heard the door is open."},
	"2:3": {"foe": "porter", "name": "Little Porter", "sub": "A small construct, still sweeping the halls", "hp": 55,
		"intro": "A construct no taller than Bram is sweeping the corridor. It decides the party is dust."},
	"2:4": {"foe": "bats", "name": "Vault Bats", "sub": "Something has been nesting by the seeds", "hp": 40,
		"intro": "The air by the vault stirs. Bats — fat, sleepy, and very annoyed to be woken."},
	"3:3": {"foe": "porter", "name": "Toll Porter", "sub": "It carries the toll-house's dues to the arch", "hp": 70,
		"intro": "A porter construct trundles toward the chime arch with the day's tolls. You are not on its list."},
	"3:4": {"foe": "rats", "name": "Terminus Rats", "sub": "They grew fat on a hundred years of crumbs", "hp": 60,
		"intro": "The berths before the Terminus are crawling. Whatever the travellers left behind, the rats found it."},
	"4:1": {"foe": "wolves", "name": "Road Wolves", "sub": "The pack moved deeper — and found the road", "hp": 75,
		"intro": "Past the gate, eyes in the lamp-light. The wolves from the Forest Road came down here too."},
	"4:3": {"foe": "outrider", "name": "Bronze Scout", "sub": "Smaller than the Outrider — just as fast", "hp": 80,
		"intro": "Hoofbeats on the stone. A bronze scout, half the Outrider's size, wheels to block the way to the hold."},
	"4:4": {"foe": "wisps", "name": "Last Lamps", "sub": "The hold's guttering guardians", "hp": 70,
		"intro": "The last lamps of the road have gathered at the hold's mouth, flickering like a held breath."},
	"5:3": {"foe": "hounds", "name": "Span Hounds", "sub": "The far side's patrol — they have never seen strangers", "hp": 70,
		"intro": "Off the far end of the bridge, two bronze hounds rise from their posts. Their eyes are a different colour from the avenue's. Someone else made these."},
	"5:4": {"foe": "moths", "name": "Gate Moths", "sub": "The last of the swarm, drawn to the light in the seams", "hp": 65,
		"intro": "Daylight leaks through the far gate's seams, and the moths that followed the Wayfarer have found it. They will not share it."},
}

## v4.18 CHARMS (Craig: "Do 1 and 2" — road events and loot). Kept for the
## whole expedition; CHARM_SLOTS of them equipped at a time (the Satchel on
## the map). The Way-Lantern, the old single item, is the first charm.
const CHARM_SLOTS := 2
const CHARMS := {
	"lantern": {"name": "Way-Lantern", "short": "+1 Dawn per Dawn match, opens +3 Dawn", "desc": "+1 Dawn per Dawn match · fights open with +3 Dawn", "lore": "Looted from the strongroom — the deep's first gift home."},
	"wardstone": {"name": "Wardstone", "short": "fights open with 8 Ward", "desc": "Fights open with 8 Ward", "lore": "Pried from the Entrance Hall guardian's breastplate."},
	"whetstone": {"name": "Whetstone", "short": "Shatter +1 damage per stone", "desc": "Shatter matches deal +1 damage per stone", "lore": "The Warden kept it in its gauntlet, a hundred years sharp."},
	"prism": {"name": "Prism Shard", "short": "fights open with +2 mana each", "desc": "Fights open with +2 mana for each hero", "lore": "From a Vaelith supply locker — it splits lamplight into all five colours."},
	"horn": {"name": "Hunter's Horn", "short": "damage spells +2", "desc": "Your damage spells deal +2", "lore": "A gift from a grateful lamp-construct."},
	"polish": {"name": "Relic Polish", "short": "relics you fire ×1.5", "desc": "Relics you fire are half again as strong", "lore": "Fished from the bottom of the Echo Well."},
	"muffle": {"name": "Muffling Cloth", "short": "foes Surge 1 less", "desc": "Foes Surge 1 less each turn", "lore": "The lining of a shrine's offering bowl. It swallows sound."},
	"bell": {"name": "Wayfarer's Bell", "short": "foes open Dazed", "desc": "The first foe of each fight starts Dazed (no attack on its first turn)", "lore": "The engine's spare bell. It still rings in the Wayfarer's voice."},
	"letter": {"name": "Sealed Letter", "short": "healing spells +3", "desc": "Your healing spells restore +3", "lore": "Addressed to 'whoever is hurt on the road'. It smells of far-side orchards."},
	"thorn": {"name": "Thorn Locket", "short": "foes take 3 when they attack", "desc": "When a foe attacks, it takes 3 damage", "lore": "It hummed in a crate the Wayfarer dropped."},
}
const CHARM_ORDER := ["lantern", "wardstone", "whetstone", "prism", "horn", "polish", "muffle", "thorn", "bell", "letter"]
## Charms a stop's fight drops the first time it is won ("chapter:stop").
const STOP_LOOT := {"1:3": "wardstone", "2:1": "whetstone"}

## v4.18 ROAD EVENTS: some roads hold a choice instead of a fight. Each
## choice can give a charm and/or set up the next fight ("next": mana =
## per hero, ward, foe_mana = the next foe starts with that much).
const ROAD_EVENTS := {
	"1:3": {"name": "The Old Shrine", "text": "Beside the stair stands a shrine to some Vaelith road-saint, moss on its shoulders. A bowl of old offerings sits at its feet, and the air around it is very still.",
		"choices": [
			{"label": "Kneel and ask for safe passage", "result": "Pell murmurs the old words. Something in the stone seems to listen.", "next": {"ward": 8}},
			{"label": "Take the offering bowl", "result": "Bram lifts the bowl and pockets its lining: a cloth that swallows sound. The saint's face does not change. Something in the hall ahead stirs.", "charm": "muffle", "next": {"foe_mana": 3}}]},
	"2:2": {"name": "The Sealed Cache", "text": "A Vaelith supply locker, built into the wall between the niches and the Works. Its seal is half rusted through.",
		"choices": [
			{"label": "Pry it open", "result": "Serra leans on the bar. The seal gives with a shriek that echoes down every corridor — but inside, wrapped in oilcloth, lies a crystal that splits the lamplight five ways.", "charm": "prism", "next": {"foe_mana": 3}},
			{"label": "Leave it and move on quietly", "result": "The party slips past, unheard, and reaches the Works with their breath steady.", "next": {"mana": 2}}]},
	"3:1": {"name": "The Stranded Lamplighter", "text": "At the foot of the side-stair, a little lamp-construct lies on its side, oil spilled, legs turning slowly in the air. It chirrs at you.",
		"choices": [
			{"label": "Set it upright", "result": "It whirs, rights its lamp, and presses something into Serra's hand before trundling off: a hunting horn of brass and bone.", "charm": "horn"},
			{"label": "Drain its oil for your lanterns", "result": "The construct goes quiet. Your lanterns burn bright and steady all the way down the avenue.", "next": {"mana": 3}}]},
	"3:2": {"name": "The Echo Well", "text": "A wide well in the middle of the avenue. Whatever you say into it comes back as a chord. Far below, something glints.",
		"choices": [
			{"label": "Lower Bram on a rope", "result": "It takes a long time, and the well sings the whole while. Bram comes up grinning with a tin of polish and a cloth. Somewhere ahead, the toll-keeper has heard the singing.", "charm": "polish", "next": {"foe_mana": 3}},
			{"label": "Sing into it together", "result": "The chord comes back to the party and settles in their chests like armour.", "next": {"ward": 6, "mana": 1}}]},
	"4:2": {"name": "Spilled Cargo", "text": "Crates lie across the road, fallen from something enormous. One of them is humming.",
		"choices": [
			{"label": "Open the humming crate", "result": "Inside, on a bed of straw, is a bronze locket wrapped in living thorns. As you lift it, the humming stops. Ahead, something very large stops too.", "charm": "thorn", "next": {"foe_mana": 4}},
			{"label": "Take the field rations", "result": "Dry bread and Vaelith honey. The party eats on the march and arrives ready.", "next": {"mana": 2, "ward": 6}}]},
	"5:1": {"name": "The Engine's Heart", "text": "Deep in the Wayfarer's chest, behind a brass grille, its heart burns low and patient. A speaking-tube beside it hums. The engine is asking, in its way, how fast you would like to go.",
		"choices": [
			{"label": "Stoke the fire — full speed", "result": "The Wayfarer surges. Something rattles loose in the dark of its hull — a spare bell, caught just before it falls. Up ahead, the noise has woken whatever lives in the cargo.", "charm": "bell", "next": {"foe_mana": 3}},
			{"label": "Let it walk at its own pace", "result": "The engine sighs, content. The party sleeps in the passenger berths, and wakes rested.", "next": {"mana": 3}}]},
	"5:2": {"name": "The Sorting Room", "text": "Behind the berths, a room of pigeonholes runs the length of the engine. Half the letters have slipped their slots and lie in drifts. One drift is labelled, in a careful hand, MISDIRECTED.",
		"choices": [
			{"label": "Sort the misdirected letters", "result": "It takes hours. At the very bottom is one addressed 'to whoever is hurt on the road'. Inside: a pressed blossom, and a warmth that doesn't fade. The bridge is close by the time you finish.", "charm": "letter", "next": {"foe_mana": 3}},
			{"label": "Rest among the sacks", "result": "Canvas and old paper make a better bed than stone. The party reaches the span with Ward in their bones.", "next": {"ward": 8, "mana": 2}}]},
}

## v4.15: where each stop sits on its chapter painting (1280x720 space).
const MAP_STOPS := {
	1: [Vector2(190, 505), Vector2(645, 572), Vector2(655, 362), Vector2(880, 272), Vector2(1085, 118)],
	2: [Vector2(190, 575), Vector2(850, 528), Vector2(565, 345), Vector2(770, 190), Vector2(1090, 140)],
	3: [Vector2(100, 420), Vector2(405, 500), Vector2(690, 372), Vector2(860, 205), Vector2(1040, 112)],
	4: [Vector2(125, 540), Vector2(292, 292), Vector2(652, 330), Vector2(870, 225), Vector2(1100, 112)],
	5: [Vector2(205, 560), Vector2(372, 285), Vector2(690, 372), Vector2(880, 150), Vector2(1120, 125)],
}
## Bends of the painted road between consecutive stops.
const MAP_ROADS := {
	1: [[Vector2(225, 585), Vector2(275, 636), Vector2(430, 642), Vector2(575, 652)],
		[Vector2(722, 512), Vector2(700, 455), Vector2(668, 425)],
		[Vector2(760, 408), Vector2(832, 385), Vector2(818, 330), Vector2(850, 300)],
		[Vector2(990, 306), Vector2(1112, 282), Vector2(1122, 196), Vector2(1080, 158)]],
	2: [[Vector2(225, 640), Vector2(420, 648), Vector2(640, 622), Vector2(790, 572)],
		[Vector2(720, 478), Vector2(625, 415)],
		[Vector2(700, 372), Vector2(860, 330), Vector2(920, 282), Vector2(850, 232)],
		[Vector2(890, 238), Vector2(990, 205), Vector2(1045, 165)]],
	3: [[Vector2(150, 520), Vector2(262, 560)],
		[Vector2(545, 440)],
		[Vector2(780, 302), Vector2(835, 252)],
		[Vector2(955, 190), Vector2(1010, 150)]],
	4: [[Vector2(250, 572), Vector2(335, 548), Vector2(392, 430), Vector2(335, 352)],
		[Vector2(382, 402), Vector2(470, 520), Vector2(560, 468), Vector2(595, 392)],
		[Vector2(760, 332), Vector2(822, 300), Vector2(852, 268)],
		[Vector2(1000, 250), Vector2(1032, 182), Vector2(1080, 158)]],
	5: [[Vector2(250, 645), Vector2(335, 652), Vector2(385, 560), Vector2(432, 480), Vector2(412, 425), Vector2(440, 368)],
		[Vector2(415, 335), Vector2(440, 385), Vector2(412, 440), Vector2(470, 485), Vector2(565, 440)],
		[Vector2(800, 320), Vector2(872, 290), Vector2(878, 248), Vector2(842, 214)],
		[Vector2(930, 140), Vector2(1000, 150), Vector2(1060, 140)]],
}
const MAP_R := 26.0

func _nodes() -> Array:
	return _nodes_for(chapter)

func _nodes_for(ch: int) -> Array:
	if ch == 5:
		return CH5_NODES
	if ch == 4:
		return CH4_NODES
	if ch == 3:
		return CH3_NODES
	return CH2_NODES if ch == 2 else NODES

const DIALOGUE := {
	"everwood_pre": [
		{"who": "narr", "text": "A hundred years since the pass fell, and Everwood has asked nothing of the deep. Then Wren — nine years old, Bram's little sister — came home at dusk with her pockets full of humming stones."},
		{"who": "bram", "text": "She found a door down there, big as a barn, and a city behind it. I know how it sounds. She's my sister — she doesn't lie, she just... embellishes geography."},
		{"who": "serra", "text": "Embellished or not, the council funded three of us to look. Maera's fifty gold, and strict instructions: come back, whatever you find."},
		{"who": "pell", "text": "And if we can't come back the front way, dears, we fall back the way we came. Nobody gets left in the dark on my watch. Now — the road."}],
	"everwood_post": [],
	"road_pre": [
		{"who": "bram", "text": "Claw marks on the milestone, deep as plough furrows. Whatever did that is no farm dog. Eyes up, eh?"},
		{"who": "thal", "text": "Wolf sign everywhere, and fresh. Something up the valley has them spooked — wolves don't crowd a road unless the road is the safest place left."},
		{"who": "serra", "text": "There. Two of them, big as ponies. They're not backing down, so neither do we. Stones up!"}],
	"road_post": [
		{"who": "thal", "text": "They ran toward the valley, not away from us. Whatever frightened them is still ahead. Stay sharp."},
		{"who": "bram", "text": "Cave mouth's just past the bend. That's where Wren slipped in. Mind the dark — and mind what minds it."},
		{"who": "serra", "text": "The cave mouth, then. Formation tight — whatever's in there doesn't meet us one at a time."}],
	"cave_pre": [
		{"who": "edwin", "text": "Torchlight, please, and stand close. A natural cave — but listen: those scratches on the stone are not water-worn. Something lives in here."},
		{"who": "pell", "text": "Rats first, I'd wager — bold as cats down here. And where there are rats, there are wings. One thing at a time."},
		{"who": "thal", "text": "Smell that? Old nests and older guano. The wild things moved in long before we did — this cave is a home, not a hiding place."}],
	"cave_post": [
		{"who": "edwin", "text": "Look at the wall — worked stone, behind the cave's own rock. We are standing in the seam between the wild cave and the Vaelith works."},
		{"who": "serra", "text": "Then the hall's ahead. Whatever guards it has had a hundred years to get good at waiting."},
		{"who": "bram", "text": "Huh. Cave rock on this side, cut stone on that — like the mountain swallowed a building once and never spat it out."}],
	"hall_pre": [
		{"who": "narr", "text": "The Entrance Hall. Dust lies thick as felt, and at its centre stands a suit of armour, bronze-sigilled, helm bowed — a guard at a post a century cold."},
		{"who": "edwin", "text": "Vaelith craft. It isn't haunted, it's... employed. Step carefully; its last orders were probably very simple and very final."},
		{"who": "serra", "text": "Its eye-slit just lit. Simple and final, then. You know what to do."},
		{"who": "pell", "text": "A hundred years at its post, poor thing. Whatever we do, dears, we start kind — though I doubt its orders left room for kindness."}],
	"hall_post": [
		{"who": "narr", "text": "The Armour folds with a sound like a dropped gate, and settles — post relieved at last. Beyond it, the hall's far door stands open on darkness, and in the darkness, a note hums."},
		{"who": "pell", "text": "Poor old thing. A hundred years standing in the dark, and us the first voices it ever heard. Come on — the door's waiting."},
		{"who": "thal", "text": "It stood its post a century in the dark and never left it. The valley should know that. Onward — something ahead is humming."},
		{"who": "edwin", "text": "Look — the bronze sigils are already fading. A century of perfect service, and the spell lets go the moment the post is relieved."}],
	"door_pre": [
		{"who": "edwin", "text": "The Sealed Door. The runes are a scale, of a sort — and they take the colour of the stones a party carries. It isn't locked. It's listening."},
		{"who": "bram", "text": "Wren's stone sang back at it and it opened a crack for her. So: feed it the colours we hum. And mind — Shatter's just noise to it."},
		{"who": "serra", "text": "No enemy here. Just the door, the song, and us. Sing, then."}],
	"door_post": [
		{"who": "narr", "text": "The seam of light widens. Stone grinds on stone — and there it is: a city under the mountain, lit like a harbour at night, a hundred years silent and somehow kept. Far below, faint and far, something mechanical answers the door's note."},
		{"who": "thal", "text": "Wren didn't embellish. If anything, she undersold it."},
		{"who": "edwin", "text": "The first line of the inscription, I can read it now: 'Here the Vaelith keep what the road could not carry.' Whatever that means, it means it down there."},
		{"who": "pell", "text": "We close it for tonight — gently — and we go home and tell them everything. Heroes' work, dears. Level heads, full hearts."}],
	"town2_pre": [
		{"who": "narr", "text": "A week of argument in Everwood — and the door won. Half the town wants it sealed forever. The other half has started leaving lanterns lit along the forest road, just in case."},
		{"who": "narr", "text": "Elder Maera's charge, before the whole council: 'Go to the Upper Works. Learn what was kept there. Open nothing else. The sealing vote failed by one vote, once. Mine. Do not make me regret it twice.'"},
		{"who": "serra", "text": "Narrower orders than last time. Good. Narrow orders keep people alive."},
		{"who": "thal", "text": "The cave will be changed. Places remember being walked. Whatever we stirred has had a week to settle — or to wake."},
		{"who": "edwin", "text": "I've translated the door's first line three more ways. All of them say 'kept.' None of them say 'stored.' There's a difference, and it matters."},
		{"who": "pell", "text": "Wren asked me to ask the stone why it sang. I told her stones keep their own counsel. She said: 'So do I,' and walked off. Nine years old."},
		{"who": "bram", "text": "Packed light, packed quiet. If the Works kept things for a hundred years, they can keep a little longer while we look."}],
	"niches_pre": [
		{"who": "narr", "text": "The cave is quieter. No bats stir overhead — they have gone deeper, or something has moved them on. Even the party's footsteps sound like an apology."},
		{"who": "thal", "text": "Nothing nests here anymore. Whatever sleeps in the hall, the cave things have decided to be elsewhere."},
		{"who": "bram", "text": "Dust's undisturbed on the steps. Nobody's come this way but us — and the door stands open behind us, singing very faintly, like it knows our names now."},
		{"who": "narr", "text": "The Entrance Hall. The niches. A hundred years the two Armours stood with their hands resting on the door-seals, patient as furniture."},
		{"who": "edwin", "text": "Their hands were ON the seals. Keyed to them. When we sang the door open, we didn't just pass them. We... clocked them in."},
		{"who": "serra", "text": "Heads up. Hands are lifting. Weapons free — that's not a statue anymore."},
		{"who": "pell", "text": "They don't hate us. Look at them. They're just — still on duty. Oh, that's worse, somehow."}],
	"niches_post": [
		{"who": "narr", "text": "It takes both of them to learn it: the hall is not theirs to hold anymore. Damaged, grinding, the Armours fold themselves back into their niches — not destroyed. Dismissed, perhaps. Or waiting to be called again."},
		{"who": "edwin", "text": "They'll wake again. Whatever we do deeper in, we should do it knowing the way back has a toll."},
		{"who": "pell", "text": "I almost apologised to the second one. It bowed. Wrecked and sparking, and it BOWED as it folded."},
		{"who": "serra", "text": "Then we don't waste the courtesy. Through the door, while it's still feeling polite."}],
	"works_pre": [
		{"who": "narr", "text": "The avenue, walked at last: colonnades taller than Everwood's oldest pines, a dry canal below, and lamplight that has burned — unwatched, untended — for a hundred years."},
		{"who": "edwin", "text": "The marker stone. Listen — the Singing Stone just sounded, all on its own. The marker repeats the door's line and adds a direction: 'kept ABOVE the road.' The kept things were stored over the traffic, not under it."},
		{"who": "bram", "text": "Porters' stair, then. And someone's kept it swept. Not recently. But... kept."},
		{"who": "narr", "text": "Below, the avenue runs on past a sealed side-stair, its gate chained and warded — a road for a later day. The porters' stair climbs the other way."},
		{"who": "thal", "text": "Cold air coming down. Seeds and stone and old iron. Smells like a root cellar the size of a village."},
		{"who": "serra", "text": "Keeping rooms. Rows of them. And — movement. Something in there is still doing its rounds."},
		{"who": "pell", "text": "A hundred years of rounds, with nobody to relieve it. Whatever it is, let's be gentle if we can. And quick if we can't."}],
	"works_post": [
		{"who": "narr", "text": "The last porter-construct sets its burden down — gently, precisely, in a row with a hundred years of burdens — and powers down facing the shelves, mid-duty."},
		{"who": "edwin", "text": "They weren't guards. They were STAFF. The Vaelith left the Works running, with instructions we interrupted."},
		{"who": "bram", "text": "Then the best room's through there — and look at the door. That's not a lock. That's a ward with handwriting."},
		{"who": "thal", "text": "The crystals by the frame are glowing brighter. Near the ward, the stones themselves are listening."}],
	"ward_pre": [
		{"who": "bram", "text": "Ward-glyph, Vaelith pattern, one step meaner than the strongroom's. It's not a lock — it's a knot. Cut it wrong and it sings an alarm to the whole mountain."},
		{"who": "edwin", "text": "Don't cut it at all. A knot in their script unwinds the way their doors do — sung, in the right colours. The ward is listening for its own unmaking."},
		{"who": "serra", "text": "Then I hold the lantern and call the pattern as it shifts. Steady hands, all. Nobody improvise."},
		{"who": "pell", "text": "Gently, then. The way you'd untie something a friend knotted for safekeeping."},
		{"who": "thal", "text": "The stones are humming already. It wants to be unwound. Places do, after a hundred years of holding their breath."}],
	"ward_post": [
		{"who": "narr", "text": "The glyph sighs — there is no other word — and the great door rolls aside on a century of dust. Cold air breathes out: seeds, clay, and stillness."},
		{"who": "bram", "text": "A hundred years, and the dust on the threshold's unbroken. We're the first feet through. No pressure."},
		{"who": "pell", "text": "It opened like it was glad. Did anyone else feel that? Like being thanked."},
		{"who": "thal", "text": "A hundred years of holding its breath, and we were the exhale. Come on — let's see what gratitude looks like."},
		{"who": "edwin", "text": "No alarm. No toll. We were — permitted. I don't know if that's comforting."}],
	"vault_pre": [
		{"who": "narr", "text": "The seed vault of the Vaelith: row on row of labelled stores, dormant under ward-light — grain, rootstock, orchard seed, a hundred years asleep and still, impossibly, viable. A keeping place. A promise kept in the dark."},
		{"who": "thal", "text": "These are VALLEY crops. Look — hill barley. Morrison plums. Varieties Everwood lost in the hungry winter my grandmother's grandmother was small. They kept our seed. Ours."},
		{"who": "edwin", "text": "The markers aren't in Vaelith script alone. The newest hand added valley names beside the old ones. Someone catalogued this FOR the valley — or FROM it."},
		{"who": "bram", "text": "This rack's markers are fresher. Names, not crops. Family names. From the town. Ours, written in a Vaelith hand."},
		{"who": "serra", "text": "Wait. That one. Read it again, Edwin. Slowly."},
		{"who": "edwin", "text": "'HALLOWAY — winter stores, in trust.' Halloway. Elder Maera's mother was a Halloway."},
		{"who": "pell", "text": "They weren't keeping things FROM us. All this time, under our mountain... they were keeping things FOR us. Or — from someone they expected to come asking."},
		{"who": "narr", "text": "Behind them, sealing the Works door as agreed, the party hears it once more: the faint mechanical sound from the deep. Nearer now. And this time — above them. In the Works they have just left. Nothing follows them home. Nothing needs to. The question has changed: not what the Vaelith kept, but why Everwood's name is on it."}],
	"town3_pre": [
		{"who": "narr", "text": "A day Maera asked for, and used. She meets the party at the council door with the vault marker in her hand — HALLOWAY, in a stranger's writing, on her own mother's name."},
		{"who": "narr", "text": "She speaks plainly, the way she does when it costs her: 'Halloway was my mother's family. If the Vaelith kept stores in our name, it was a trust — and a trust has terms. I mean to know them.'"},
		{"who": "serra", "text": "The side-stair seal, then. Down the avenue, past everything we woke. The road the Vaelith could not carry."},
		{"who": "edwin", "text": "The sounds have a pattern now — lamps, gates, patrols, waking in order as the seals unwind. The road is opening itself ahead of us. Or for us."},
		{"who": "thal", "text": "A trust kept a hundred years by machines that never forgot. Whatever waits at the road's end, it has been expecting someone."},
		{"who": "pell", "text": "If we're going deeper, there are things I should teach you about what the rites cost. Later. First — come back."},
		{"who": "bram", "text": "She's lending us the marker. Her mother's name, in her pocket or ours — she chose ours. Don't lose it down a grate, eh?"}],
	"avenue_pre": [
		{"who": "narr", "text": "The sealed side-stair opens on the Halloway name like a key. Below: the Lower Avenue, colonnade after colonnade, the dry canal running straight as a ruled line into the dark."},
		{"who": "narr", "text": "Carved faces line the nearest arch — ordinary people, mid-errand, mid-laugh. Someone carved this road like a letter to whoever came after."},
		{"who": "serra", "text": "Movement. Both sides of the canal. Low, fast, and keeping pace with us — that's not vermin, that's a patrol."},
		{"who": "bram", "text": "Bronze hounds. Course they have dogs. Everything down here is somebody's job, still being done."},
		{"who": "thal", "text": "They aren't hunting. They're herding — us, toward the lit stretch. Whatever claims this road wants us where it can see us."}],
	"avenue_post": [
		{"who": "narr", "text": "The hounds fold down where they fell, legs tucking under in perfect order, eyes dimming last. Somewhere down the avenue, a bell tolls once — noted, logged."},
		{"who": "edwin", "text": "Did you hear that? The bell answered the fight. The road keeps books, and we are now an entry in them."},
		{"who": "bram", "text": "Logged, tolled, and hounded. The deep's got more administration than the council."},
		{"who": "pell", "text": "Then let's be an entry it regrets. Politely. In order. With all our limbs attached."}],
	"toll_pre": [
		{"who": "narr", "text": "The avenue narrows at a toll gate: a bronze beam, a booth of dark stone, and behind it the tallest construct yet — a clerk, with a bell in one hand and its ledger in the other."},
		{"who": "narr", "text": "It rings the bell once and holds out the ledger, patient as winter. The toll, the carving says, is a name presented. It is looking at the marker in the party's keeping."},
		{"who": "serra", "text": "It doesn't want coin. It wants the Halloway name — surrendered, stamped, filed. Maera lent us that name. It isn't ours to pay away."},
		{"who": "bram", "text": "Diplomacy's failed, then. Mind the bell — a toll-keeper's bell is never just a bell."},
		{"who": "edwin", "text": "A century of tolls, collected from no one, for a road no one travelled. It will not be reasoned out of the only entry it's ever been offered."}],
	"toll_post": [
		{"who": "narr", "text": "The Custodian folds at the waist — a bow, or a breakdown; with the Vaelith's work the two are hard to tell apart. The beam rises on its chain. The road is open."},
		{"who": "serra", "text": "Beam's up. Road's open. Whatever's next, it comes through us first."},
		{"who": "thal", "text": "It bowed. I'm choosing to believe it bowed. Even the machines down here were made by people who missed somebody."},
		{"who": "pell", "text": "Its ledger, look — the last page is all one entry, repeated. 'Awaiting the trustees.' A hundred years of the same page."}],
	"choir_pre": [
		{"who": "narr", "text": "The avenue passes beneath a great arch, and from the arch hang stones — dozens of them, carved, on bronze chains, each humming at the edge of hearing. The road itself was an instrument."},
		{"who": "edwin", "text": "Travellers sang their names here as they passed, and the stones remembered the tune. It's a register, Serra. A census you can hear."},
		{"who": "serra", "text": "Then we register. Sing it open — in our colours, the way the ward taught us."},
		{"who": "bram", "text": "If my name goes in that arch, it's going in tune. Nobody tell Wren I sang. She'll never let it rest."}],
	"choir_post": [
		{"who": "narr", "text": "The arch answers chord by chord, and far below, stone grinds on stone — the Terminus gate, waking at the sound of new names after a hundred years."},
		{"who": "bram", "text": "It sang my name back. In tune. Show-off."},
		{"who": "thal", "text": "Listen. Every stone up there is a name somebody carried out of the valley of the world. The road remembers everyone who left."},
		{"who": "pell", "text": "And now it remembers us. There's worse company to be remembered in."}],
	"terminus_pre": [
		{"who": "narr", "text": "The Terminus: a hall built for leaving. Berths, platforms, a manifest wall tall as a house — and at its end, the great gate the road runs to, standing open on darkness that breathes cold."},
		{"who": "narr", "text": "By lantern-light the manifest reads plain, and the party's understanding of the deep turns over one last time: the stores above were never the Vaelith's to keep. They were a trust — held for the families who stayed."},
		{"who": "narr", "text": "'HALLOWAY — keepers of the trust, who remained.' Maera's line did not lose the old world. They were the ones who held the door for it — and then, being human, forgot."},
		{"who": "serra", "text": "So Everwood isn't what was left behind. It's what was entrusted. There's a difference, and it matters."},
		{"who": "bram", "text": "A hundred years, and the trust held. Maera's family kept their word so long they forgot they'd made it."},
		{"who": "edwin", "text": "One more line, at the manifest's foot, in fresher carving than the rest: 'THE ROAD GOES ON. THE GATE IS NOT THE END OF IT.'"},
		{"who": "narr", "text": "Beyond the gate, far down the road, something mechanical begins to move — unhurried, enormous, and coming this way. The party does the sensible thing. They go home, and they tell Maera everything."}],
	# Chapter 4 (v4.3) — The Road Goes On. Every scene is roster-proof:
	# the narrator carries the plot, and no hero line leans on another
	# hero's line, so any three of the five can walk it.
	"town4_pre": [
		{"who": "narr", "text": "Maera hears it all in one sitting, without interrupting once. Then she reads the manifest copy twice, folds it, and puts it in her coat beside her mother's marker."},
		{"who": "narr", "text": "'Whatever is on that road has been coming for a hundred years, and it is coming to us. Everwood does not meet its guests at the door. We meet them at the gate.' A pause. 'Bring it home in one piece if you can. Bring yourselves home regardless.'"},
		{"who": "serra", "text": "Meet it at the gate, find out what it wants, decide after. Those are orders I can carry."},
		{"who": "thal", "text": "The lamps along the avenue have been going out, one by one, from the far end. Not failing — leaving. Something is calling them down the road."},
		{"who": "edwin", "text": "The Terminus manifest lists departures. Thousands of them. It never lists a single arrival. I keep wondering what a road does with all that unused 'back'."},
		{"who": "pell", "text": "I promised to tell you what the rites cost. Here it is: every song we sing down there, the stone remembers. Our names are in that arch now. Whatever reads it knows who's coming."},
		{"who": "bram", "text": "Wren's drawn me a map of the road 'for after the gate.' It's mostly a dragon. I'm taking it anyway."}],
	"gate_pre": [
		{"who": "narr", "text": "Past the Terminus gate the road runs on, wider than any avenue above — and the lamps that left their posts are here, drifting in a slow green-gold tide toward the party."},
		{"who": "narr", "text": "Behind the lamps, hooves on stone: a bronze rider, lance upright, pacing the edge of the light like a herald who has not yet decided whether to announce you."},
		{"who": "serra", "text": "Lanterns first, rider second. Nobody chase the horse."},
		{"who": "thal", "text": "Those flames are green as new leaves. The wisps feed on growing things — keep them hungry and they'll gutter."},
		{"who": "edwin", "text": "A herald rides ahead of a procession. Whatever's behind this one is the procession."},
		{"who": "bram", "text": "Pretty lights in the dark, rushing toward you. My mother had a word for that, and it wasn't 'welcome.'"}],
	"gate_post": [
		{"who": "narr", "text": "The last lantern settles to the road and dims. The Outrider lowers its lance, wheels its steed once, and is gone down the dark at a gallop — not fleeing. Reporting."},
		{"who": "pell", "text": "It saluted. Did anyone else see? Lance to the brow, just before it turned."},
		{"who": "serra", "text": "Saluted, scouted, and sent word. We've been announced."},
		{"who": "thal", "text": "The ground's humming. Feel it through your boots? Something heavy is walking, a long way off. Getting less far off."}],
	"wayfarer_pre": [
		{"who": "narr", "text": "It fills the tunnel wall to wall: a road-engine of stone and brass the size of a house, walking on pillar legs, a carved face set in its prow, its back stacked with a hundred years of cargo. A great iron bell swings at its flank."},
		{"who": "narr", "text": "It does not slow. The road says Terminus, and the Terminus is behind the party, and a carrier with a schedule this old does not stop for anything on the road. Least of all people."},
		{"who": "edwin", "text": "It isn't attacking. It's DELIVERING. We are simply between it and the address."},
		{"who": "bram", "text": "Can't pick the lock on something walking at you. Fine. We'll slow it down the honest way."},
		{"who": "pell", "text": "Its face is so tired. A hundred years of walking to a closed gate. We'll stop it gently — but we'll stop it."},
		{"who": "serra", "text": "Set your feet. If it reaches the Terminus at that speed, it takes the mountain with it."}],
	"wayfarer_post": [
		{"who": "narr", "text": "The Wayfarer slows. Stops. And then — with a sound like a cart-horse sighing — it kneels on the road, folds its pillar legs beneath it, and lowers its prow until the carved face rests on the stones at the party's feet."},
		{"who": "narr", "text": "On its back, under the cargo straps, a round bronze hatch rises into view: five rings of runes, each one lit, each one turning slowly, as if waiting for a voice."},
		{"who": "thal", "text": "It wasn't trying to break through. It was trying to arrive. We just told it — gently — that it already had."},
		{"who": "edwin", "text": "The rings are keyed like the arch. Sung, in colours. Whoever the arch remembers can open it. That's us, now."},
		{"who": "bram", "text": "A lock I'm allowed to open, for once. Somebody write this day down."}],
	"hold_pre": [
		{"who": "narr", "text": "Up the Wayfarer's flank by its cargo ladders, onto its back. The hatch is wide as a millpond and hums in five colours — and, the party realises, in five familiar voices. The arch has passed their names along."},
		{"who": "pell", "text": "It's singing our names back to us. Sing them to it, and it'll know us. That's all a rite really is."},
		{"who": "serra", "text": "Sing it open, then. Steady, all — in order, in our colours."},
		{"who": "thal", "text": "It's been holding something for a long, long time. You can feel it, like a held breath in the brass."}],
	"hold_post": [
		{"who": "narr", "text": "Ring by ring, the hatch turns, and lifts — and the hold breathes out the smell of old paper. Sacks. Hundreds of them. Canvas mail-sacks, tagged and sealed and stacked to the ribs of the engine."},
		{"who": "edwin", "text": "Mail. It's MAIL. A hundred years of it. The road didn't only carry people away — it carried their letters back."},
		{"who": "bram", "text": "Every sack's tagged for the Terminus. Every single one. It walked them all here, and found the gate shut. And walked back. And came again."}],
	"letters_pre": [
		{"who": "narr", "text": "They carry the top sack back to the Terminus by lantern-light. The tag reads, in a Vaelith hand with valley spelling: 'FOR THE KEEPERS. HALLOWAY, OR WHOEVER HOLDS THE DOOR.'"},
		{"who": "narr", "text": "Inside: letters. Seed-packets. A child's drawing of a city in sunlight. And on top, the oldest letter, its seal unbroken for a century: 'To those who stayed — we arrived. We are well. The far side is kind. We write every year, and we will keep writing until someone opens the gate. The road goes on, and it goes both ways. Come when you are ready.'"},
		{"who": "serra", "text": "They made it. Everyone on that manifest wall — they made it, and they never stopped writing home."},
		{"who": "thal", "text": "Seed from the far side, sent back to the valley. The trust ran both ways. It always did."},
		{"who": "edwin", "text": "A hundred years of letters, and every one of them says the same thing underneath: we didn't forget you."},
		{"who": "pell", "text": "That's the cost of the rites, then, and the gift. The stone remembers. So did they."},
		{"who": "bram", "text": "There's one in here addressed 'to whichever child found the door.' A hundred years early, they guessed it'd be a child. Wren is going to be unbearable."},
		{"who": "narr", "text": "Maera reads the first letter at the Terminus, aloud, to the whole party. Then she reads it again. Then she asks, very quietly, how long the road is — and whether the Wayfarer could carry passengers."}],
	# Chapter 5 (v4.22) — The Far Side. Roster-proof like Chapter 4: the
	# narrator carries the plot; no hero line leans on another's.
	"town5_pre": [
		{"who": "narr", "text": "Everwood spends a week writing back. The council writes, the miller writes, children write in crayon. Maera writes one letter, very short, and will not say what is in it. The reply fills four sacks."},
		{"who": "narr", "text": "The Wayfarer waits at the Terminus, kneeling, its hold swept clean and its cargo straps re-tied. Maera hands the party the sacks, and her mother's marker with them. 'Deliver the mail. Find out who is reading it. Come home and tell me what they're like.'"},
		{"who": "serra", "text": "Escort the post, see it delivered, report back. Simplest orders I've had in a year. Which means they won't be."},
		{"who": "thal", "text": "The far side sent seed. I've planted some behind the shrine. If it comes up by the time we're back, I'll believe every word in those letters."},
		{"who": "edwin", "text": "A road-engine taking passengers for the first time in a century. I've brought a notebook. I've brought three notebooks."},
		{"who": "pell", "text": "Every name in that arch went down this road once, and none came back. We'll be the first. I'd like us to be the first who come back, too."},
		{"who": "bram", "text": "Wren wanted to come. I said no. She said 'then deliver mine first'. It's on top. It's very long."}],
	"deep_pre": [
		{"who": "narr", "text": "Beyond the gate the Wayfarer walks for a day and a night through dark that has never seen a lamp it didn't bring. Then, somewhere past the last mile-post, the party wakes to a sound like rain on a tin roof."},
		{"who": "narr", "text": "It is not rain. The cargo sacks are moving. Moths, each as wide as a shield, wings of hammered brass gone green at the edges — chewing through the straps, the buckles, the brass of the engine itself."},
		{"who": "serra", "text": "They're eating the Wayfarer. Off the sacks, off the hull — drive them back before they reach the joints."},
		{"who": "thal", "text": "They feed in the dark and grow on shadow. Starve them of it, and they'll weaken."},
		{"who": "edwin", "text": "A century of nobody using the road, and something moved in to live on what it carried. Every empty house gets tenants."},
		{"who": "bram", "text": "Those are our letters they're chewing. Wren's is on top. This is now personal."}],
	"deep_post": [
		{"who": "narr", "text": "The last of the swarm spirals up into the dark and does not come back. The Wayfarer, which never once stopped walking, gives a long low hum through its whole frame — and quickens its pace."},
		{"who": "pell", "text": "It's grateful. I don't know how I know that. I just do."},
		{"who": "serra", "text": "Sacks intact. Two straps gone, one buckle chewed. Wren's letter has a bite out of the corner. Mission still on."},
		{"who": "thal", "text": "Listen — wind. Real wind, from ahead. There's open air somewhere down this road."}],
	"span_pre": [
		{"who": "narr", "text": "The tunnel ends at the lip of a chasm so deep the lamps can't find its floor. Across it runs a bridge — a single span of grey stone, a mile long, lanterns on every post — and at its near end, the parapet stands up."},
		{"who": "narr", "text": "It was never a parapet. It is a guardian, built into the bridge so long ago that moss has grown in the joints of its fists. It looks at the Wayfarer. It looks at the party. It does not move aside."},
		{"who": "edwin", "text": "A bridge that decides who crosses. The far side didn't trust the road either — they built their own door-keeper."},
		{"who": "pell", "text": "It isn't angry. It's careful. It has a hundred years of no one, and suddenly strangers. Prove we're worth the crossing."},
		{"who": "bram", "text": "It's made of the bridge. If we win, do we have a bridge left? Asking for everyone standing on it."},
		{"who": "serra", "text": "Hold the line, all of you. Nobody goes near the edge. It hits like a landslide — so don't be where it lands."}],
	"span_post": [
		{"who": "narr", "text": "The Sentinel stops. Slowly, stone by stone, it settles back into the parapet — and as its face sinks into the bridge, its hand comes to rest palm-up on the rail. An open hand. A gesture as old as bridges: go on, then."},
		{"who": "thal", "text": "It let us pass. Not because we won — because we didn't stop. That's what it was asking."},
		{"who": "edwin", "text": "Look at the far end — the lanterns are lighting themselves, one by one, ahead of us. Someone on the other side knows we're coming."},
		{"who": "pell", "text": "Then let's not keep them waiting. They've waited long enough."}],
	"fargate_pre": [
		{"who": "narr", "text": "At the end of the bridge the road climbs into the cliff and meets a gate — round, ringed, a twin of the Sealed Hold. But this one is warm to the touch. And through its seams, in thin bright lines, comes daylight."},
		{"who": "serra", "text": "Daylight. Real daylight, from the far side of the mountain. Sing it open, and let's see who left the lamps on."},
		{"who": "thal", "text": "It's humming our names already. The road carried them ahead of us, all the way here."},
		{"who": "bram", "text": "Every gate down here's a song. I'm going to be humming in my sleep for a year."},
		{"who": "edwin", "text": "The rings are keyed both ways. From this side, it isn't a lock. It's a doorbell."}],
	"fargate_post": [
		{"who": "narr", "text": "The rings turn, and the gate draws back like a held breath let go. Light pours in — not lamp-light, not rune-light, but morning, gold and green, and the smell of orchards."},
		{"who": "pell", "text": "Oh. Oh, look at it."},
		{"who": "serra", "text": "Eyes open, all of you. Somebody lit those lanterns, and somebody's coming up the road to meet us."}],
	"farside_pre": [
		{"who": "narr", "text": "Below the gate lies a valley the party has only seen in a child's drawing: terraces, orchards, a white city climbing a hill, and a road running down to it, lined with people who have come out to see what the bridge-lanterns were lighting for."},
		{"who": "narr", "text": "At the front stands an old woman with a lantern still lit in broad daylight. She has a letter in her hand, and her eyes go straight to the Halloway marker. 'We write every year,' she says. 'We hoped. We never thought anyone would read them.'"},
		{"who": "narr", "text": "She is a Halloway too — the far branch, the ones who left. Everwood's mail is carried into the city on a cart, sack by sack, to a square where a whole town has gathered to hear it read aloud."},
		{"who": "serra", "text": "We came to deliver the post. Turns out we're the post. They've been waiting on us for a hundred years."},
		{"who": "thal", "text": "The seed they sent us — it's everywhere here. Every orchard. We've been growing their trees behind the shrine all week and didn't know."},
		{"who": "edwin", "text": "A whole city, descended from the names in the arch. Every carving on that road, alive and well and arguing about who gets to read the next letter."},
		{"who": "pell", "text": "That's the other half of the rite. The stone remembers — and somewhere, someone remembers back."},
		{"who": "bram", "text": "They read Wren's letter first. All of it. There was applause. She is never, ever going to hear the end of this — and neither am I."},
		{"who": "narr", "text": "They stay three days. When the Wayfarer turns for home, its hold is full again — letters, seed, a wheel of far-side cheese for Maera — and a dozen far-siders on its back, waving, going to see Everwood for themselves."}],
}

var gem_tex: Array = []
var relic_tex: Array = [] # evolved relic forms, by base type 0..5
var gem_nodes: Array = [] # Array of TextureRect or null, aligned with grid
var board_root: Control
var sel_box: Panel
var hint_boxes: Array = []
var dot_tex: Texture2D
var ring_tex: Texture2D

var hero_cards: Array = []
var epanel: PanelContainer
var turn_label: Label
var pools_label: Label
var log_label: Label
var enemy_hp_bar: ProgressBar
var enemy_hp_label: Label
var enemy_mana_label: Label
var enemy_status_label: Label
var banner_label: Label

var sfx: Dictionary = {}
var music_player: AudioStreamPlayer

# ---------------- Options / settings (v0.6, Chalice-style) ----------------
const SETTINGS_PATH := "user://singingstones.cfg"
var opt_fullscreen := false
var opt_effects := true # M4: battle presentation (lunges, particles, callouts, idle breathing); off = calm/static
var music_level := 5 # 0..10, Chalice-style rows
var sfx_level := 8
var options_root: Control
var fs_check: CheckBox
var fx_check: CheckBox
var music_slider: HSlider
var sfx_slider: HSlider
var music_val: Label
var sfx_val: Label

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		opt_fullscreen = bool(cfg.get_value("display", "fullscreen", false))
		opt_effects = bool(cfg.get_value("display", "effects", true))
		music_level = clampi(int(cfg.get_value("audio", "music", 5)), 0, 10)
		sfx_level = clampi(int(cfg.get_value("audio", "sfx", 8)), 0, 10)
		seen_enemy_tip = bool(cfg.get_value("tips", "enemy_fight", false))
		seen_tutorial = bool(cfg.get_value("tips", "tutorial", false))

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("display", "fullscreen", opt_fullscreen)
	cfg.set_value("display", "effects", opt_effects)
	cfg.set_value("audio", "music", music_level)
	cfg.set_value("audio", "sfx", sfx_level)
	cfg.set_value("tips", "enemy_fight", seen_enemy_tip)
	cfg.set_value("tips", "tutorial", seen_tutorial)
	cfg.save(SETTINGS_PATH)

# ---------------- Save + Continue (v4.4) ----------------
# Progress autosaves whenever the expedition reaches a resting point: the
# chapter map, the chapter-complete screen, and the party pick between
# chapters. HP refills at every encounter, so the save needs only where
# the party is and who they are. Saves live apart from the settings file.
var save_path := "user://singingstones_save.cfg"
const SAVE_VERSION := 1
var save_enabled := true # off for --flags runs, so tests never touch a real save
var continue_btn: Button
var _new_confirm := false

func _save_progress() -> void:
	if not save_enabled:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("save", "version", SAVE_VERSION)
	cfg.set_value("save", "game", VERSION)
	cfg.set_value("progress", "chapter", chapter)
	cfg.set_value("progress", "node_idx", node_idx)
	cfg.set_value("progress", "chapter_started", chapter_started)
	cfg.set_value("progress", "party_level", party_level)
	cfg.set_value("progress", "party", party_idx.duplicate())
	cfg.set_value("progress", "lantern", lantern_on)
	cfg.set_value("progress", "road", road_done.duplicate())
	cfg.set_value("progress", "next_fight", next_fight.duplicate())
	cfg.set_value("progress", "charms", charms_owned.duplicate())
	cfg.set_value("progress", "charms_worn", charms_equipped.duplicate())
	cfg.save(save_path)

## Reads the save into a Dictionary, or {} if there is none / it is unusable.
func _read_save() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return {}
	if int(cfg.get_value("save", "version", 0)) != SAVE_VERSION:
		return {}
	var ch := int(cfg.get_value("progress", "chapter", 0))
	if not CH_META.has(ch):
		return {}
	var party: Array = []
	for v in cfg.get_value("progress", "party", []):
		var hi := int(v)
		if hi >= 0 and hi < heroes.size() and not party.has(hi):
			party.append(hi)
	if party.size() != 3:
		return {}
	var nodes: Array = _nodes_for(ch)
	return {
		"chapter": ch,
		"node_idx": clampi(int(cfg.get_value("progress", "node_idx", 0)), 0, nodes.size()),
		"chapter_started": bool(cfg.get_value("progress", "chapter_started", false)),
		"party_level": clampi(int(cfg.get_value("progress", "party_level", ch)), 1, 99),
		"party": party,
		"lantern": bool(cfg.get_value("progress", "lantern", true)),
		"next_fight": _clean_next(cfg.get_value("progress", "next_fight", {})),
		"charms": _clean_charms(cfg.get_value("progress", "charms", ["lantern"])),
		"charms_worn": _clean_charms(cfg.get_value("progress", "charms_worn", ["lantern"] if bool(cfg.get_value("progress", "lantern", true)) else [])),
		"road": Array(cfg.get_value("progress", "road", [])).filter(func(k) -> bool: return k is String and (SKIRMISHES.has(k) or ROAD_EVENTS.has(k))),
	}

func _clean_charms(v) -> Array:
	var out: Array = []
	if v is Array:
		for id in v:
			if id is String and CHARMS.has(id) and not out.has(id):
				out.append(id)
	return out

func _clean_next(v) -> Dictionary:
	var out := {}
	if v is Dictionary:
		for k in ["mana", "ward", "foe_mana"]:
			if v.has(k):
				out[k] = clampi(int(v[k]), 0, 20)
	return out

func _delete_save() -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))

## One line for the Continue button: where the saved party is headed.
func _save_summary(sv: Dictionary) -> String:
	var ch: int = sv["chapter"]
	var nodes: Array = _nodes_for(ch)
	var names: Array = []
	for hi in sv["party"]:
		names.append(heroes[hi]["name"])
	var where := ""
	if not sv["chapter_started"]:
		where = "ready to set out"
	elif sv["node_idx"] >= nodes.size():
		where = "chapter complete"
	else:
		where = String(nodes[sv["node_idx"]]["title"])
	return "CONTINUE — Chapter %d · %s  (%s · Level %d)" % [ch, where, ", ".join(names), sv["party_level"]]

func _refresh_continue() -> void:
	if continue_btn == null:
		return
	var sv := _read_save() if save_enabled else {}
	continue_btn.visible = not sv.is_empty()
	if not sv.is_empty():
		continue_btn.text = _save_summary(sv)
	_layout_pick_buttons()
	_refresh_pick()

## Continue and Begin share the bottom row when there is a save.
func _layout_pick_buttons() -> void:
	if continue_btn != null and continue_btn.visible:
		continue_btn.position = Vector2(200, 600)
		pick_go.position = Vector2(840, 600)
	else:
		pick_go.position = Vector2(540, 600)

func _on_continue() -> void:
	var sv := _read_save()
	if sv.is_empty():
		_refresh_continue()
		return
	_play("click", 1.0)
	_new_confirm = false
	chapter = sv["chapter"]
	party_idx = sv["party"]
	road_done = sv["road"]
	next_fight = sv["next_fight"]
	charms_owned = sv["charms"]
	if not charms_owned.has("lantern"):
		charms_owned.push_front("lantern")
	charms_equipped = sv["charms_worn"].filter(func(id: String) -> bool: return charms_owned.has(id)).slice(0, CHARM_SLOTS)
	_sync_charms()
	# Max HP is base + 4 per level above 1 (the finale's level-up rule).
	party_level = 1
	while party_level < sv["party_level"]:
		party_level += 1
		for h in heroes:
			h["max"] += 4
	for h in heroes:
		h["hp"] = h["max"]
	_apply_party()
	continue_btn.visible = false
	_layout_pick_buttons()
	chapter_started = sv["chapter_started"]
	if not chapter_started:
		# Between chapters: back in town, the party may still be re-picked.
		node_idx = 0
		current_node = _nodes()[0]
		party_btn.visible = true
		_refresh_pick()
		return
	node_idx = sv["node_idx"]
	party_btn.visible = false
	pick_root.visible = false
	map_note.text = "Welcome back. The expedition picks up where it left off."
	if node_idx >= _nodes().size():
		_show_finale()
	else:
		current_node = _nodes()[node_idx]
		_show_map()

## --save-test helpers (headless): put the game back to a fresh launch.
func _test_reset() -> void:
	for h in heroes:
		h["max"] -= 4 * (party_level - 1)
		h["hp"] = h["max"]
	party_level = 1
	chapter = 1
	node_idx = 0
	road_done = []
	next_fight = {}
	charms_owned = ["lantern"]
	charms_equipped = ["lantern"]
	_sync_charms()
	chapter_started = false
	party_idx = [0, 1, 2]
	_apply_party()
	map_root.visible = false
	finale_root.visible = false
	pick_root.visible = true
	party_btn.visible = true
	_new_confirm = false

func _run_save_test() -> void:
	var fails := 0
	var check := func(ok: bool, what: String) -> int:
		print("SAVE %s — %s" % ["PASS" if ok else "FAIL", what])
		return 0 if ok else 1
	_delete_save()
	_refresh_continue()
	fails += check.call(not continue_btn.visible, "no save: Continue hidden")
	# New game -> map: autosaved at Chapter 1, stop 0.
	party_idx = [1, 3, 4]
	_on_to_battle()
	var sv := _read_save()
	fails += check.call(not sv.is_empty() and sv["chapter"] == 1 and sv["node_idx"] == 0 and sv["chapter_started"] and sv["party"] == [1, 3, 4], "new expedition autosaves Ch1 stop 0 with the picked party")
	current_node = _nodes()[0]
	_begin_node() # story stop -> next stop
	fails += check.call(_read_save()["node_idx"] == 1, "story stop advance autosaves stop 1")
	# Mid-Chapter-3 save, fresh launch, Continue.
	chapter = 3
	party_level = 3
	for h in heroes:
		h["max"] += 8
	node_idx = 2
	road_done = ["3:1", "3:2"]
	next_fight = {"mana": 2, "foe_mana": 3}
	charms_owned = ["lantern", "horn", "prism"]
	charms_equipped = ["horn", "prism"]
	_show_map()
	_test_reset()
	_refresh_continue()
	fails += check.call(continue_btn.visible and continue_btn.text.contains("The Toll House"), "Continue offered: " + continue_btn.text)
	_on_continue()
	fails += check.call(road_done == ["3:1", "3:2"] and next_fight == {"mana": 2, "foe_mana": 3} and _token_stop() == 2, "Continue restores the cleared roads and the road's set-up for the next fight")
	fails += check.call(charms_owned == ["lantern", "horn", "prism"] and charms_equipped == ["horn", "prism"] and not lantern_on, "Continue restores the satchel and the worn charms (v4.18)")
	fails += check.call(chapter == 3 and node_idx == 2 and party_level == 3 and heroes[0]["max"] == 56 and party_idx == [1, 3, 4], "Continue restores Ch3, stop 2, Level 3, max HP, party")
	fails += check.call(map_root.visible and not pick_root.visible and current_node["id"] == "toll" and not party_btn.visible, "Continue opens the map at the Toll House, party locked")
	# Between chapters: Ch3 finale -> town pick for Ch4.
	_show_finale()
	_on_finale_done()
	sv = _read_save()
	fails += check.call(sv["chapter"] == 4 and not sv["chapter_started"] and sv["party_level"] == 4, "between chapters autosaves Ch4, not started, Level 4")
	_test_reset()
	_on_continue()
	fails += check.call(chapter == 4 and not chapter_started and pick_root.visible and party_btn.visible and party_level == 4, "Continue between chapters returns to the party pick for Ch4")
	_on_to_battle()
	fails += check.call(chapter == 4 and chapter_started and map_root.visible and current_node["id"] == "town4", "then setting out opens the Ch4 map")
	# Chapter complete screen survives a restart.
	node_idx = _nodes().size()
	_show_finale()
	_test_reset()
	_on_continue()
	fails += check.call(finale_root.visible and chapter == 4 and party_level == 5, "Continue after Ch4 shows the chapter-complete screen")
	# Starting over asks once.
	_test_reset()
	_refresh_continue()
	_on_to_battle()
	fails += check.call(not chapter_started and pick_go.text == "START OVER →", "Begin over a save asks for confirmation first")
	_on_to_battle()
	fails += check.call(chapter_started and chapter == 1 and _read_save()["chapter"] == 1, "second press starts over and replaces the save")
	# Damaged saves are ignored, not crashed on.
	var cfg := ConfigFile.new()
	cfg.set_value("save", "version", SAVE_VERSION)
	cfg.set_value("progress", "chapter", 3)
	cfg.set_value("progress", "party", [0, 0, 1])
	cfg.save(save_path)
	fails += check.call(_read_save().is_empty(), "a save with a bad party is ignored")
	cfg.set_value("progress", "party", [0, 1, 2])
	cfg.set_value("progress", "chapter", 9)
	cfg.save(save_path)
	fails += check.call(_read_save().is_empty(), "a save from an unknown chapter is ignored")
	_delete_save()
	print("SAVE TESTS %s (%d failed)" % ["ALL PASSED" if fails == 0 else "FAILED", fails])
	get_tree().quit()

# ---------------- Enemy readability (v4.6) ----------------
# Craig: "no clear way to understand what gives the monster the ability to
# attack and how to avoid it." Four pieces:
#  1. Attack meters on the enemy panel — one per ability: its colour stone,
#     what it does, a fill bar (mana / cost), READY when full.
#  2. The eye — the match the enemy would take right now (its own scoring,
#     minus the dice) is ringed in red on the board, with a line under the
#     board saying what it would charge. Break it up to deny it.
#  3. "+3 Leaf" floats on the enemy when it banks mana, and the log says
#     how close that brings each attack.
#  4. A one-time "How enemies fight" card (reopen with the ? on the panel).
var eab_box: VBoxContainer
var enemy_frame: Panel
var eab_rows: Array = []
var eye_boxes: Array = []
var eye_label: Label
var _eye_tweens: Array = []
var seen_enemy_tip := false
var tips_enabled := true
var tip_root: Control

func _ab_effect(ab: Dictionary) -> String:
	if ab["kind"] == "heal":
		return "heal %d" % int(ab["amount"])
	return "%d dmg" % int(ab["amount"])

## Rebuilt by _set_enemy (via _refresh) whenever the foe changes.
func _build_enemy_meters() -> void:
	for c in eab_box.get_children():
		c.queue_free()
	eab_rows = []
	for ab in enemy.get("def", {}).get("abilities", []):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		var icon := TextureRect.new()
		icon.texture = gem_tex[int(ab["colour"])]
		icon.custom_minimum_size = Vector2(18, 18)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)
		var nm := Label.new()
		nm.add_theme_font_size_override("font_size", 12)
		nm.custom_minimum_size = Vector2(196, 0)
		nm.clip_text = true
		row.add_child(nm)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(62, 10)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.show_percentage = false
		bar.max_value = int(ab["cost"])
		bar.add_theme_stylebox_override("background", _flat(Color("#241d2e"), 3))
		row.add_child(bar)
		var cnt := Label.new()
		cnt.add_theme_font_size_override("font_size", 12)
		cnt.custom_minimum_size = Vector2(50, 0)
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(cnt)
		eab_box.add_child(row)
		eab_rows.append({"ab": ab, "name": nm, "bar": bar, "count": cnt})
	eab_box.set_meta("for", enemy.get("key", ""))
	# Three-attack foes get a slightly shorter painting so every meter and
	# the status line stay clear of the Way-Lantern panel.
	if enemy_frame != null:
		enemy_frame.custom_minimum_size.y = 172 if eab_rows.size() <= 2 else 148

func _colour_on_board(c: int) -> bool:
	return int(Board.active_weights[c]) > 0

## v4.16 rebalance: the board stopped handing out chains of extra turns,
## so foes tuned for that board (v4.5) are scaled down by chapter.
## --hp-scale X overrides it (the balance harness).
const ENEMY_HP_SCALE := {1: 1.0, 2: 0.8, 3: 0.75, 4: 0.65, 5: 0.62}

func _enemy_hp_scale() -> float:
	var ua := OS.get_cmdline_user_args()
	var i := ua.find("--hp-scale")
	if i >= 0 and i + 1 < ua.size():
		return float(ua[i + 1])
	return float(ENEMY_HP_SCALE.get(chapter, 1.0))

## v4.16: a party colour, as opposed to a benched companion's rare stone.
func _party_colour(c: int) -> bool:
	return c < 0 or c > 4 or _hero_for_colour(c) >= 0

func _refresh_enemy_meters() -> void:
	if eab_box == null:
		return
	eab_box.visible = true
	if eab_box.get_meta("for", "") != enemy.get("key", "") or eab_rows.is_empty():
		_build_enemy_meters()
	var surge: Dictionary = _surge_of()
	for r in eab_rows:
		var ab: Dictionary = r["ab"]
		var col := int(ab["colour"])
		var have := int(enemy_mana.get(col, 0))
		var cost := int(ab["cost"])
		var ready := have >= cost
		var heal_note := " when hurt" if ab["kind"] == "heal" else ""
		var surge_note := "  ⟳+%d/turn" % int(surge[col]) if surge.has(col) else ""
		r["name"].text = "%s — %s%s%s" % [ab["name"], _ab_effect(ab), heal_note, surge_note]
		r["bar"].value = mini(have, cost)
		r["bar"].add_theme_stylebox_override("fill", _flat(Color("#ffd94d") if ready else GEM_TINT[col], 3))
		if ready:
			r["count"].text = "READY"
			r["count"].add_theme_color_override("font_color", Color("#ffd94d"))
			r["name"].add_theme_color_override("font_color", Color("#ffe9a8"))
		else:
			r["count"].text = "%d/%d" % [have, cost]
			r["count"].add_theme_color_override("font_color", Color("#cfc4dd"))
			r["name"].add_theme_color_override("font_color", Color("#ece4f5"))
		if not ready and not _colour_on_board(col): # (v4.16: every colour falls now; kept for Surge-only foes)
			# A benched companion's colour never falls: only Surge charges it.
			r["count"].text = "surge only" if surge.has(col) else "starved"
			r["count"].add_theme_color_override("font_color", Color("#9fd3a0"))
			r["name"].tooltip_text = "No %s stones fall with this party — it can't match them." % CNAME[col]

## The swap the enemy would make right now and what it would charge.
func _enemy_eye() -> Dictionary:
	if mode != "battle" or battle_over or busy or enemy.is_empty() or grid.is_empty():
		return {}
	var def: Dictionary = enemy.get("def", {})
	var ab_cols: Array = []
	for ab in def.get("abilities", []):
		if not ab_cols.has(int(ab["colour"])):
			ab_cols.append(int(ab["colour"]))
	if ab_cols.is_empty():
		return {}
	var weights: Dictionary = def.get("weights", {})
	var best := Vector2i(-1, -1)
	var best_score := 0.0
	for mv in Board.legal_moves(grid):
		var sc := Board.score_swap(grid, mv.x, mv.y, weights, 1.5)
		if sc > best_score:
			best_score = sc
			best = mv
	if best.x < 0:
		return {}
	var copy: Array = grid.duplicate()
	var tmp = copy[best.x]
	copy[best.x] = copy[best.y]
	copy[best.y] = tmp
	var m := Board.find_matches(copy)
	var gain := {}
	var cells: Array = []
	for g in m["groups"]:
		var t := int(g["type"])
		if not ab_cols.has(t):
			continue
		gain[t] = int(gain.get(t, 0)) + int(g["size"])
		for c in g["cells"]:
			var orig: int = best.y if c == best.x else (best.x if c == best.y else c)
			if not cells.has(orig):
				cells.append(orig)
	if gain.is_empty():
		return {}
	return {"cells": cells, "gain": gain}

func _refresh_enemy_eye() -> void:
	if eye_label == null:
		return
	for t in _eye_tweens:
		if t != null and t.is_valid():
			t.kill()
	_eye_tweens.clear()
	var eye := {} if (tut_active and tut_hide_eye) else _enemy_eye()
	var cells: Array = eye.get("cells", [])
	for k in range(eye_boxes.size()):
		var eb: Panel = eye_boxes[k]
		eb.visible = k < cells.size()
		if eb.visible:
			eb.position = _cell_pos(cells[k])
			eb.modulate.a = 1.0
			if _fx_on():
				var tw := eb.create_tween().set_loops()
				tw.tween_property(eb, "modulate:a", 0.6, 0.55).set_trans(Tween.TRANS_SINE)
				tw.tween_property(eb, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)
				_eye_tweens.append(tw)
	if eye.is_empty():
		eye_label.text = ""
		return
	var parts: Array = []
	var readies: Array = []
	for t in eye["gain"]:
		parts.append("%d %s" % [eye["gain"][t], CNAME[t]])
		for ab in enemy["def"].get("abilities", []):
			var c := int(ab["colour"])
			if c == int(t) and int(enemy_mana.get(c, 0)) < int(ab["cost"]) and int(enemy_mana.get(c, 0)) + int(eye["gain"][t]) >= int(ab["cost"]):
				readies.append("%s (%s)" % [ab["name"], _ab_effect(ab)])
	var txt := "⚠ Red rings = its next match: +%s" % ", +".join(parts)
	if not readies.is_empty():
		txt += " → readies " + " & ".join(readies) + ". Break it up!"
	else:
		txt += " for its attacks. Break it up to starve it."
	eye_label.text = txt

func _announce_enemy_gain(gained: Dictionary) -> void:
	var def: Dictionary = enemy.get("def", {})
	var bits: Array = []
	var k := 0
	for ab in def.get("abilities", []):
		var c := int(ab["colour"])
		var g := int(gained.get(c, 0))
		if g <= 0 or bits.has(c):
			continue
		bits.append(c)
		_float_text(epanel, Vector2(120 + 60 * k, 236), "+%d %s" % [g, CNAME[c]], GEM_TINT[c], 17)
		k += 1
	if bits.is_empty():
		return
	var lines: Array = []
	for ab in def.get("abilities", []):
		var c2 := int(ab["colour"])
		if not bits.has(c2):
			continue
		var have := int(enemy_mana.get(c2, 0))
		if have >= int(ab["cost"]):
			lines.append("%s READY" % ab["name"])
		else:
			lines.append("%s %d/%d" % [ab["name"], have, int(ab["cost"])])
	var gtxt: Array = []
	for c3 in bits:
		gtxt.append("%d %s" % [int(gained[c3]), CNAME[c3]])
	_log("%s banks %s from its match — %s." % [enemy["name"], ", ".join(gtxt), ", ".join(lines)])

func _show_enemy_tip() -> void:
	if tip_root == null:
		tip_root = Control.new()
		tip_root.set_anchors_preset(Control.PRESET_FULL_RECT)
		tip_root.z_index = 150
		if world != null:
			world.add_child(tip_root)
		else:
			add_child(tip_root)
		var dim := ColorRect.new()
		dim.color = Color(0.03, 0.02, 0.05, 0.72)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		tip_root.add_child(dim)
		var card := PanelContainer.new()
		card.position = Vector2(250, 92)
		card.custom_minimum_size = Vector2(780, 0)
		var st := _card_box(Color.WHITE, 18)
		st.content_margin_left = 26
		st.content_margin_right = 26
		st.content_margin_top = 18
		st.content_margin_bottom = 18
		card.add_theme_stylebox_override("panel", st)
		tip_root.add_child(card)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 10)
		card.add_child(vb)
		var t := Label.new()
		t.text = "HOW ENEMIES FIGHT"
		t.add_theme_font_size_override("font_size", 26)
		_tfont(t, true)
		t.add_theme_color_override("font_color", Color("#ffd94d"))
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(t)
		var steps := [
			["1 · It plays YOUR board.", "After each of your moves, the enemy makes one swap on the same board. When ITS swap matches stones, it banks those colours. YOUR matches never feed it — they charge your heroes and leave it less to take."],
			["2 · Each attack has a meter.", "Its panel shows one meter per attack, in that attack's colour. A full meter says READY — it strikes on its next turn."],
			["3 · Starve it.", "The red rings on the board mark the match it is eyeing right now. Match those stones yourself or swap them apart, and it can't have them — the mana goes to your heroes instead."],
			["4 · Benched colours are dim and rare.", "Your benched companions' stones still fall, now and then, greyed out: they charge none of your heroes. But a foe that feeds on that colour can still use them — match them yourself to starve it."],
			["5 · Some foes Surge.", "From Chapter 2, some foes gain a little mana every turn whatever you do. You can slow them, not stop them — so hit hard."],
			["Your defences:", "Serra's Shield Wall soaks hits · Shield Bash dazes it (no attack next turn) · Thal's Vine Snare drains its mana."],
		]
		for st2 in steps:
			var row := VBoxContainer.new()
			row.add_theme_constant_override("separation", 1)
			var h := Label.new()
			h.text = st2[0]
			h.add_theme_font_size_override("font_size", 17)
			h.add_theme_color_override("font_color", Color("#ffe9a8"))
			row.add_child(h)
			var b := Label.new()
			b.text = st2[1]
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.custom_minimum_size = Vector2(720, 0)
			b.add_theme_font_size_override("font_size", 14)
			b.add_theme_color_override("font_color", Color("#d8cde6"))
			row.add_child(b)
			vb.add_child(row)
		var ok := Button.new()
		ok.text = "Got it"
		ok.add_theme_font_size_override("font_size", 17)
		ok.custom_minimum_size = Vector2(180, 40)
		ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_tablet(ok)
		ok.pressed.connect(func() -> void:
			tip_root.visible = false
			if not seen_enemy_tip:
				seen_enemy_tip = true
				if tips_enabled:
					_save_settings())
		vb.add_child(ok)
	tip_root.visible = true

func _apply_fullscreen() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if opt_fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func _ensure_audio_buses() -> void:
	for bname in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bname) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bname)
			AudioServer.set_bus_send(idx, "Master")

func _apply_audio_levels() -> void:
	var mi := AudioServer.get_bus_index("Music")
	var si := AudioServer.get_bus_index("SFX")
	if mi >= 0:
		AudioServer.set_bus_mute(mi, music_level <= 0)
		AudioServer.set_bus_volume_db(mi, float(music_level - 10) * 3.0)
	if si >= 0:
		AudioServer.set_bus_mute(si, sfx_level <= 0)
		AudioServer.set_bus_volume_db(si, float(sfx_level - 10) * 3.0)

func _volume_row(label_text: String, is_music: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(132, 0)
	l.add_theme_font_size_override("font_size", 14)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 10
	s.step = 1
	s.custom_minimum_size = Vector2(168, 0)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(s)
	var v := Label.new()
	v.custom_minimum_size = Vector2(24, 0)
	v.add_theme_font_size_override("font_size", 14)
	row.add_child(v)
	if is_music:
		music_slider = s
		music_val = v
		s.value_changed.connect(func(val: float) -> void:
			music_level = int(val)
			music_val.text = str(music_level)
			_apply_audio_levels()
			_save_settings())
	else:
		sfx_slider = s
		sfx_val = v
		s.value_changed.connect(func(val: float) -> void:
			sfx_level = int(val)
			sfx_val.text = str(sfx_level)
			_apply_audio_levels()
			_save_settings())
	return row

func _build_options() -> void:
	options_root = Control.new()
	options_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	options_root.z_index = 200
	options_root.visible = false
	add_child(options_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	options_root.add_child(dim)
	var panel := PanelContainer.new()
	panel.position = Vector2(440, 172)
	panel.custom_minimum_size = Vector2(400, 404)
	panel.add_theme_stylebox_override("panel", _card_box(Color.WHITE, 14))
	options_root.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)
	var t := Label.new()
	t.text = "OPTIONS"
	t.add_theme_font_size_override("font_size", 24)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	fs_check = CheckBox.new()
	fs_check.text = "Fullscreen"
	fs_check.add_theme_font_size_override("font_size", 15)
	fs_check.toggled.connect(func(on: bool) -> void:
		opt_fullscreen = on
		_apply_fullscreen()
		_save_settings())
	vb.add_child(fs_check)
	fx_check = CheckBox.new()
	fx_check.text = "Battle effects"
	fx_check.add_theme_font_size_override("font_size", 15)
	fx_check.toggled.connect(func(on: bool) -> void:
		opt_effects = on
		_save_settings()
		_apply_living_fx()
		if on:
			_start_breathing_portraits()
		else:
			_stop_breathing_portraits())
	vb.add_child(fx_check)
	vb.add_child(_volume_row("Music volume", true))
	vb.add_child(_volume_row("Sound effects", false))
	var tut_btn := Button.new()
	tut_btn.text = "Replay the tutorial"
	tut_btn.custom_minimum_size = Vector2(0, 36)
	tut_btn.pressed.connect(func() -> void:
		_close_options()
		var in_fight := mode == "battle" and not battle_over and not enemy_artwork and chapter_started and title_root == null and not pick_root.visible and not map_root.visible and not dlg_root.visible
		if in_fight:
			_start_tutorial()
		else:
			tut_pending = true
			map_note.text = "The tutorial will play at the start of your next fight.")
	vb.add_child(tut_btn)
	var fb_btn := Button.new()
	fb_btn.text = "Send feedback"
	fb_btn.custom_minimum_size = Vector2(0, 36)
	fb_btn.pressed.connect(_open_feedback)
	vb.add_child(fb_btn)
	var back_btn := Button.new()
	back_btn.text = "Back to battle"
	back_btn.custom_minimum_size = Vector2(0, 36)
	back_btn.pressed.connect(_close_options)
	vb.add_child(back_btn)
	var quit_btn := Button.new()
	quit_btn.text = "Quit to desktop"
	quit_btn.custom_minimum_size = Vector2(0, 36)
	quit_btn.pressed.connect(func() -> void: get_tree().quit())
	if not (OS.has_feature("web") or OS.has_feature("mobile")):
		vb.add_child(quit_btn)
	var hint := Label.new()
	hint.text = "Esc opens and closes this menu. Settings are remembered."
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color("#9b8cae"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(hint)

# v4.21: feedback. Friends play the web build on itch.io, so feedback goes
# to the game page's comments. FEEDBACK_URL is the page; if it is blank the
# web build tries the page it is embedded in (document.referrer), and if
# that only gives a bare origin the card just says where to comment.
const FEEDBACK_URL := ""
var feedback_root: Control

func _feedback_url() -> String:
	if FEEDBACK_URL != "":
		return FEEDBACK_URL
	if OS.has_feature("web"):
		var ref := str(JavaScriptBridge.eval("document.referrer || ''", true))
		var m := RegEx.create_from_string("^https://[a-z0-9-]+\\.itch\\.io/[a-z0-9_-]+").search(ref)
		if m != null:
			return m.get_string() + "#comments"
	return ""

func _open_feedback() -> void:
	if feedback_root != null:
		feedback_root.queue_free()
	feedback_root = Control.new()
	feedback_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	feedback_root.z_index = 210
	add_child(feedback_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	feedback_root.add_child(dim)
	var panel := PanelContainer.new()
	panel.position = Vector2(420, 230)
	panel.custom_minimum_size = Vector2(440, 0)
	panel.add_theme_stylebox_override("panel", _card_box(Color.WHITE, 14))
	feedback_root.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)
	var t := Label.new()
	t.text = "FEEDBACK"
	t.add_theme_font_size_override("font_size", 22)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var url := _feedback_url()
	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(400, 0)
	body.add_theme_font_size_override("font_size", 15)
	body.text = "Found a bug, a fight that felt unfair, or a sound you hated? Tell me — it all helps.\n\n" + \
		("The button opens the comments on the game's itch.io page in a new tab. Mention the chapter and the stop." if url != "" \
		else "Leave a comment under the game on its itch.io page. Mention the chapter and the stop.")
	vb.add_child(body)
	if url != "":
		var go := Button.new()
		go.text = "Open the comments page"
		go.custom_minimum_size = Vector2(0, 36)
		go.pressed.connect(func() -> void:
			OS.shell_open(url)
			feedback_root.queue_free()
			feedback_root = null)
		vb.add_child(go)
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(0, 36)
	close.pressed.connect(func() -> void:
		feedback_root.queue_free()
		feedback_root = null)
	vb.add_child(close)
	feedback_root.move_to_front()

func _apply_settings() -> void:
	if fs_check != null:
		fs_check.set_pressed_no_signal(opt_fullscreen)
		fx_check.set_pressed_no_signal(opt_effects)
		music_slider.set_value_no_signal(music_level)
		sfx_slider.set_value_no_signal(sfx_level)
		music_val.text = str(music_level)
		sfx_val.text = str(sfx_level)
	_apply_audio_levels()
	_apply_fullscreen()

func _open_options() -> void:
	_apply_settings()
	options_root.visible = true
	options_root.move_to_front() # v4.19: input goes to the last sibling, so sit above the title

func _close_options() -> void:
	options_root.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if feedback_root != null:
			feedback_root.queue_free()
			feedback_root = null
			get_viewport().set_input_as_handled()
			return
		if options_root != null and options_root.visible:
			_close_options()
		else:
			_open_options()
		get_viewport().set_input_as_handled()

func _ready() -> void:
	rng.randomize()
	_load_settings()
	_build_data()
	_load_gem_textures()
	_setup_fonts()
	_build_ui()
	_build_turn_ui()
	_setup_audio()
	_build_options()
	_apply_settings()
	_apply_party()
	current_node = NODES[3] # the Armour battle idles behind the party pick
	_start_encounter()
	_finish_layout()
	_start_breathing_portraits() # M4 idle life (no-op when Battle effects are off)
	_start_idle_glints() # v4.1 board juice
	var uargs := OS.get_cmdline_user_args()
	save_enabled = uargs.is_empty() or "--save-test" in uargs or "--save-shot" in uargs
	tips_enabled = uargs.is_empty()
	log_echo = "--log-echo" in uargs
	if not uargs.is_empty():
		save_path = "user://singingstones_save_test.cfg" # never a player's real save
	_refresh_continue()
	if uargs.is_empty():
		_build_title()
	if "--title-shot" in uargs:
		# Fake a save so the Continue plate shows, then shoot the title.
		chapter = 2
		party_level = 2
		node_idx = 3
		chapter_started = true
		save_enabled = true # test file only (save_path was switched above)
		_save_progress()
		chapter = 1
		party_level = 1
		node_idx = 0
		chapter_started = false
		_build_title()
		var wait: float = float(uargs[uargs.find("--title-shot") + 1]) if uargs.size() > uargs.find("--title-shot") + 1 else 4.0
		await get_tree().create_timer(wait).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_title.png")
		_delete_save()
		get_tree().quit()
		return
	if "--title-flow-check" in uargs:
		# Headless: the title's Continue lands on the map; Begin on the pick.
		save_enabled = true
		chapter = 2
		party_level = 2
		node_idx = 3
		chapter_started = true
		_save_progress()
		chapter = 1
		party_level = 1
		node_idx = 0
		chapter_started = false
		_build_title()
		var btns := title_root.find_children("*", "Button", true, false)
		print("TITLE buttons: ", btns.map(func(b: Button) -> String: return b.text))
		(btns[0] as Button).pressed.emit()
		await get_tree().create_timer(1.0).timeout
		await get_tree().create_timer(0.5).timeout
		print("TITLE continue -> title gone=%s map=%s pick=%s chapter=%d node=%d music=%s" % [title_root == null, map_root.visible, pick_root.visible, chapter, node_idx, music_key])
		_delete_save()
		map_root.visible = false
		pick_root.visible = true
		_build_title()
		btns = title_root.find_children("*", "Button", true, false)
		print("TITLE buttons (no save): ", btns.map(func(b: Button) -> String: return b.text))
		(btns[0] as Button).pressed.emit()
		await get_tree().create_timer(1.0).timeout
		await get_tree().create_timer(0.5).timeout
		print("TITLE begin -> title gone=%s pick=%s map=%s music=%s" % [title_root == null, pick_root.visible, map_root.visible, music_key])
		for ch_try in [1, 2, 3, 4]:
			pick_root.visible = false
			chapter = ch_try
			await get_tree().create_timer(0.5).timeout
			print("MUSIC chapter %d -> %s (playing=%s)" % [ch_try, music_key, music_player.playing])
		get_tree().quit()
		return
	if "--save-test" in uargs:
		_run_save_test()
		return
	if "--save-shot" in uargs:
		_delete_save()
		chapter = 3
		party_level = 3
		party_idx = [0, 3, 4]
		node_idx = 2
		chapter_started = true
		_save_progress()
		_test_reset()
		_refresh_continue()
		await get_tree().create_timer(1.2).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_continue.png")
		_delete_save()
		get_tree().quit()
		return
	var ci := uargs.find("--charms") # v4.18 harness: --charms id,id
	if ci >= 0 and ci + 1 < uargs.size():
		charms_equipped = []
		for id in String(uargs[ci + 1]).split(","):
			if CHARMS.has(id):
				charms_owned.append(id)
				charms_equipped.append(id)
		_sync_charms()
	var pi := uargs.find("--party")
	if pi >= 0 and pi + 1 < uargs.size():
		party_idx = []
		for s in uargs[pi + 1].split(","):
			party_idx.append(int(s))
		_apply_party()
	if "--m0-shot" in uargs:
		pick_root.visible = false
		if "--stage-mana" in uargs:
			mana = {0: 12, 1: 3, 2: 8, 3: 0, 4: 0, 5: 0, 6: 0}
			_refresh()
		await get_tree().create_timer(1.4).timeout
		var img := get_viewport().get_texture().get_image()
		img.save_png("res://builds/shot_m0.png")
		get_tree().quit()
	if "--m0-sim" in uargs:
		pick_root.visible = false
		Engine.time_scale = 4.0
		_sim_battle()
	if "--fx-shot" in uargs:
		pick_root.visible = false
		mana = {0: 12, 1: 8, 2: 14, 3: 6, 4: 0, 5: 0, 6: 0}
		_refresh()
		await get_tree().create_timer(0.5).timeout
		_on_spell(2, 1) # Edwin's Arcane Nova — streak + impact, caught mid-flight
		await get_tree().create_timer(0.13).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_fx.png")
		await get_tree().create_timer(0.6).timeout
		get_tree().quit()
	if "--m4-shot" in uargs:
		# M4 staged evidence: Edwin mid-lunge, COMBO callout up, the
		# Armour flashing from his Nova — caught ~0.1s after the trigger.
		pick_root.visible = false
		mana = {0: 12, 1: 8, 2: 14, 3: 6, 4: 0, 5: 0, 6: 0}
		_refresh()
		await get_tree().create_timer(0.5).timeout
		_fx_lunge(hero_cards[2]["panel"], Vector2(1, -0.05), 26.0)
		_fx_callout("COMBO ×3", Color("#ffd94d"))
		_damage_enemy(14, "Edwin's Arcane Nova", Color("#6ab0ff"))
		await get_tree().create_timer(0.10).timeout
		var m4img := get_viewport().get_texture().get_image()
		m4img.save_png("res://builds/shot_m4.png")
		m4img.save_png("user://shot_m4.png")
		print("M4 SHOT SAVED: ", ProjectSettings.globalize_path("user://shot_m4.png"))
		await get_tree().create_timer(0.5).timeout
		get_tree().quit()
	var ai := uargs.find("--anim-shot")
	if ai >= 0 and ai + 1 < uargs.size():
		# v4.2 staged evidence: the enemy panel's idle loop at two moments,
		# then its attack clip caught mid-strike.
		pick_root.visible = false
		_set_enemy(uargs[ai + 1])
		var crop := Rect2i(Vector2i(epanel.get_global_rect().position), Vector2i(epanel.get_global_rect().size))
		var plan := [[0.3, "idle_a"], [0.55, "idle_b"], [0.0, "attack_go"], [0.45, "attack_mid"], [0.55, "attack_late"]]
		for st in plan:
			if st[1] == "attack_go":
				_damage_party(1, "staged strike")
				continue
			await get_tree().create_timer(st[0]).timeout
			var im := get_viewport().get_texture().get_image()
			im.get_region(crop).save_png("res://builds/shot_anim_%s_%s.png" % [uargs[ai + 1], st[1]])
		print("ANIM SHOTS SAVED")
		get_tree().quit()
	if "--juice-shot" in uargs:
		# v4.1 staged evidence: the deal-in, then a staged 5-Ember swap
		# caught at swell/beam, pop/shards, and the landing squash.
		pick_root.visible = false
		var frames := [0.12, 0.2]
		for k in range(frames.size()):
			await get_tree().create_timer(frames[k] - (frames[k - 1] if k > 0 else 0.0)).timeout
			get_viewport().get_texture().get_image().save_png("res://builds/shot_juice_deal%d.png" % k)
		await get_tree().create_timer(0.8).timeout
		for x in [0, 1, 3, 4]:
			grid[Board.idx(x, 4)] = Board.EMBER
		grid[Board.idx(2, 4)] = Board.LEAF
		grid[Board.idx(2, 3)] = Board.EMBER
		_rebuild_gems()
		await get_tree().create_timer(0.2).timeout
		_player_swap(Board.idx(2, 3), Board.idx(2, 4))
		var t_prev := 0.0
		for t in [0.3, 0.45, 0.62, 0.8]:
			await get_tree().create_timer(t - t_prev).timeout
			t_prev = t
			get_viewport().get_texture().get_image().save_png("res://builds/shot_juice_%d.png" % int(t * 100))
		print("JUICE SHOTS SAVED")
		await get_tree().create_timer(1.0).timeout
		get_tree().quit()
	if "--m2-shot-map" in uargs:
		chapter = 2
		chapter_started = true
		node_idx = 2
		pick_root.visible = false
		_show_map()
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_map2.png")
		get_tree().quit()
	if "--m2-shot-ward" in uargs:
		chapter = 2
		chapter_started = true
		for n in CH2_NODES:
			if n["id"] == "ward":
				current_node = n
		pick_root.visible = false
		_start_encounter()
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_ward.png")
		get_tree().quit()
	if "--m2-shot-niches" in uargs:
		chapter = 2
		chapter_started = true
		for n in CH2_NODES:
			if n["id"] == "niches":
				current_node = n
		pick_root.visible = false
		_start_encounter()
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_niches.png")
		get_tree().quit()
	if "--m2-shot-finale" in uargs:
		chapter = 2
		_show_finale()
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_finale2.png")
		get_tree().quit()
	if "--m3-shot-map" in uargs:
		chapter = 3
		chapter_started = true
		node_idx = 2
		pick_root.visible = false
		_show_map()
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_map3.png")
		get_tree().quit()
	if "--m3-shot-toll" in uargs:
		chapter = 3
		chapter_started = true
		for n in CH3_NODES:
			if n["id"] == "toll":
				current_node = n
		pick_root.visible = false
		_start_encounter()
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_toll.png")
		get_tree().quit()
	if "--m3-shot-choir" in uargs:
		chapter = 3
		chapter_started = true
		for n in CH3_NODES:
			if n["id"] == "choir":
				current_node = n
		pick_root.visible = false
		_start_encounter()
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_choir.png")
		get_tree().quit()
	if "--m3-shot-finale" in uargs:
		chapter = 3
		_show_finale()
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_finale3.png")
		get_tree().quit()
	# Chapter 4 (v4.3) shots + a headless flow check (Ch3 finale -> Ch4).
	if "--m4-flow-check" in uargs:
		chapter = 3
		_show_finale()
		_on_finale_done()
		print("FLOW chapter=%d level=%d first=%s nodes=%d meta=%s" % [chapter, party_level, current_node["id"], _nodes().size(), CH_META[chapter]["map_title"]])
		for n in _nodes():
			for k in ["_pre", "_post"]:
				var lines: Array = DIALOGUE.get(String(n["id"]) + k, [])
				for l in lines:
					if not ["narr", "serra", "thal", "edwin", "pell", "bram", "armour"].has(l["who"]):
						print("FLOW bad speaker ", l["who"])
				if not lines.is_empty():
					var narr := 0
					for l in lines:
						if l["who"] == "narr":
							narr += 1
					print("FLOW %s%s lines=%d narr=%d" % [n["id"], k, lines.size(), narr])
		for w in ["wisps", "outrider", "wayfarer", "hold"]:
			print("FLOW art %s %s" % [w, ResourceLoader.exists("res://art/portraits/portrait_%s_wide.png" % w)])
		chapter = 4
		_show_finale()
		_on_finale_done()
		print("FLOW after ch4: chapter=%d note=%s" % [chapter, map_note.text])
		get_tree().quit()
	# Chapter 5 (v4.22): flow check (Ch4 finale -> Ch5 -> Ch5 finale) and shots.
	if "--m5-flow-check" in uargs:
		chapter = 4
		party_level = 4
		_show_finale()
		_on_finale_done()
		var ok5: bool = chapter == 5 and party_level == 5 and pick_root.visible and current_node["id"] == "town5"
		print("FLOW5 chapter=%d level=%d first=%s nodes=%d meta=%s" % [chapter, party_level, current_node["id"], _nodes().size(), CH_META[chapter]["map_title"]])
		var bad := 0
		for n in _nodes():
			for k in ["_pre", "_post"]:
				var lines: Array = DIALOGUE.get(String(n["id"]) + k, [])
				for l in lines:
					if not ["narr", "serra", "thal", "edwin", "pell", "bram"].has(l["who"]):
						print("FLOW5 bad speaker ", l["who"])
						bad += 1
				if not lines.is_empty():
					print("FLOW5 %s%s lines=%d" % [n["id"], k, lines.size()])
			if n["kind"] != "story" and DIALOGUE.get(String(n["id"]) + "_pre", []).is_empty():
				print("FLOW5 missing intro for ", n["id"])
				bad += 1
		for w in ["moths", "sentinel", "fargate", "farside"]:
			var ex := ResourceLoader.exists("res://art/portraits/portrait_%s_wide.png" % w)
			bad += int(not ex)
			print("FLOW5 art %s %s" % [w, ex])
		for f in ["res://art/ui/map_ch5.jpg", "res://art/ui/bg_ch5.jpg", "res://art/ui/charms/bell.png", "res://art/ui/charms/letter.png"]:
			bad += int(not ResourceLoader.exists(f))
			print("FLOW5 file %s %s" % [f, ResourceLoader.exists(f)])
		for k in ["5:1", "5:2", "5:3", "5:4"]:
			var have := SKIRMISHES.has(k) or ROAD_EVENTS.has(k)
			bad += int(not have)
			print("FLOW5 road %s %s" % [k, "skirmish" if SKIRMISHES.has(k) else ("event" if ROAD_EVENTS.has(k) else "MISSING")])
		print("FLOW5 music key ", _wanted_music())
		# The new charms: the Bell dazes the opening foe.
		charms_owned = ["lantern", "bell", "letter"]
		charms_equipped = ["bell", "letter"]
		_sync_charms()
		chapter_started = true
		pick_root.visible = false
		current_node = CH5_NODES[1]
		_start_encounter()
		var dazed: bool = enemy.get("dazed", false)
		bad += int(not dazed)
		print("FLOW5 bell dazes the %s: %s" % [enemy.get("name", "?"), dazed])
		charms_equipped = []
		_sync_charms()
		chapter_started = true
		chapter = 5
		_show_finale()
		var lvl6 := party_level == 6
		_on_finale_done()
		print("FLOW5 after ch5: chapter=%d level=%d note=%s" % [chapter, party_level, map_note.text])
		var all_ok: bool = ok5 and lvl6 and chapter == 5 and bad == 0
		print("FLOW5 ", "ALL PASSED" if all_ok else "FAILED")
		_delete_save()
		get_tree().quit()
		return
	for flag in ["--m5-shot-map", "--m5-shot-deep", "--m5-shot-span", "--m5-shot-fargate", "--m5-shot-finale", "--m5-shot-event"]:
		if flag in uargs:
			chapter = 5
			party_level = 5
			chapter_started = true
			pick_root.visible = false
			var nid5: String = String(flag).substr(10)
			if nid5 == "map":
				node_idx = 2
				_show_map()
			elif nid5 == "finale":
				_show_finale()
			elif nid5 == "event":
				node_idx = 1
				_show_map()
				_on_stop_pressed(1)
			else:
				for n in CH5_NODES:
					if n["id"] == nid5:
						current_node = n
				_start_encounter()
			await get_tree().create_timer(1.4).timeout
			get_viewport().get_texture().get_image().save_png("res://builds/shot_ch5_%s.png" % nid5)
			_delete_save()
			get_tree().quit()
			return
	if "--sound-check" in uargs: # v4.20 — every spell / foe ability has a voice; battle music follows the fight
		var fails := 0
		for h in heroes:
			for sp in h["spells"]:
				var k := _spell_sfx_key(sp)
				fails += int(not sfx.has(k))
				if not sfx.has(k):
					print("SOUND missing spell sound ", k)
		var used := {}
		for ek in ENEMY_DEFS:
			for ab in ENEMY_DEFS[ek].get("abilities", []):
				var k2: String = FOE_SFX.get(ab["name"], "")
				fails += int(k2 == "" or not sfx.has(k2))
				if k2 == "" or not sfx.has(k2):
					print("SOUND missing foe sound for ", ab["name"])
				used[k2] = true
		for k3 in ["relic_fire", "ward_block", "stone_press"]:
			fails += int(not sfx.has(k3))
		print("SOUND spells+foes covered: %d foe sounds in use" % used.size())
		fails += int(not (music_tracks.has("battle") and music_tracks.has("boss")))
		chapter = 1
		chapter_started = true
		pick_root.visible = false
		var step := func(label: String, want: String) -> int:
			await get_tree().create_timer(0.6).timeout
			print("SOUND %-34s music=%s (want %s)" % [label, music_key, want])
			return int(music_key != want)
		_show_map()
		fails += await step.call("on the map", "ch1")
		current_node = NODES[1] # Forest Road
		map_root.visible = false
		_start_encounter()
		dlg_root.visible = true
		fails += await step.call("story card before the wolves", "ch1")
		dlg_root.visible = false
		fails += await step.call("wolves fight", "battle")
		dlg_root.visible = true
		fails += await step.call("a card mid-fight keeps it", "battle")
		dlg_root.visible = false
		battle_over = true
		fails += await step.call("fight won", "ch1")
		current_node = NODES[3] # Entrance Hall
		_start_encounter()
		dlg_root.visible = false
		fails += await step.call("Entrance Hall (boss)", "boss")
		current_node = _skirmish_node(2)
		_start_encounter()
		dlg_root.visible = false
		fails += await step.call("road skirmish", "battle")
		current_node = NODES[4] # the Sealed Door — a song
		_start_encounter()
		dlg_root.visible = false
		fails += await step.call("song at the Sealed Door", "ch1")
		print("SOUND %s (%d failed)" % ["ALL PASSED" if fails == 0 else "FAILED", fails])
		get_tree().quit()
		return
	if "--map-click-check" in uargs:
		chapter = 1
		node_idx = 2
		chapter_started = true
		pick_root.visible = false
		_show_map()
		var fails := 0
		(map_rows[3] as Button).pressed.emit()
		await get_tree().create_timer(0.1).timeout
		fails += int(not (map_card.visible and not map_card_go.visible))
		print("MAPCLICK locked stop -> card=%s go=%s kind=%s" % [map_card.visible, map_card_go.visible, map_card_kind.text])
		(map_rows[0] as Button).pressed.emit()
		await get_tree().create_timer(0.1).timeout
		fails += int(not (map_card.visible and not map_card_go.visible))
		print("MAPCLICK cleared stop -> card=%s go=%s kind=%s" % [map_card.visible, map_card_go.visible, map_card_kind.text])
		(map_rows[2] as Button).pressed.emit()
		await get_tree().create_timer(0.1).timeout
		fails += int(not (map_card.visible and map_card_go.visible))
		var r := Rect2(map_card.position, map_card.size)
		for k in range(5):
			fails += int(r.has_point(MAP_STOPS[1][k]))
		map_card_go.pressed.emit()
		await get_tree().create_timer(0.1).timeout
		fails += int(map_root.visible or not dlg_root.visible or current_node["id"] != "sk1_2")
		print("MAPCLICK set out -> map=%s dialogue=%s node=%s (road skirmish first)" % [map_root.visible, dlg_root.visible, current_node["id"]])
		# Win the skirmish: the road clears, the token walks on, and the
		# next Set out reaches the cave with the road bonus waiting.
		dlg_root.visible = false
		_after_node_won()
		fails += int(not (map_root.visible and road_done.has("1:2") and int(next_fight.get("mana", 0)) == 2 and _token_stop() == 2 and current_node["id"] == "cave"))
		print("MAPCLICK skirmish won -> road_done=%s bonus=%s token=%d node=%s" % [road_done, next_fight, _token_stop(), current_node["id"]])
		(map_rows[2] as Button).pressed.emit()
		await get_tree().create_timer(0.1).timeout
		map_card_go.pressed.emit()
		await get_tree().create_timer(0.1).timeout
		fails += int(map_root.visible or not dlg_root.visible or current_node["id"] != "cave")
		print("MAPCLICK set out again -> node=%s" % current_node["id"])
		dlg_root.visible = false
		_start_encounter()
		var exp_mana: int = 2 + (3 if lantern_on else 0)
		fails += int(not next_fight.is_empty() or int(mana[Board.DAWN]) < 0 or int(mana[heroes[party_idx[0]]["colour"]]) != (exp_mana if heroes[party_idx[0]]["colour"] == Board.DAWN else 2))
		print("MAPCLICK cave fight opens with mana %s (bonus spent=%s)" % [mana, next_fight.is_empty()])
		print("MAPCLICK %s (%d failed)" % ["ALL PASSED" if fails == 0 else "FAILED", fails])
		get_tree().quit()
	if "--event-check" in uargs: # v4.18 road events, loot and charms
		var fails := 0
		chapter = 1
		node_idx = 3
		chapter_started = true
		pick_root.visible = false
		road_done = ["1:2"]
		_show_map()
		fails += int(_token_stop() != 2)
		(map_rows[3] as Button).pressed.emit()
		await get_tree().create_timer(0.1).timeout
		print("EVENT card: %s" % map_card_kind.text.replace("\n", " | "))
		map_card_go.pressed.emit()
		await get_tree().create_timer(0.1).timeout
		fails += int(not (event_root.visible and event_choices.get_child_count() == 2 and event_title.text == "The Old Shrine"))
		print("EVENT shown: %s, %d choices" % [event_title.text, event_choices.get_child_count()])
		_on_event_choice(1) # take the offering bowl
		await get_tree().create_timer(0.1).timeout
		fails += int(not (charms_owned.has("muffle") and charms_equipped == ["lantern", "muffle"] and next_fight == {"foe_mana": 3} and road_done.has("1:3")))
		print("EVENT chose bowl -> owned=%s worn=%s next=%s" % [charms_owned, charms_equipped, next_fight])
		_close_event()
		fails += int(not (map_root.visible and _token_stop() == 3 and current_node["id"] == "hall"))
		_on_node_clicked(3)
		dlg_root.visible = false
		_start_encounter()
		fails += int(int(enemy_mana[0]) != 3 or not next_fight.is_empty())
		print("EVENT hall opens: foe mana %s (Slam is Ember), next_fight now %s" % [enemy_mana, next_fight])
		enemy["hp"] = 0
		battle_over = true
		_after_node_won()
		await get_tree().create_timer(0.1).timeout
		fails += int(not (charms_owned.has("wardstone") and not charms_equipped.has("wardstone") and event_root.visible and node_idx == 4))
		print("EVENT hall won -> found card=%s '%s', worn=%s" % [event_root.visible, event_title.text, charms_equipped])
		event_root.visible = false
		_open_satchel()
		_toggle_charm("wardstone")
		fails += int(charms_equipped.has("wardstone"))
		print("SATCHEL third charm -> '%s'" % satchel_note.text)
		_toggle_charm("lantern")
		_toggle_charm("wardstone")
		fails += int(not (charms_equipped == ["muffle", "wardstone"] and not lantern_on))
		print("SATCHEL swap -> worn=%s lantern_on=%s" % [charms_equipped, lantern_on])
		satchel_root.visible = false
		current_node = NODES[2]
		_start_encounter()
		fails += int(ward != 8 or int(mana[Board.DAWN]) != 0)
		_set_enemy("porter")
		fails += int(not _surge_of().is_empty())
		print("CHARMS in a fight: ward=%d dawn=%d porter surge %s -> muffled %s" % [ward, mana[Board.DAWN], ENEMY_DEFS["porter"]["surge"], _surge_of()])
		print("EVENT %s (%d failed)" % ["ALL PASSED" if fails == 0 else "FAILED", fails])
		get_tree().quit()
	if "--road-shots" in uargs:
		chapter = 2
		node_idx = 2
		chapter_started = true
		pick_root.visible = false
		road_done = ["2:1"]
		charms_owned = ["lantern", "wardstone", "whetstone"]
		charms_equipped = ["lantern", "wardstone"]
		_sync_charms()
		_show_map()
		await get_tree().create_timer(0.8).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_road_map.png")
		_show_event("2:2")
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_road_event.png")
		_on_event_choice(0)
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_road_result.png")
		event_root.visible = false
		_open_satchel()
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_satchel.png")
		satchel_root.visible = false
		map_root.visible = false
		current_node = CH2_NODES[2]
		_start_encounter()
		await get_tree().create_timer(1.6).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_charm_panel.png")
		get_tree().quit()
	# v4.15 painted map: --map-shot <chapter> <node_idx> [card]; --map-walk
	# shows the token walking from the previous stop.
	for flag in ["--map-shot", "--map-walk"]:
		if flag in uargs:
			var at := uargs.find(flag)
			chapter = int(uargs[at + 1]) if uargs.size() > at + 1 else 1
			node_idx = int(uargs[at + 2]) if uargs.size() > at + 2 else 1
			chapter_started = true
			pick_root.visible = false
			for k in range(1, node_idx): # earlier roads were cleared on the way
				road_done.append("%d:%d" % [chapter, k])
			if "skdone" in uargs:
				road_done.append("%d:%d" % [chapter, node_idx])
			if flag == "--map-walk":
				map_last = Vector2i(chapter, _token_stop() - 1)
			_show_map()
			if "card" in uargs:
				_on_stop_pressed(mini(node_idx, _nodes().size() - 1))
			await get_tree().create_timer(2.4).timeout
			get_viewport().get_texture().get_image().save_png("res://builds/shot_map_ch%d_%d.png" % [chapter, node_idx])
			get_tree().quit()
	for flag in ["--m4-shot-map", "--m4-shot-gate", "--m4-shot-wayfarer", "--m4-shot-hold", "--m4-shot-finale"]:
		if flag in uargs:
			chapter = 4
			party_level = 4
			chapter_started = true
			pick_root.visible = false
			var nid: String = String(flag).substr(10)
			if nid == "map":
				node_idx = 2
				_show_map()
			elif nid == "finale":
				_show_finale()
			else:
				for n in CH4_NODES:
					if n["id"] == nid:
						current_node = n
				_start_encounter()
				if nid == "gate":
					_set_enemy("outrider")
					_refresh()
			await get_tree().create_timer(1.2).timeout
			get_viewport().get_texture().get_image().save_png("res://builds/shot_ch4_%s.png" % nid)
			get_tree().quit()
	# v4.6 readability shots: the explainer card, and a mid-fight panel with
	# meters part-filled and the eye showing.
	if "--tip-shot" in uargs:
		pick_root.visible = false
		_show_enemy_tip()
		await get_tree().create_timer(0.8).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_enemy_tip.png")
		get_tree().quit()
	if "--eye-shot" in uargs:
		pick_root.visible = false
		chapter = 1
		chapter_started = true
		current_node = NODES[1] # Forest Road: the wolves
		_start_encounter()
		await get_tree().create_timer(1.6).timeout
		enemy_mana[1] = 4
		enemy_mana[4] = 8
		_refresh()
		await get_tree().create_timer(0.4).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_enemy_eye.png")
		get_tree().quit()
	if "--glow-shot" in uargs:
		pick_root.visible = false
		chapter = 1
		chapter_started = true
		current_node = NODES[1]
		_start_encounter()
		await get_tree().create_timer(1.6).timeout
		mana[heroes[party_idx[0]]["colour"]] = 30
		mana[heroes[party_idx[1]]["colour"]] = 30 if "--all-lit" in uargs else 8
		if "--all-lit" in uargs:
			mana[heroes[party_idx[2]]["colour"]] = 30
		_refresh()
		await get_tree().create_timer(float(uargs[uargs.find("--glow-shot") + 1]) if uargs.size() > uargs.find("--glow-shot") + 1 else 0.5).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_glow.png")
		get_tree().quit()
	if "--feedback-shot" in uargs:
		pick_root.visible = false
		_open_options()
		await get_tree().create_timer(0.4).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_opts.png")
		_open_feedback()
		await get_tree().create_timer(0.4).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_feedback.png")
		get_tree().quit()
		return
	if "--turn-shot" in uargs:
		pick_root.visible = false
		current_node = NODES[1]
		_start_encounter()
		await get_tree().create_timer(1.8).timeout
		_set_turn("enemy")
		_telegraph_enemy_swap(9, 10)
		await get_tree().create_timer(0.3).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_turn_enemy.png")
		await get_tree().create_timer(1.2).timeout
		_set_turn("player")
		await get_tree().create_timer(0.3).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_turn_player.png")
		get_tree().quit()
	if "--tut-skip-check" in uargs:
		pick_root.visible = false
		chapter = 1
		chapter_started = true
		current_node = NODES[1]
		tut_pending = true
		_start_encounter()
		while tut_root == null or not tut_root.visible:
			await get_tree().create_timer(0.2).timeout
		var skipb: Button = null
		for c in tut_card.find_children("*", "Button", true, false):
			if (c as Button).text == "Skip tutorial":
				skipb = c
		skipb.pressed.emit()
		await get_tree().create_timer(0.3).timeout
		print("TUTSKIP active=%s seen=%s overlay=%s tip_card=%s hint=%s" % [tut_active, seen_tutorial, tut_root.visible, tip_root != null and tip_root.visible, hint_cells])
		get_tree().quit()
		return
	if "--tut-test" in uargs:
		# Drives the guided battle end to end: screenshots each card
		# (builds/tut_N.png), presses Next, makes the ringed swap, casts.
		pick_root.visible = false
		chapter = 1
		chapter_started = true
		current_node = NODES[1]
		tut_pending = true
		_start_encounter()
		var shots := 0
		var last := ""
		var seen_steps: Array = []
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 90000:
			await get_tree().create_timer(0.25).timeout
			if not tut_active and shots > 0:
				break
			if tut_waiting.has("spell_ready") and not busy:
				mana[heroes[party_idx[0]]["colour"]] = 20 # test only: make a spell ready
				_refresh()
			if tut_waiting.has("pre_enemy") and not busy and turn_side == "player" and not tut_root.visible:
				var hm := _tut_pick_move()
				_player_swap(hm.x, hm.y) # the extra-turn swap
				continue
			if tut_root == null or not tut_root.visible or tut_step == last:
				continue
			await get_tree().create_timer(0.35).timeout
			shots += 1
			last = tut_step
			seen_steps.append(tut_step)
			if DisplayServer.get_name() != "headless":
				get_viewport().get_texture().get_image().save_png("res://builds/tut_%d.png" % shots)
			if tut_mode == "act" and tut_waiting.has("matched"):
				var a: int = hint_cells[0]
				var b2: int = hint_cells[1]
				_tut_hide()
				_player_swap(a, b2)
			elif tut_mode == "act" and tut_waiting.has("cast"):
				var rs := _tut_ready_spell()
				_tut_hide()
				(rs[0] as Button).pressed.emit()
			else:
				tut_next_btn.pressed.emit()
		print("TUT steps: ", seen_steps)
		print("TUT done active=%s seen=%s enemy_tip=%s battle_over=%s" % [tut_active, seen_tutorial, seen_enemy_tip, battle_over])
		get_tree().quit()
		return
	if "--log-shot" in uargs:
		# A busy log + the starve float, to check the log glass holds it.
		pick_root.visible = false
		current_node = NODES[1]
		_start_encounter()
		await get_tree().create_timer(1.6).timeout
		_log("Dire Wolves's Shatter match — Serra takes 6.")
		_log("The Ember match leaves a BLAZING Relic — match it again to unleash it.")
		_log("The Ember match leaves a Relic — match it again to unleash it.")
		_log("Dire Wolves banks 4 Leaf from its match — Bite READY.")
		denied_move = {1: 4}
		_report_denied()
		await get_tree().create_timer(0.3).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_log.png")
		get_tree().quit()
	if "--bar-shot" in uargs:
		pick_root.visible = false
		heroes[0]["hp"] = int(heroes[0]["max"] * 0.9) # Serra — green band
		heroes[1]["hp"] = int(heroes[1]["max"] * 0.4) # Thal — yellow band
		heroes[2]["hp"] = int(heroes[2]["max"] * 0.15) # Edwin — red band
		_refresh()
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_bars.png")
		get_tree().quit()
	if "--warden-shot" in uargs:
		chapter = 2
		chapter_started = true
		for n in CH2_NODES:
			if n["id"] == "niches":
				current_node = n
		pick_root.visible = false
		_start_encounter()
		_set_enemy("warden")
		enemy["hp"] = 70 # mid-fight: the bar should read yellow
		_refresh()
		await get_tree().create_timer(0.6).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_warden.png")
		get_tree().quit()
	if "--m1-shot-pick" in uargs:
		await get_tree().create_timer(1.2).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_pick.png")
		get_tree().quit()
	if "--m1-shot-clear" in uargs:
		pick_root.visible = false
		chapter_started = true
		current_node = NODES[1]
		node_idx = 1
		_start_encounter()
		enemy["hp"] = 0
		_check_end()
		await get_tree().create_timer(1.6).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_clear.png")
		get_tree().quit()
	if "--m1-shot-map" in uargs:
		pick_root.visible = false
		chapter_started = true
		node_idx = 2
		_show_map()
		await get_tree().create_timer(1.2).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_map.png")
		get_tree().quit()
	if "--m1-shot-dlg" in uargs:
		pick_root.visible = false
		current_node = NODES[1]
		_show_dialogue(DIALOGUE["road_pre"], Callable())
		await get_tree().create_timer(1.2).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_dlg.png")
		get_tree().quit()
	if "--m1-shot-door" in uargs:
		pick_root.visible = false
		chapter_started = true
		current_node = NODES[4]
		_start_encounter()
		await get_tree().create_timer(1.4).timeout
		get_viewport().get_texture().get_image().save_png("res://builds/shot_door.png")
		get_tree().quit()
	var vi := uargs.find("--video")
	if vi >= 0 and vi + 1 < uargs.size():
		_video_scene(String(uargs[vi + 1]))
		return
	var mi := uargs.find("--m1-sim")
	if mi >= 0 and mi + 1 < uargs.size():
		if String(uargs[mi + 1]).begins_with("sk"):
			# v4.17: --m1-sim sk<chapter>_<stop> runs a road skirmish.
			var parts := String(uargs[mi + 1]).substr(2).split("_")
			chapter = int(parts[0])
			while party_level < chapter:
				party_level += 1
				for h in heroes:
					h["max"] += 4
					h["hp"] = h["max"]
			current_node = _skirmish_node(int(parts[1]))
		else:
			for n in NODES + CH2_NODES + CH3_NODES + CH4_NODES + CH5_NODES:
				if n["id"] == uargs[mi + 1]:
					current_node = n
					var nch := 1
					if CH2_NODES.has(n):
						nch = 2
					elif CH3_NODES.has(n):
						nch = 3
					elif CH4_NODES.has(n):
						nch = 4
					elif CH5_NODES.has(n):
						nch = 5
					chapter = nch
					while party_level < nch:
						party_level += 1
						for h in heroes:
							h["max"] += 4
							h["hp"] = h["max"]
		pick_root.visible = false
		chapter_started = true
		Engine.time_scale = 4.0
		# v4.5 difficulty harness: --sim-speed N, --sim-bot casual|expert.
		var spi := uargs.find("--sim-speed")
		if spi >= 0 and spi + 1 < uargs.size():
			Engine.time_scale = float(uargs[spi + 1])
		var sbi := uargs.find("--sim-bot")
		if sbi >= 0 and sbi + 1 < uargs.size():
			sim_bot = String(uargs[sbi + 1])
		_start_encounter()
		if mode == "sing":
			_sim_sing()
		else:
			_sim_battle()

## Fullscreen done properly (v0.6.1 — Craig: at v0.6 the game went
## fullscreen as a small box in the top-left). The project now stretches
## with aspect "expand", so the window can be any size; the whole
## 1280x720 UI is gathered into a wrapper that stays CENTRED, and a
## painted backdrop (CanvasLayer, viewport-sized) fills whatever margin
## remains around it.
func _finish_layout() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -1
	add_child(layer)
	var bd := TextureRect.new()
	bd.texture = load("res://art/backdrop.jpg")
	bd.set_anchors_preset(Control.PRESET_FULL_RECT)
	bd.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bd.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bd.modulate = Color(0.45, 0.43, 0.5)
	bd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(bd)
	# v4.17: a carved walnut-and-gold frame hugs the stage, so any margin
	# the window leaves is artwork, not a dull band. Its opening is the
	# stage; past its outer edge (very wide or tall windows) the dimmed
	# backdrop carries on.
	border_rect = TextureRect.new()
	border_rect.texture = load("res://art/ui/border_frame.jpg")
	border_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	border_rect.stretch_mode = TextureRect.STRETCH_SCALE
	border_rect.size = BORDER_SIZE
	border_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(border_rect)
	world = Control.new()
	world.custom_minimum_size = DESIGN_SIZE
	world.size = DESIGN_SIZE
	world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kids: Array = []
	for c in get_children():
		if c is Control:
			kids.append(c)
	add_child(world)
	for c in kids:
		remove_child(c)
		world.add_child(c)
	_layout_center()
	get_tree().root.size_changed.connect(_layout_center)

func _layout_center() -> void:
	if world == null:
		return
	world.position = (get_viewport_rect().size - DESIGN_SIZE) * 0.5
	if border_rect != null:
		border_rect.position = world.position - BORDER_OPENING
	_update_rotate_hint()

# v4.19 — in a browser held upright the 16:9 stage shrinks to a strip, so
# ask the player to turn the phone. Web only; desktop windows never see it.
var rotate_layer: CanvasLayer
var rotate_box: Control

func _update_rotate_hint() -> void:
	if not OS.has_feature("web"):
		return
	var win := get_tree().root.size
	var upright := win.y > win.x
	if upright and rotate_layer == null:
		rotate_layer = CanvasLayer.new()
		rotate_layer.layer = 100
		add_child(rotate_layer)
		rotate_box = Control.new()
		rotate_box.mouse_filter = Control.MOUSE_FILTER_STOP # nothing behind takes taps
		rotate_layer.add_child(rotate_box)
		var bg := ColorRect.new()
		bg.color = Color(0.07, 0.05, 0.1)
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		rotate_box.add_child(bg)
		var gem := TextureRect.new()
		gem.name = "gem"
		gem.texture = load("res://art/gems/gem_singing.png")
		gem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rotate_box.add_child(gem)
		var lbl := Label.new()
		lbl.name = "lbl"
		lbl.text = "EVERWOOD\n\nTurn your phone sideways ⟳\nto play."
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_override("font", font_title)
		lbl.add_theme_color_override("font_color", Color("#f3d58a"))
		rotate_box.add_child(lbl)
	if rotate_layer == null:
		return
	rotate_layer.visible = upright
	if upright:
		var vs := get_viewport_rect().size
		rotate_box.size = vs
		var gem: TextureRect = rotate_box.get_node("gem")
		gem.size = Vector2(vs.x * 0.3, vs.x * 0.3)
		gem.position = Vector2(vs.x * 0.35, vs.y * 0.5 - vs.x * 0.42)
		var lbl: Label = rotate_box.get_node("lbl")
		lbl.add_theme_font_size_override("font_size", int(vs.x * 0.05))
		lbl.size = Vector2(vs.x, vs.x * 0.5)
		lbl.position = Vector2(0, vs.y * 0.5)

func _load_gem_textures() -> void:
	gem_tex = []
	for f in GEM_FILES:
		gem_tex.append(load("res://art/gems/gem_%s.png" % f))
	relic_tex = []
	for f in ["ember", "leaf", "rune", "dawn", "shadow", "shatter"]:
		relic_tex.append(load("res://art/gems/relic_%s.png" % f))
	# Soft round particle dot, generated once.
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(32):
			var d := Vector2(x - 16, y - 16).length() / 16.0
			var a: float = clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	dot_tex = ImageTexture.create_from_image(img)
	# Gold ring for relic gems (tinted warm gold / blazing orange at use).
	var rimg := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(128):
			var d := Vector2(x - 64, y - 64).length()
			var a2: float = clampf(1.0 - absf(d - 54.0) / 7.0, 0.0, 1.0)
			rimg.set_pixel(x, y, Color(1, 1, 1, a2))
	ring_tex = ImageTexture.create_from_image(rimg)

func _build_data() -> void:
	heroes = [
		{"name": "Serra", "role": "Fighter", "hp": 48, "max": 48, "colour": Board.EMBER, "portrait": "serra",
			"spells": [
				{"name": "Heavy Blow", "cost": 7, "kind": "dmg", "amount": 10, "desc": "10 damage"},
				{"name": "Shield Wall", "cost": 6, "kind": "shield", "amount": 10, "desc": "+10 Ward"},
				{"name": "Shield Bash", "cost": 5, "kind": "daze", "amount": 4, "desc": "4 dmg + Daze"}]},
		{"name": "Thal", "role": "Druid", "hp": 38, "max": 38, "colour": Board.LEAF, "portrait": "thal",
			"spells": [
				{"name": "Vine Snare", "cost": 7, "kind": "drain", "amount": 6, "desc": "6 dmg, drains 4"},
				{"name": "Wild Growth", "cost": 8, "kind": "heal_all", "amount": 4, "desc": "Heal party 4"},
				{"name": "Overgrow", "cost": 5, "kind": "convert", "amount": 4, "desc": "4 Ember → Leaf"}]},
		{"name": "Edwin", "role": "Wizard", "hp": 30, "max": 30, "colour": Board.RUNE, "portrait": "edwin",
			"spells": [
				{"name": "Magic Missile", "cost": 5, "kind": "dmg", "amount": 7, "desc": "7 damage"},
				{"name": "Arcane Nova", "cost": 11, "kind": "dmg", "amount": 14, "desc": "14 damage"},
				{"name": "Transmute", "cost": 7, "kind": "wildify", "amount": 3, "desc": "Make 3 ★ wild"}]},
		{"name": "Pell", "role": "Cleric", "hp": 40, "max": 40, "colour": Board.DAWN, "portrait": "pell",
			"spells": [
				{"name": "Cure Wounds", "cost": 6, "kind": "heal_lowest", "amount": 12, "desc": "Heal weakest 12"},
				{"name": "Smite", "cost": 8, "kind": "dmg", "amount": 8, "desc": "8 damage"},
				{"name": "Blessing", "cost": 7, "kind": "bless", "amount": 6, "desc": "Heal 6 · +5 Ward"}]},
		{"name": "Bram", "role": "Rogue", "hp": 36, "max": 36, "colour": Board.SHADOW, "portrait": "bram",
			"spells": [
				{"name": "Poison Shiv", "cost": 6, "kind": "poison", "amount": 5, "desc": "5 dmg + poison"},
				{"name": "Sneak Attack", "cost": 10, "kind": "sneak", "amount": 9, "desc": "9 dmg · ×2 poisoned"},
				{"name": "Smoke Bomb", "cost": 8, "kind": "shuffle", "amount": 0, "desc": "Shuffle the board"}]},
	]
	# The enemy is set per encounter from ENEMY_DEFS (M1) via _set_enemy().

func _setup_audio() -> void:
	_ensure_audio_buses()
	for n in ["click", "nomatch", "match", "shatter", "spell", "heal", "slam", "hurt", "victory", "defeat", "relic", "turn_player", "turn_enemy"]:
		sfx[n] = load("res://art/audio/sfx_%s.ogg" % n)
	# v4.20: a voice for every spell and foe ability, plus a few battle
	# extras. Each is optional — a missing file falls back to the old sound.
	var extra: Array = ["relic_fire", "ward_block", "stone_press"]
	for h in heroes:
		for sp in h["spells"]:
			extra.append(_spell_sfx_key(sp))
	for k in FOE_SFX.values():
		if not extra.has(k):
			extra.append(k)
	for n in extra:
		var path := "res://art/audio/sfx_%s.ogg" % n
		if ResourceLoader.exists(path):
			sfx[n] = load(path)
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		sfx["pool_%d" % i] = p
	# v4.14: one track per chapter (tools/make_music.py); the original
	# loop stays as the Everwood theme for the title and party pick.
	for key in ["theme", "ch1", "ch2", "ch3", "ch4", "ch5", "battle", "boss"]:
		var path := "res://art/audio/music_loop.ogg" if key == "theme" else "res://art/audio/music_%s.ogg" % key
		if not ResourceLoader.exists(path):
			continue # v4.20: battle / boss tracks are optional
		var st: AudioStreamOggVorbis = load(path)
		st.loop = true
		music_tracks[key] = st
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	add_child(music_player)
	music_player_b = AudioStreamPlayer.new()
	music_player_b.bus = "Music"
	add_child(music_player_b)
	_set_music(_wanted_music())
	var mt := Timer.new()
	mt.wait_time = 0.4
	mt.autostart = true
	mt.timeout.connect(func() -> void: _set_music(_wanted_music()))
	add_child(mt)

var music_tracks := {}
var music_player_b: AudioStreamPlayer
var music_key := ""
var music_tw: Tween

## Title and party pick play the Everwood theme; everything inside a
## chapter (map, dialogue, battles, finale) plays that chapter's track.
func _wanted_music() -> String:
	if title_root != null or (pick_root != null and pick_root.visible):
		return "theme"
	if _fight_music_on():
		var boss: bool = BOSS_NODES.has(String(current_node.get("id", ""))) and not current_node.get("skirmish", false)
		var k := "boss" if boss else "battle"
		if music_tracks.has(k):
			return k
		if music_tracks.has("battle"):
			return "battle"
	return "ch%d" % _music_chapter()

## v4.20 — battle music takes over once a fight is on screen and playable
## (story cards before it keep the chapter's music), and hands back to the
## chapter track when the fight ends. Song stops keep the chapter's music.
## v4.22: chapters past the last track fall back to the newest one.
func _music_chapter() -> int:
	var c := clampi(chapter, 1, 5)
	while c > 1 and not music_tracks.has("ch%d" % c):
		c -= 1
	return c

const BOSS_NODES := ["hall", "niches", "toll", "wayfarer", "span"]
var fight_live := false

func _fight_music_on() -> bool:
	var in_fight: bool = mode == "battle" and chapter_started and not battle_over and not enemy_artwork \
		and map_root != null and not map_root.visible and (finale_root == null or not finale_root.visible)
	if not in_fight:
		fight_live = false
		return false
	if not dlg_root.visible:
		fight_live = true
	return fight_live

## Crossfade to a track (no-op if it's already playing).
func _set_music(key: String) -> void:
	if key == music_key or not music_tracks.has(key):
		return
	music_key = key
	if music_tw != null and music_tw.is_valid():
		music_tw.kill()
	var old := music_player
	music_player = music_player_b
	music_player_b = old
	music_player.stream = music_tracks[key]
	music_player.volume_db = -36.0
	music_player.play()
	var tw := create_tween()
	music_tw = tw
	tw.set_parallel(true)
	tw.tween_property(music_player, "volume_db", 0.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if old.playing:
		tw.tween_property(old, "volume_db", -40.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(old.stop)

## v4.20 sound keys: "spell_heavy_blow", "foe_bite", …
func _spell_sfx_key(sp: Dictionary) -> String:
	return "spell_" + String(sp["name"]).to_lower().replace(" ", "_").replace("-", "_")

func _play_spell_sfx(sp: Dictionary) -> void:
	var k := _spell_sfx_key(sp)
	if sfx.has(k):
		_play(k)
	else:
		_play("heal" if sp["kind"] in ["heal_lowest", "heal_all", "bless"] else "spell")

## Foe abilities share sounds where the action is the same.
const FOE_SFX := {
	"Bite": "foe_bite", "Throat-Bite": "foe_bite",
	"Hamstring": "foe_lunge", "Pounce": "foe_lunge",
	"Gnaw": "foe_swarm", "Swarm": "foe_swarm",
	"Dive": "foe_dive", "Screech": "foe_screech",
	"Slam": "foe_slam", "Set Down": "foe_slam",
	"Hoist": "foe_crash", "Seal Brand": "foe_brand",
	"Toll Bell": "foe_bell", "Waybell": "foe_bell",
	"Reckon": "foe_reckon", "Glare": "foe_glare",
	"Lance": "foe_lance", "Trample": "foe_trample", "Haul": "foe_quake",
	"Mend": "foe_mend", "Re-Knit": "foe_mend", "Overhaul": "foe_mend", "Tithe": "foe_mend",
	"Kindle": "foe_kindle",
	# v4.22 Chapter 5
	"Gorge": "foe_swarm", "Corrode": "foe_corrode", "Dust Storm": "foe_dive",
	"Rebuild": "foe_mend", "Stonefist": "foe_stonefist", "Rune Flare": "foe_glare",
}

func _play_foe_sfx(ab: Dictionary, fallback: String) -> void:
	var k: String = FOE_SFX.get(ab["name"], "")
	if k != "" and sfx.has(k):
		_play(k)
	elif fallback != "":
		_play(fallback)

func _play(what: String, pitch := 1.0) -> void:
	if not sfx.has(what):
		return
	for i in range(8):
		var p: AudioStreamPlayer = sfx["pool_%d" % i]
		if not p.playing:
			p.stream = sfx[what]
			p.pitch_scale = pitch
			p.volume_db = 0.0
			p.play()
			return

## Spell buttons as ancient tablets (Craig's v0.3.2 direction): light gold
## while a spell is castable; once spent / unavailable they fall back to a
## grayish slate tablet. The enabled/disabled state drives it — Godot picks
## the disabled stylebox + font colour automatically.
func _tablet(btn: Button) -> void:
	# v4.7: bronze plate with ruby studs; it gilds on hover.
	btn.add_theme_stylebox_override("normal", _plate(UI_BTN))
	btn.add_theme_stylebox_override("hover", _plate(UI_BTN_LIT))
	btn.add_theme_stylebox_override("pressed", _plate(UI_BTN_LIT, Color(0.85, 0.8, 0.75)))
	btn.add_theme_stylebox_override("disabled", _plate(UI_BTN_DULL))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", Color("#f6e3b0"))
	btn.add_theme_color_override("font_hover_color", Color("#fff6da"))
	btn.add_theme_color_override("font_pressed_color", Color("#fff6da"))
	btn.add_theme_color_override("font_disabled_color", Color("#8e8a82"))
	if font_title != null:
		_tfont(btn, false, 4)

## Spell-button styling (v1.2, stone-to-gold in v1.4 per Craig): an
## unpowered spell is a plain stone tablet — warm grey stone, dark rim,
## engraved lettering. The moment it's powered up it turns gold, with a
## 2px trim in the hero's own stone colour. The disabled state drives
## it, so a button gilds itself the instant its mana pool can pay.
func _spell_tablet(btn: Button, colour_idx: int) -> void:
	# v4.7: powered = the gilded bronze plate, faintly tinted toward the
	# hero's own stone colour; unpowered stays the stone tablet.
	var accent := Color.WHITE.lerp(Color(CHEX[colour_idx]), 0.18)
	# v4.8: slim side margins so the spell text never widens the card,
	# and light lettering — the lit plate is dark bronze in the middle.
	for st in [["normal", accent], ["hover", Color(1.15, 1.12, 1.05)], ["pressed", Color(0.85, 0.8, 0.75)]]:
		# v4.17: text stays between the ruby studs; _fit_spell_text
		# steps the font down when a line needs the room.
		var pl := _plate(UI_BTN_LIT, st[1])
		pl.content_margin_left = 19
		pl.content_margin_right = 19
		pl.content_margin_top = 3
		pl.content_margin_bottom = 3
		btn.add_theme_stylebox_override(st[0], pl)
	btn.add_theme_stylebox_override("disabled", _stone_box())
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.add_theme_color_override("font_color", Color("#fff1c8"))
	btn.add_theme_color_override("font_hover_color", Color("#ffffff"))
	btn.add_theme_color_override("font_pressed_color", Color("#ffe9b0"))
	btn.add_theme_color_override("font_disabled_color", Color("#38352d"))
	btn.add_theme_color_override("font_outline_color", Color("#1a0e04"))
	btn.add_theme_constant_override("outline_size", 0) # _spell_life sets 3 when powered

## v4.17: step the font down (10 -> 8) until both lines fit between the
## plate's studs, so no spell text runs over the frame.
func _fit_spell_text(btn: Button) -> void:
	var font := btn.get_theme_font("font")
	if font == null:
		return
	var avail := btn.custom_minimum_size.x - 40.0 # clear of the ruby studs
	var fs := 10
	while fs > 8:
		var widest := 0.0
		for line in btn.text.split("\n"):
			widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		if widest <= avail:
			break
		fs -= 1
	btn.add_theme_font_size_override("font_size", fs)

## The unpowered state (v1.5): a real stone tablet texture in the style
## of Craig's reference sheet — purple-grey, cracked, speckled — stretched
## whole over the button (its aspect already matches the button's).
func _stone_box() -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = STONE_TEX
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 3
	s.content_margin_bottom = 3
	return s

func _spell_box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := _style(bg, border, 2)
	s.set_corner_radius_all(10)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 4
	s.shadow_offset = Vector2(0, 2)
	return s

# ---------------- v4.14 guided first battle ----------------
# Craig: "Do 1, 2 and 3" — 1 = a guided first battle. The first fight of
# the expedition (Forest Road) teaches the rules in place: a spotlight
# with a gold outline on the thing being explained, one short card per
# step, and the steps that need you (swap, cast) wait for you to do it.
# Plays once; skippable on every card; Options → "Replay the tutorial"
# runs it on the current fight (or the next one).
signal tut_signal(name: String)
signal tut_next
signal tut_resume
var tut_active := false
var tut_pending := false
var seen_tutorial := false
var tut_waiting: Array = []
var tut_root: Control
var tut_card: PanelContainer
var tut_title: Label
var tut_body: Label
var tut_next_btn: Button
var tut_glow: ColorRect
var tut_mode := ""
var tut_step := ""
var tut_last_gain := {}
var tut_last_denied := {}
var tut_extra := false
var road_done: Array = [] # v4.17: cleared skirmish keys, "chapter:stop"
var next_fight: Dictionary = {} # v4.18: set up by the road for the next stop: mana (per hero), ward, foe_mana
var charms_owned: Array = ["lantern"] # v4.18
var charms_equipped: Array = ["lantern"]
var charm_panel_lbl: Label
var satchel_btn: Button
var satchel_root: Control
var satchel_list: VBoxContainer
var satchel_note: Label
var event_root: Control
var event_title: Label
var event_body: Label
var event_choices: VBoxContainer
var event_icon: TextureRect
var event_key := ""
var player_bonus := false # v4.16: the current swap is already an extra turn
var tut_hide_eye := false # the red rings wait until the step that explains them

func _start_tutorial() -> void:
	if tut_active or mode != "battle" or battle_over or enemy_artwork:
		return
	tut_active = true
	tut_pending = false
	tut_hide_eye = true
	_refresh_enemy_eye()
	_build_tut_ui()
	_run_tutorial()

func _build_tut_ui() -> void:
	if tut_root != null:
		return
	tut_root = Control.new()
	tut_root.size = Vector2(1280, 720)
	tut_root.z_index = 170
	tut_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tut_root.visible = false
	(world if world != null else self).add_child(tut_root) # v4.19: centred with the stage
	tut_card = PanelContainer.new()
	tut_card.add_theme_stylebox_override("panel", _card_box(Color.WHITE, 16))
	tut_card.mouse_filter = Control.MOUSE_FILTER_STOP
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	tut_card.add_child(vb)
	tut_title = Label.new()
	tut_title.add_theme_font_size_override("font_size", 21)
	tut_title.add_theme_color_override("font_color", Color("#ffd94d"))
	_tfont(tut_title, false, 4)
	vb.add_child(tut_title)
	tut_body = Label.new()
	tut_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tut_body.custom_minimum_size = Vector2(400, 0)
	tut_body.add_theme_font_size_override("font_size", 15)
	tut_body.add_theme_color_override("font_color", Color("#efe6f7"))
	vb.add_child(tut_body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)
	var skip := Button.new()
	skip.text = "Skip tutorial"
	skip.flat = true
	skip.add_theme_font_size_override("font_size", 12)
	skip.add_theme_color_override("font_color", Color("#a99bbd"))
	skip.add_theme_color_override("font_hover_color", Color("#e9dcff"))
	skip.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	skip.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	skip.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	skip.pressed.connect(func() -> void:
		_play("click", 1.0)
		_tut_finish(true))
	row.add_child(skip)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	tut_next_btn = Button.new()
	tut_next_btn.text = "Next →"
	tut_next_btn.custom_minimum_size = Vector2(150, 38)
	_tablet(tut_next_btn)
	tut_next_btn.add_theme_font_size_override("font_size", 17)
	tut_next_btn.pressed.connect(func() -> void:
		_play("click", 1.0)
		tut_next.emit())
	row.add_child(tut_next_btn)

## Show one step. mode: "next" (card + Next, everything blocked),
## "act" (no Next: only the spotlight takes clicks), "done" (no spotlight).
func _tut_show(hole: Rect2, title: String, body: String, m: String, next_text := "Next →") -> void:
	tut_mode = m
	tut_step = title
	for c in tut_root.get_children():
		if c != tut_card:
			c.queue_free()
	if tut_card.get_parent() == null:
		tut_root.add_child(tut_card)
	var has_hole := hole.size.x > 0
	var h := hole.grow(6) if has_hole else Rect2(640, 360, 0, 0)
	var dims := [Rect2(0, 0, 1280, h.position.y), Rect2(0, h.end.y, 1280, 720 - h.end.y),
		Rect2(0, h.position.y, h.position.x, h.size.y), Rect2(h.end.x, h.position.y, 1280 - h.end.x, h.size.y)]
	for r in dims:
		if r.size.x <= 0 or r.size.y <= 0:
			continue
		var d := ColorRect.new()
		d.color = Color(0.0, 0.0, 0.02, 0.64)
		d.position = r.position
		d.size = r.size
		d.mouse_filter = Control.MOUSE_FILTER_STOP
		tut_root.add_child(d)
	if has_hole and m != "act":
		var block := Control.new()
		block.position = h.position
		block.size = h.size
		block.mouse_filter = Control.MOUSE_FILTER_STOP
		tut_root.add_child(block)
	if has_hole:
		var g := ColorRect.new()
		var sh := Shader.new()
		sh.code = TURN_GLOW_SHADER
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("margin", TURN_GLOW_MARGIN)
		mat.set_shader_parameter("fx", 1.0 if _fx_on() else 0.0)
		g.material = mat
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		g.position = h.position - Vector2(TURN_GLOW_MARGIN, TURN_GLOW_MARGIN)
		g.size = h.size + Vector2(TURN_GLOW_MARGIN, TURN_GLOW_MARGIN) * 2.0
		mat.set_shader_parameter("rect_size", g.size)
		tut_root.add_child(g)
	tut_root.move_child(tut_card, -1)
	tut_title.text = title
	tut_body.text = body
	tut_next_btn.text = next_text
	tut_next_btn.visible = m != "act"
	# Beside the board there's room for a narrower card (on the dimmed
	# enemy side), so the spotlit board stays fully visible.
	var beside_board := has_hole and h.get_center().x >= 420 and h.get_center().x <= 860
	tut_body.custom_minimum_size = Vector2(320 if beside_board else 400, 0)
	tut_card.reset_size()
	var cs := tut_card.get_combined_minimum_size()
	tut_card.size = cs
	var pos := Vector2(640 - cs.x * 0.5, 360 - cs.y * 0.5)
	if has_hole:
		var cx := h.get_center().x
		if cx < 420:
			pos = Vector2(h.end.x + 26, h.get_center().y - cs.y * 0.5)
		elif cx > 860:
			pos = Vector2(h.position.x - 26 - cs.x, h.get_center().y - cs.y * 0.5)
		else:
			pos = Vector2(h.end.x + 22, h.get_center().y - cs.y * 0.5)
	pos.x = clampf(pos.x, 8, 1272 - cs.x)
	pos.y = clampf(pos.y, 56, 714 - cs.y)
	tut_card.position = pos
	tut_root.visible = true
	if _fx_on():
		tut_card.modulate.a = 0.0
		create_tween().tween_property(tut_card, "modulate:a", 1.0, 0.2)

func _tut_hide() -> void:
	if tut_root != null:
		tut_root.visible = false

## Wait for one of tut_waiting's events (or the tutorial ending).
func _tut_wait() -> String:
	var e: String = await tut_signal
	return e

## Game-flow hook: if the tutorial is waiting on this moment, hand over
## and hold the game until the step is read.
func _tut_hook(name: String) -> void:
	if not tut_active or not tut_waiting.has(name):
		return
	tut_waiting = []
	tut_signal.emit(name)
	if tut_active:
		await tut_resume

## Non-blocking event (cast, spell ready).
func _tut_notify(name: String) -> void:
	if tut_active and tut_waiting.has(name):
		tut_waiting = []
		tut_signal.emit.call_deferred(name)

func _tut_finish(skipped: bool) -> void:
	if not tut_active:
		return
	tut_active = false
	tut_waiting = []
	_tut_hide()
	hint_cells = []
	seen_tutorial = true
	if not skipped:
		seen_enemy_tip = true # the tutorial covered it; "?" still has the card
	if tips_enabled:
		_save_settings()
	tut_next.emit()
	tut_resume.emit()
	tut_signal.emit("end")
	if skipped and not seen_enemy_tip and not battle_over:
		_show_enemy_tip()

func _tut_pick_move() -> Vector2i:
	var moves := Board.legal_moves(grid)
	var feeds: Array = []
	for ab in enemy.get("def", {}).get("abilities", []):
		feeds.append(int(ab["colour"]))
	var w := {}
	for c in range(5):
		var carried := _hero_for_colour(c) >= 0
		w[c] = (3.0 if feeds.has(c) else 1.2) if carried else 0.6
	var best: Vector2i = moves[0]
	var best_s := -999.0
	for mv in moves:
		var sc := Board.score_swap(grid, mv.x, mv.y, w, 0.8)
		# Teach the plain case first: a 3-in-a-row (no extra turn), so the
		# enemy's turn follows right away.
		var copy := grid.duplicate()
		var tmp = copy[mv.x]
		copy[mv.x] = copy[mv.y]
		copy[mv.y] = tmp
		for g in Board.find_matches(copy)["groups"]:
			if int(g["size"]) >= 4:
				sc -= 100.0
		if sc > best_s:
			best_s = sc
			best = mv
	return best

## A castable spell button right now: [button, hero index] or [].
func _tut_ready_spell() -> Array:
	for hi in range(heroes.size()):
		if not _in_party(hi):
			continue
		for b in hero_cards[hi]["spells"]:
			if not (b as Button).disabled:
				return [b, hi]
	return []

func _run_tutorial() -> void:
	await get_tree().create_timer(1.4).timeout
	while tut_active and busy:
		await get_tree().process_frame
	if not tut_active:
		return
	_refresh()
	var en: String = enemy["name"]
	var board_r := Rect2(board_root.position, Vector2(8 * PITCH - 4, 8 * PITCH - 4))
	var heroes_r := Rect2(Vector2(16, 58), Vector2(348, 647))
	# 1 — the shared board
	_tut_show(board_r, "ONE BOARD, TWO SIDES", "You and the %s play this SAME board and take turns: you swap, then they swap. Your heroes are on the left, your foe on the right." % en, "next")
	await tut_next
	if not tut_active:
		return
	# 2 — your move
	var mv := _tut_pick_move()
	hint_cells = [mv.x, mv.y]
	_refresh()
	tut_waiting = ["matched"]
	_tut_show(board_r, "YOUR MOVE", "Click two neighbouring stones to swap them and line up 3 or more of one colour. Try the pair ringed in green.", "act")
	var e := await _tut_wait()
	if not tut_active or e != "matched":
		return
	# 3 — what your match did
	var parts: Array = []
	var gk: Array = tut_last_gain.keys()
	gk.sort()
	for c in gk:
		var hi := _hero_for_colour(c)
		parts.append("+%d %s → %s" % [tut_last_gain[c], CNAME[c], heroes[hi]["name"] if hi >= 0 else "no one"])
	var body := ""
	if parts.is_empty():
		body = "Grey Shatter stones don't charge anyone — they hit the %s for damage straight away." % en
	else:
		body = "Your match charged your heroes: %s. Each hero's spells are paid for in their own colour." % ", ".join(parts)
	if not tut_last_denied.is_empty():
		var dk: Array = tut_last_denied.keys()
		body += " And every %s you take is one the %s can never have." % [CNAME[dk[0]], en]
	if tut_extra:
		body += " You lined up 4 or more, so you get an EXTRA TURN — swap again."
	_tut_show(heroes_r, "STONES CHARGE HEROES", body, "next")
	await tut_next
	_tut_hide()
	if not tut_active:
		return
	# 4 — their turn (arm the next event BEFORE releasing the game)
	tut_waiting = ["pre_enemy"]
	tut_resume.emit.call_deferred() # deferred: we must be awaiting before the game moves on
	e = await _tut_wait()
	if not tut_active or e != "pre_enemy":
		return
	var enemy_r := Rect2(epanel.position, epanel.size)
	_tut_show(enemy_r, "NOW: %s TURN" % _poss(en).to_upper(), "Next it's their turn — watch the gold outline jump to their side. Each turn they first use any attack that's READY, then make ONE swap. Only THEIR own matches fill these meters." , "next", "Watch them →")
	await tut_next
	_tut_hide()
	if not tut_active:
		return
	# 5 — your turn again, and the red rings
	tut_waiting = ["player_again"]
	tut_resume.emit.call_deferred() # deferred: we must be awaiting before the game moves on
	e = await _tut_wait()
	if not tut_active or e != "player_again":
		return
	tut_hide_eye = false
	_refresh_enemy_eye()
	_tut_show(board_r, "YOUR TURN AGAIN", "The gold outline is back on your heroes. Red rings on the board mark the match the %s want next — take those stones or break them up, and they go hungry." % en, "next")
	await tut_next
	_tut_hide()
	if not tut_active:
		return
	# 6 — cast a spell (as soon as one is ready on your turn)
	if _tut_ready_spell().is_empty():
		tut_waiting = ["spell_ready"]
		tut_resume.emit.call_deferred() # deferred: we must be awaiting before the game moves on
		e = await _tut_wait()
		if not tut_active or e != "spell_ready":
			return
	else:
		tut_resume.emit.call_deferred() # deferred: we must be awaiting before the game moves on
	while tut_active and (busy or turn_side != "player"):
		await get_tree().process_frame
	var rs := _tut_ready_spell()
	if tut_active and not rs.is_empty():
		var btn: Button = rs[0]
		var hname: String = heroes[rs[1]]["name"]
		var spname := btn.text.split("(")[0].strip_edges()
		tut_waiting = ["cast"]
		_tut_show(Rect2(btn.global_position, btn.size), "CAST A SPELL", "%s's %s is lit up gold — it's ready. Casting is free and doesn't end your turn: cast as many as you can afford, then swap. Click it now." % [hname, spname], "act")
		e = await _tut_wait()
		if not tut_active or e != "cast":
			return
		await get_tree().create_timer(0.9).timeout
		while tut_active and busy:
			await get_tree().process_frame
	if not tut_active:
		return
	# 7 — the last two rules
	_tut_show(Rect2(), "TWO MORE THINGS", "Grey Shatter stones deal damage straight away — on either side's turn. Match 4 or more for an EXTRA TURN (one in a row), and the stone becomes a Relic: match it again for a free spell. Now finish the fight!", "done", "Let's fight!")
	await tut_next
	_tut_finish(false)

# ---------------- v4.11 whose turn ----------------
# Craig: "It's not clear which side is going." Every handover now says so
# four ways: a ribbon across the board ("YOUR TURN" gold / "DIRE WOLVES'
# TURN" red), a glowing frame around the side that's acting (the other
# side dims a little), the board's rune frame warming gold or red, and
# the title-bar line. The enemy's chosen swap is ringed for a beat before
# it moves, so you see what it did.
var turn_side := "player"
var turn_glow_heroes: ColorRect
var turn_glow_enemy: ColorRect
# v4.13 (Craig: "dim the waiting side more"): a dark veil fades over
# whichever side is waiting. A veil, not a modulate, so hit flashes and
# heal glows (which tween the cards' own modulate) never fight it; damage
# numbers and spell light (z 55–60) still draw on top of it.
var turn_veil_heroes: Panel
var turn_veil_enemy: Panel
const VEIL_ALPHA := 0.58
const TURN_GLOW_MARGIN := 26.0
# v4.12 (Craig: "add a gold glowing outline around the side whose turn is
# active"): one shader draws a bright gold edge, a wide soft halo and two
# sparks running round the border. Same gold for whichever side acts.
const TURN_GLOW_SHADER := """
shader_type canvas_item;
render_mode blend_add;
uniform vec2 rect_size = vec2(100.0, 100.0);
uniform float margin = 26.0;
uniform float fx = 1.0;
uniform vec4 col : source_color = vec4(1.0, 0.8, 0.35, 1.0);
void fragment() {
	vec2 p = UV * rect_size;
	vec2 c = rect_size * 0.5;
	vec2 hb = c - vec2(margin);
	float r = 14.0;
	vec2 q = abs(p - c) - (hb - vec2(r));
	float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
	float line = smoothstep(3.2, 0.6, abs(d));
	float halo = exp(-abs(d) / 10.0) * 0.7 + exp(-max(d, 0.0) / 22.0) * 0.18 * step(0.0, d);
	float pulse = mix(1.0, 0.78 + 0.22 * sin(TIME * 3.2), fx);
	float ang = atan(p.y - c.y, p.x - c.x) / 6.28318 + 0.5;
	float t = fract(TIME * 0.22);
	float d1 = abs(fract(ang - t + 0.5) - 0.5);
	float d2 = abs(fract(ang - t) - 0.5);
	float comet = (smoothstep(0.06, 0.0, d1) + smoothstep(0.06, 0.0, d2)) * exp(-abs(d) / 5.0) * fx;
	vec3 rgb = col.rgb * (line * 1.35 + halo * pulse) + vec3(1.0, 0.97, 0.85) * comet * 1.3;
	COLOR = vec4(rgb, 1.0);
}
"""
var turn_ribbon: PanelContainer
var turn_ribbon_label: Label
var board_frame: Panel

func _build_turn_ui() -> void:
	turn_glow_heroes = _turn_glow_panel()
	turn_glow_enemy = _turn_glow_panel()
	turn_veil_heroes = _turn_veil()
	turn_veil_enemy = _turn_veil()
	turn_ribbon = PanelContainer.new()
	var rb := _banner_box(Color(1, 1, 1))
	rb.content_margin_left = 56
	rb.content_margin_right = 56
	rb.content_margin_top = 10
	rb.content_margin_bottom = 10
	turn_ribbon.add_theme_stylebox_override("panel", rb)
	turn_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	turn_ribbon.z_index = 70
	turn_ribbon.visible = false
	turn_ribbon_label = Label.new()
	turn_ribbon_label.add_theme_font_size_override("font_size", 30)
	_tfont(turn_ribbon_label, true, 6)
	turn_ribbon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	turn_ribbon.add_child(turn_ribbon_label)
	add_child(turn_ribbon)

func _turn_glow_panel() -> ColorRect:
	var g := ColorRect.new()
	var sh := Shader.new()
	sh.code = TURN_GLOW_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("margin", TURN_GLOW_MARGIN)
	m.set_shader_parameter("fx", 1.0 if _fx_on() else 0.0)
	plate_sheen_mats.append(m) # follows the Battle effects toggle
	g.material = m
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.z_index = 45 # over the cards' frames, under floats and banners
	g.visible = false
	add_child(g)
	return g

func _turn_veil() -> Panel:
	var v := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.01, 0.05, 1.0)
	sb.set_corner_radius_all(14)
	v.add_theme_stylebox_override("panel", sb)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.z_index = 40
	v.modulate.a = 0.0
	v.visible = false
	v.set_meta("on", false)
	add_child(v)
	return v

## Fade a veil in or out (only when its state actually changes).
func _set_veil(v: Panel, on: bool) -> void:
	if bool(v.get_meta("on", false)) == on:
		return
	v.set_meta("on", on)
	if v.has_meta("tw"):
		var old: Tween = v.get_meta("tw")
		if old != null and old.is_valid():
			old.kill()
	if not _fx_on():
		v.visible = on
		v.modulate.a = VEIL_ALPHA if on else 0.0
		return
	v.visible = true
	var tw := v.create_tween()
	tw.tween_property(v, "modulate:a", VEIL_ALPHA if on else 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	if not on:
		tw.tween_callback(func() -> void: v.visible = false)
	v.set_meta("tw", tw)

## Wrap a gold glow round the screen rect (pos, size).
func _place_turn_glow(g: ColorRect, pos: Vector2, sz: Vector2) -> void:
	g.position = pos - Vector2(TURN_GLOW_MARGIN, TURN_GLOW_MARGIN)
	g.size = sz + Vector2(TURN_GLOW_MARGIN, TURN_GLOW_MARGIN) * 2.0
	(g.material as ShaderMaterial).set_shader_parameter("rect_size", g.size)

## Hand the turn to "player" or "enemy": ribbon, glow, and (for the
## enemy) a short beat so the handover is seen before it acts.
func _set_turn(side: String) -> void:
	turn_side = side
	_refresh()
	if battle_over or mode == "sing":
		return
	_play("turn_enemy" if side == "enemy" else "turn_player")
	if side == "enemy":
		_turn_banner("%s TURN" % _poss(enemy["name"]).to_upper(), Color("#ff8a70"))
		await get_tree().create_timer(0.75).timeout
	else:
		_turn_banner("YOUR TURN", Color("#ffe08a"))

## "Dire Wolves" → "Dire Wolves'", "The Wayfarer" → "The Wayfarer's".
func _poss(n: String) -> String:
	return n + ("'" if n.ends_with("s") else "'s")

func _apply_turn_glow() -> void:
	if turn_glow_heroes == null:
		return
	var live := not battle_over and mode != "sing" and not enemy_artwork and epanel != null and epanel.visible
	var mine := live and turn_side == "player"
	var theirs := live and turn_side == "enemy"
	turn_glow_heroes.visible = mine
	turn_glow_enemy.visible = theirs
	_place_turn_glow(turn_glow_heroes, Vector2(13, 55), Vector2(354, 653))
	if epanel != null:
		_place_turn_glow(turn_glow_enemy, epanel.position - Vector2(3, 3), epanel.size + Vector2(6, 6))
		turn_veil_enemy.position = epanel.position
		turn_veil_enemy.size = epanel.size
	turn_veil_heroes.position = Vector2(16, 58)
	turn_veil_heroes.size = Vector2(348, 647)
	_set_veil(turn_veil_heroes, theirs)
	_set_veil(turn_veil_enemy, mine)
	if board_frame != null:
		board_frame.modulate = Color(1.15, 1.05, 0.8) if mine else (Color(1.25, 0.7, 0.62) if theirs else Color.WHITE)

## The big ribbon across the board.
func _turn_banner(text: String, col: Color) -> void:
	if turn_ribbon == null or battle_over:
		return
	turn_ribbon_label.text = text
	turn_ribbon_label.add_theme_color_override("font_color", col)
	turn_ribbon.reset_size()
	turn_ribbon.size = turn_ribbon.get_combined_minimum_size()
	var target := Vector2(384 + 8 * PITCH * 0.5 - turn_ribbon.size.x * 0.5, 66 + 8 * PITCH * 0.5 - turn_ribbon.size.y * 0.5)
	turn_ribbon.visible = true
	if turn_ribbon.has_meta("tw"):
		var old: Tween = turn_ribbon.get_meta("tw")
		if old != null and old.is_valid():
			old.kill()
	if not _fx_on():
		turn_ribbon.position = target
		turn_ribbon.modulate = Color.WHITE
		var t0 := create_tween()
		t0.tween_interval(0.8)
		t0.tween_callback(func() -> void: turn_ribbon.visible = false)
		turn_ribbon.set_meta("tw", t0)
		return
	turn_ribbon.position = target + Vector2(0, 14)
	turn_ribbon.modulate = Color(1, 1, 1, 0)
	turn_ribbon.pivot_offset = turn_ribbon.size * 0.5
	turn_ribbon.scale = Vector2(0.9, 0.9)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(turn_ribbon, "modulate:a", 1.0, 0.18)
	tw.tween_property(turn_ribbon, "position", target, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(turn_ribbon, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(0.55)
	tw.chain().tween_property(turn_ribbon, "modulate:a", 0.0, 0.25)
	tw.chain().tween_callback(func() -> void: turn_ribbon.visible = false)
	turn_ribbon.set_meta("tw", tw)

## Ring the two stones the enemy is about to swap, briefly, in red.
func _telegraph_enemy_swap(a: int, b: int) -> void:
	var rings: Array = []
	for c in [a, b]:
		var r := Panel.new()
		var sb := StyleBoxFlat.new()
		sb.draw_center = true
		sb.bg_color = Color(1.0, 0.3, 0.2, 0.18)
		sb.set_border_width_all(3)
		sb.border_color = Color("#ff5a40")
		sb.set_corner_radius_all(8)
		r.add_theme_stylebox_override("panel", sb)
		r.position = _cell_pos(c) - Vector2(1, 1)
		r.size = Vector2(CELL + 2, CELL + 2)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.z_index = 30
		board_root.add_child(r)
		rings.append(r)
	await get_tree().create_timer(0.4).timeout
	for r in rings:
		(r as Node).queue_free()

# ---------------- v4.9 painted title screen ----------------
# Craig: "now do the painted title screen". SpriteCook key art
# (art-src/spritecook/title_art.png → art/ui/title_bg.jpg): Everwood at
# dusk, the gate in the mountain, the party on a ledge before the five
# singing stones. In-engine life on top: a slow push-in, the stones'
# glow breathing, motes rising, stars twinkling, the logo and plates
# fading up. Shown on a plain launch only (flags skip it; --title-shot
# screenshots it). Battle effects off = a still painting.
var title_root: Control
const TITLE_STONES := [[Vector2(491, 540), 0], [Vector2(559, 507), 1], [Vector2(636, 476), 2], [Vector2(710, 507), 3], [Vector2(777, 540), 4]]

func _build_title() -> void:
	if title_root != null:
		return
	_living_mats()
	title_root = Control.new()
	title_root.size = Vector2(1280, 720)
	title_root.z_index = 180
	title_root.mouse_filter = Control.MOUSE_FILTER_STOP
	(world if world != null else self).add_child(title_root) # v4.19: centred in wide windows
	var fx := _fx_on()

	# The painting, with a slow push-in toward the stones.
	var art := Control.new()
	art.size = Vector2(1280, 720)
	art.pivot_offset = Vector2(636, 500)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_root.add_child(art)
	var bg := TextureRect.new()
	bg.texture = load("res://art/ui/title_bg.jpg")
	bg.size = Vector2(1280, 720)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(bg)
	# Stars: a few soft points in the sky that twinkle.
	var star_rng := RandomNumberGenerator.new()
	star_rng.seed = 7
	for i in range(22):
		var st := TextureRect.new()
		st.texture = dot_tex
		st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var sz := star_rng.randf_range(4.0, 9.0)
		st.size = Vector2(sz, sz)
		st.position = Vector2(star_rng.randf_range(20, 1260), star_rng.randf_range(10, 250))
		st.modulate = Color(1, 0.95, 0.85, star_rng.randf_range(0.4, 0.9))
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.add_child(st)
		if fx:
			var tw := st.create_tween()
			tw.set_loops()
			tw.tween_interval(star_rng.randf_range(0.0, 3.0))
			tw.tween_property(st, "modulate:a", 0.08, star_rng.randf_range(0.8, 1.8)).set_trans(Tween.TRANS_SINE)
			tw.tween_property(st, "modulate:a", star_rng.randf_range(0.6, 1.0), star_rng.randf_range(0.8, 1.8)).set_trans(Tween.TRANS_SINE)
	# The five singing stones breathe light, each on its own beat.
	for k in range(TITLE_STONES.size()):
		var pos: Vector2 = TITLE_STONES[k][0]
		var col: int = TITLE_STONES[k][1]
		var g := ColorRect.new()
		g.size = Vector2(150, 190)
		g.position = pos - g.size * 0.5
		g.material = gem_glow_mat
		var gc: Color = GEM_GLOW[col]
		g.color = Color(gc.r, gc.g, gc.b, 0.3 if col == 4 else 0.42)
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.add_child(g)
		if fx:
			var tw := g.create_tween()
			tw.set_loops()
			tw.tween_property(g, "modulate:a", 0.45, 1.3 + k * 0.17).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.tween_property(g, "modulate:a", 1.0, 1.3 + k * 0.17).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		# Motes rising off each stone in its colour.
		var p := CPUParticles2D.new()
		p.amount = 10
		p.lifetime = 3.2
		p.preprocess = 3.0
		p.direction = Vector2(0, -1)
		p.spread = 20.0
		p.initial_velocity_min = 10.0
		p.initial_velocity_max = 26.0
		p.gravity = Vector2(0, -4)
		p.scale_amount_min = 0.1
		p.scale_amount_max = 0.22
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(16, 26)
		p.position = pos
		var ramp := Gradient.new()
		ramp.set_color(0, Color(Color(CHEX[col]).lightened(0.3), 0.0))
		ramp.add_point(0.2, Color(Color(CHEX[col]).lightened(0.3), 0.95))
		ramp.set_color(ramp.get_point_count() - 1, Color(Color(CHEX[col]), 0.0))
		p.color_ramp = ramp
		p.texture = dot_tex
		p.emitting = fx
		art.add_child(p)
	if fx:
		var push := art.create_tween()
		push.set_loops()
		push.tween_property(art, "scale", Vector2(1.06, 1.06), 26.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		push.tween_property(art, "scale", Vector2.ONE, 26.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Darken the sky behind the logo and the very bottom edge.
	var shade := TextureRect.new()
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(0.03, 0.01, 0.06, 0.78))
	gr.set_color(1, Color(0.03, 0.01, 0.06, 0.0))
	gr.add_point(0.55, Color(0.03, 0.01, 0.06, 0.25))
	gt.gradient = gr
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	gt.width = 4
	gt.height = 256
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.size = Vector2(1280, 460)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_root.add_child(shade)

	# The logo.
	var logo := Control.new()
	logo.size = Vector2(1280, 230)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_root.add_child(logo)
	var big := Label.new()
	big.text = "Everwood"
	big.add_theme_font_override("font", font_deco)
	big.add_theme_font_size_override("font_size", 96)
	big.add_theme_color_override("font_color", Color("#f6d98e"))
	big.add_theme_constant_override("outline_size", 12)
	big.add_theme_color_override("font_outline_color", Color("#1a0b04"))
	big.add_theme_color_override("font_shadow_color", Color(1.0, 0.62, 0.2, 0.45))
	big.add_theme_constant_override("shadow_offset_x", 0)
	big.add_theme_constant_override("shadow_offset_y", 0)
	big.add_theme_constant_override("shadow_outline_size", 26)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big.position = Vector2(0, 26)
	big.size = Vector2(1280, 120)
	logo.add_child(big)
	var sub := Label.new()
	var subf := FontVariation.new()
	subf.base_font = font_title
	subf.spacing_glyph = 7
	sub.text = "SINGING STONES"
	sub.add_theme_font_override("font", subf)
	sub.add_theme_font_size_override("font_size", 28)
	sub.add_theme_color_override("font_color", Color("#e9e0ff"))
	sub.add_theme_constant_override("outline_size", 7)
	sub.add_theme_color_override("font_outline_color", Color("#140a1e"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, 146)
	sub.size = Vector2(1280, 40)
	logo.add_child(sub)
	# Gold rules either side of the subtitle, each ending in a stone.
	for side in [-1, 1]:
		var rule := ColorRect.new()
		rule.color = Color("#d9a845")
		rule.size = Vector2(130, 2)
		rule.position = Vector2(640 + side * 192 - (130 if side < 0 else 0), 165)
		rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		logo.add_child(rule)
		var gem := ColorRect.new()
		gem.color = Color("#ffd94d")
		gem.size = Vector2(9, 9)
		gem.pivot_offset = Vector2(4.5, 4.5)
		gem.rotation = PI / 4
		gem.position = Vector2(640 + side * 192 - 4.5, 161.5)
		gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		logo.add_child(gem)

	# Menu plates.
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 7)
	menu.position = Vector2(470, 204)
	menu.custom_minimum_size = Vector2(340, 0)
	title_root.add_child(menu)
	var sv := _read_save()
	var buttons: Array = []
	if not sv.is_empty():
		var cb := _title_btn("Continue", func() -> void:
			_leave_title()
			_on_continue())
		cb.tooltip_text = _save_summary(sv).trim_prefix("CONTINUE — ")
		menu.add_child(cb)
		buttons.append(cb)
		var where := Label.new()
		where.text = cb.tooltip_text
		where.add_theme_font_size_override("font_size", 13)
		where.add_theme_color_override("font_color", Color("#e8d7b0"))
		where.add_theme_constant_override("outline_size", 4)
		where.add_theme_color_override("font_outline_color", Color("#120a06"))
		where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		where.custom_minimum_size = Vector2(340, 0)
		where.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		menu.add_child(where)
		buttons.append(where)
	var nb := _title_btn("New Expedition" if not sv.is_empty() else "Begin the Expedition", func() -> void:
		_leave_title())
	menu.add_child(nb)
	buttons.append(nb)
	var ob := _title_btn("Options", func() -> void: _open_options())
	menu.add_child(ob)
	buttons.append(ob)
	if not (OS.has_feature("web") or OS.has_feature("mobile")):
		var qb := _title_btn("Quit", func() -> void: get_tree().quit())
		menu.add_child(qb)
		buttons.append(qb)

	var ver := Label.new()
	ver.text = VERSION
	ver.add_theme_font_size_override("font_size", 11)
	ver.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7, 0.6))
	ver.position = Vector2(1000, 698)
	ver.size = Vector2(268, 16)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title_root.add_child(ver)

	# Fade up: painting, then logo, then the plates one by one.
	if fx:
		art.modulate = Color(0, 0, 0)
		logo.modulate.a = 0.0
		logo.position.y = 12
		var tw := create_tween()
		tw.tween_property(art, "modulate", Color.WHITE, 1.2)
		tw.parallel().tween_property(logo, "modulate:a", 1.0, 1.0).set_delay(0.6)
		tw.parallel().tween_property(logo, "position:y", 0.0, 1.2).set_delay(0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		for i in range(buttons.size()):
			var b: Control = buttons[i]
			b.modulate.a = 0.0
			var bt := create_tween()
			bt.tween_interval(1.3 + i * 0.12)
			bt.tween_property(b, "modulate:a", 1.0, 0.45)

func _title_btn(label: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(340, 44)
	_tablet(b)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(func() -> void:
		_play("click", 1.0)
		cb.call())
	b.resized.connect(func() -> void: b.pivot_offset = b.size * 0.5)
	b.mouse_entered.connect(func() -> void:
		if _fx_on():
			b.create_tween().tween_property(b, "scale", Vector2(1.05, 1.05), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	b.mouse_exited.connect(func() -> void:
		b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.12))
	return b

## Fade the title away to whatever lies beneath (party pick or map).
func _leave_title() -> void:
	if title_root == null:
		return
	var tr := title_root
	title_root = null
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in tr.find_children("*", "Button", true, false):
		(c as Button).disabled = true
	if not _fx_on():
		tr.queue_free()
		return
	var tw := create_tween()
	tw.tween_property(tr, "modulate:a", 0.0, 0.6)
	tw.tween_callback(tr.queue_free)

# ---------------- v4.8 living stones ----------------
# Craig: "do the glowing gems and animated spell buttons". Presentation
# only. Every gem gets a soft halo in its own colour that breathes, and a
# slow band of light rolls diagonally across the whole board. A powered
# spell plate pulses with its hero's colour, a gold sheen sweeps over it,
# it lifts on hover, punches on press and throws sparks the moment it
# powers up. The Options "Battle effects" toggle freezes all of it.

const GEM_SHEEN_SHADER := """
shader_type canvas_item;
uniform float fx = 1.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	// A band of light rolling diagonally over the whole board (screen
	// space, so neighbouring gems catch it one after another).
	float w = FRAGCOORD.x + FRAGCOORD.y;
	float s = mod(TIME * 240.0, 2900.0) + 200.0;
	float band = exp(-pow((w - s) / 34.0, 2.0)) * fx;
	float lum = dot(c.rgb, vec3(0.3, 0.55, 0.15));
	c.rgb += band * c.a * (0.25 + 0.55 * lum);
	c.rgb *= 1.06;
	COLOR = c;
}
"""

const GEM_GLOW_SHADER := """
shader_type canvas_item;
render_mode blend_add;
uniform float fx = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = smoothstep(1.0, 0.45, r);
	a = a * a * 1.25;
	float wave = sin(TIME * 2.1 - (FRAGCOORD.x + FRAGCOORD.y) * 0.011);
	float pulse = mix(0.8, 0.72 + 0.28 * wave, fx);
	COLOR = vec4(COLOR.rgb * a * pulse * COLOR.a, 1.0);
}
"""

const PLATE_SHEEN_SHADER := """
shader_type canvas_item;
render_mode blend_add;
uniform float fx = 1.0;
uniform float phase = 0.0;
uniform vec4 tint : source_color = vec4(1.0, 0.86, 0.5, 1.0);
void fragment() {
	float d = UV.x + (UV.y - 0.5) * 0.45;
	float s = fract(TIME * 0.32 + phase) * 2.6 - 0.8;
	float band = exp(-pow((d - s) / 0.09, 2.0)) * fx;
	// Keep the light off the very rim so the plate's frame stays crisp.
	float edge = smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.88, UV.y)
		* smoothstep(0.0, 0.05, UV.x) * smoothstep(1.0, 0.95, UV.x);
	COLOR = vec4(tint.rgb * band * edge * 0.42, 1.0);
}
"""

var gem_sheen_mat: ShaderMaterial
var gem_glow_mat: ShaderMaterial
var plate_sheen_mats: Array = []

## Halo colours per stone type (Ember, Leaf, Rune, Dawn, Shadow, Shatter,
## Singing); alpha = how strongly it glows.
const GEM_GLOW := {0: Color(1.0, 0.45, 0.2, 0.55), 1: Color(0.35, 1.0, 0.4, 0.45),
	2: Color(0.3, 0.6, 1.0, 0.6), 3: Color(1.0, 0.85, 0.35, 0.55),
	4: Color(0.7, 0.4, 1.0, 0.6), 5: Color(0.8, 0.85, 0.95, 0.22), 6: Color(1.0, 1.0, 0.9, 0.6)}

func _living_mats() -> void:
	if gem_sheen_mat != null:
		return
	var sh := Shader.new()
	sh.code = GEM_SHEEN_SHADER
	gem_sheen_mat = ShaderMaterial.new()
	gem_sheen_mat.shader = sh
	var gh := Shader.new()
	gh.code = GEM_GLOW_SHADER
	gem_glow_mat = ShaderMaterial.new()
	gem_glow_mat.shader = gh
	_apply_living_fx()

## Push the effects toggle into every living-stone shader.
func _apply_living_fx() -> void:
	var f := 1.0 if _fx_on() else 0.0
	if gem_sheen_mat != null:
		gem_sheen_mat.set_shader_parameter("fx", f)
		gem_glow_mat.set_shader_parameter("fx", f)
	for m in plate_sheen_mats:
		(m as ShaderMaterial).set_shader_parameter("fx", f)

## Dress a fresh gem node: the sheen material and a halo behind it.
func _gem_glow(t: TextureRect, base: int) -> void:
	_living_mats()
	t.material = gem_sheen_mat
	var g := ColorRect.new()
	g.name = "glow"
	var gs := float(CELL) * 1.3
	g.size = Vector2(gs, gs)
	g.position = (Vector2(CELL - 4, CELL - 4) - g.size) * 0.5
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.show_behind_parent = true
	g.material = gem_glow_mat
	g.use_parent_material = false
	g.color = _glow_for(base)
	t.add_child(g)

## A gem changed colour (Transmute / Overgrow): recolour its halo.
func _gem_reglow(t: TextureRect, base: int) -> void:
	var g := t.get_node_or_null("glow") as ColorRect
	if g != null:
		g.color = _glow_for(base)

## v4.16: benched colours barely glow — they charge no one.
func _glow_for(base: int) -> Color:
	var c: Color = GEM_GLOW.get(base, Color(1, 1, 1, 0.3))
	if not _party_colour(base):
		c.a *= 0.15
	return c

## Spell plate life: a hero-coloured aura behind it, a gold sheen over
## it, hover lift and press punch.
func _animate_spell_btn(b: Button, colour_idx: int, phase: float) -> void:
	var hue := Color(CHEX[colour_idx])
	var aura := Panel.new()
	aura.name = "aura"
	var asb := StyleBoxFlat.new()
	asb.draw_center = false
	asb.set_corner_radius_all(10)
	asb.shadow_color = Color(hue, 0.85)
	asb.shadow_size = 9
	asb.border_color = Color(hue.lightened(0.25), 0.9)
	asb.set_border_width_all(2)
	asb.set_expand_margin_all(1)
	aura.add_theme_stylebox_override("panel", asb)
	aura.set_anchors_preset(Control.PRESET_FULL_RECT)
	aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aura.show_behind_parent = true
	aura.visible = false
	b.add_child(aura)
	var sheen := ColorRect.new()
	sheen.name = "sheen"
	sheen.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = PLATE_SHEEN_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("phase", phase)
	m.set_shader_parameter("tint", Color(1.0, 0.86, 0.5).lerp(hue, 0.3))
	m.set_shader_parameter("fx", 1.0 if _fx_on() else 0.0)
	plate_sheen_mats.append(m)
	sheen.material = m
	sheen.visible = false
	b.add_child(sheen)
	b.resized.connect(func() -> void: b.pivot_offset = b.size * 0.5)
	b.mouse_entered.connect(func() -> void:
		if b.disabled or not _fx_on():
			return
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(1.07, 1.07), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	b.mouse_exited.connect(func() -> void:
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE, 0.12))
	b.button_down.connect(func() -> void:
		if not _fx_on():
			return
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2(0.94, 0.94), 0.06)
		tw.tween_property(b, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	# The aura breathes for the life of the button (cheap: one tween);
	# with Battle effects off it simply glows, still.
	if not _fx_on():
		return
	var at := aura.create_tween()
	at.set_loops()
	at.tween_property(aura, "modulate:a", 0.35, 0.85 + phase * 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	at.tween_property(aura, "modulate:a", 1.0, 0.85 + phase * 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Show or hide a spell plate's life with its powered state.
func _spell_life(b: Button, powered: bool) -> void:
	var aura := b.get_node_or_null("aura") as Control
	var sheen := b.get_node_or_null("sheen") as Control
	b.add_theme_constant_override("outline_size", 3 if powered else 0)
	if aura != null:
		aura.visible = powered
	if sheen != null:
		sheen.visible = powered
	if not powered and b.scale != Vector2.ONE:
		b.scale = Vector2.ONE

## Gold sparks thrown off a plate the moment it powers up.
func _spell_sparks(b: Button, colour_idx: int) -> void:
	if not _fx_on() or not b.is_visible_in_tree():
		return
	var p := CPUParticles2D.new()
	p.amount = 14
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 0.85
	p.direction = Vector2(0, -1)
	p.spread = 80.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 95.0
	p.gravity = Vector2(0, 120)
	p.scale_amount_min = 0.18 # dot_tex is 32 px: 6–11 px sparks
	p.scale_amount_max = 0.34
	p.color = Color(1.0, 0.88, 0.5).lerp(Color(CHEX[colour_idx]), 0.3)
	p.texture = dot_tex
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(b.size.x * 0.45, 6)
	p.position = b.global_position + b.size * 0.5
	fx_layer.add_child(p)
	p.emitting = true
	var tw := create_tween()
	tw.tween_interval(0.9)
	tw.tween_callback(p.queue_free)

# ---------------- v4.7 fantasy look ----------------
# Craig: "very bland — needs a fantasy style and vibe; the character panels
# are very bland." Painted frames (walnut + gold filigree cards, rune-stone
# board, bronze plate buttons, carved banners), per-chapter painted
# backdrops behind the battle, and Cinzel / Alegreya type (SIL OFL,
# art/fonts/). All presentation — no game logic touched.
var font_body: Font
var font_title: Font
var font_deco: Font
var battle_bg: TextureRect

func _setup_fonts() -> void:
	var ts := TextServerManager.get_primary_interface()
	var body := FontVariation.new()
	body.base_font = load("res://art/fonts/Alegreya.ttf")
	body.variation_opentype = {ts.name_to_tag("wght"): 500}
	font_body = body
	var tt := FontVariation.new()
	tt.base_font = load("res://art/fonts/Cinzel.ttf")
	tt.variation_opentype = {ts.name_to_tag("wght"): 700}
	font_title = tt
	font_deco = load("res://art/fonts/CinzelDecorative-Bold.ttf")
	# Web builds can't borrow symbols (★ ⚔ ✓ → …) from system fonts the way
	# desktop does, so small Noto subsets stand behind every font (v4.19).
	var syms: Array[Font] = []
	for f in ["NotoSymbols2-subset", "NotoMath-subset", "NotoSymbols-subset"]:
		syms.append(load("res://art/fonts/%s.ttf" % f))
	for base in [body.base_font, tt.base_font, font_deco]:
		(base as FontFile).fallbacks = syms
	var th := Theme.new()
	th.default_font = font_body
	th.default_font_size = 16
	# Every plain button is a bronze plate unless it styles itself.
	th.set_stylebox("normal", "Button", _plate(UI_BTN))
	th.set_stylebox("hover", "Button", _plate(UI_BTN_LIT))
	th.set_stylebox("pressed", "Button", _plate(UI_BTN_LIT, Color(0.85, 0.8, 0.75)))
	th.set_stylebox("disabled", "Button", _plate(UI_BTN_DULL))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", Color("#f6e3b0"))
	th.set_color("font_hover_color", "Button", Color("#fff6da"))
	th.set_color("font_pressed_color", "Button", Color("#fff6da"))
	th.set_color("font_focus_color", "Button", Color("#f6e3b0"))
	th.set_color("font_disabled_color", "Button", Color("#8e8a82"))
	th.set_color("font_outline_color", "Button", Color("#120a06"))
	th.set_constant("outline_size", "Button", 3)
	for st in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		th.set_stylebox(st, "CheckBox", StyleBoxEmpty.new())
		th.set_stylebox(st, "CheckButton", StyleBoxEmpty.new())
	th.set_constant("outline_size", "CheckBox", 0)
	theme = th

## Title type: Cinzel (or Cinzel Decorative), with a dark outline so it
## reads over painted backgrounds.
func _tfont(c: Control, deco := false, outline := 4) -> void:
	c.add_theme_font_override("font", font_deco if deco else font_title)
	c.add_theme_constant_override("outline_size", outline)
	c.add_theme_color_override("font_outline_color", Color("#120a06"))

func _nine(tex: Texture2D, mx: int, my: int, content := 10, tint := Color.WHITE) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = mx
	sb.texture_margin_right = mx
	sb.texture_margin_top = my
	sb.texture_margin_bottom = my
	sb.content_margin_left = content
	sb.content_margin_right = content
	sb.content_margin_top = content
	sb.content_margin_bottom = content
	sb.modulate_color = tint
	return sb

## Walnut-and-gold card frame — hero cards, enemy panel, dialogue, cards.
func _card_box(tint := Color.WHITE, content := 10) -> StyleBoxTexture:
	return _nine(UI_CARD, 39, 39, content, tint)

## Carved banner — map rows, name plates.
func _banner_box(tint := Color.WHITE) -> StyleBoxTexture:
	var sb := _nine(UI_BANNER, 38, 18, 0, tint)
	sb.content_margin_left = 40
	sb.content_margin_right = 40
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb

func _plate(tex: Texture2D, tint := Color.WHITE) -> StyleBoxTexture:
	var sb := _nine(tex, 24, 15, 0, tint)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb

## Bevelled bar trough with a thin gold rim.
func _bar_trough() -> StyleBoxFlat:
	var t := _flat(Color("#120c18"), 4)
	t.border_color = Color("#8a6d2f")
	t.set_border_width_all(1)
	return t

## Translucent dark glass — log, help and other text over the backdrop.
func _glass(border := Color("#6b5530")) -> StyleBoxFlat:
	var g := _style(Color(0.05, 0.03, 0.08, 0.74), border, 1)
	g.content_margin_left = 10
	g.content_margin_right = 10
	g.content_margin_top = 6
	g.content_margin_bottom = 6
	return g

func _chapter_bg() -> void:
	if battle_bg != null:
		battle_bg.texture = load("res://art/ui/bg_ch%d.jpg" % clampi(chapter, 1, 5))

func _style(bg: Color, border := Color.TRANSPARENT, bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(8)
	return s

func _flat(bg: Color, radius := 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	return s

## Health-bar fill by fraction (Craig, Nov 15): green above half,
## yellow above quarter, red at quarter or below. Heroes and enemies.
func _band_fill(frac: float) -> StyleBoxFlat:
	var c := Color("#d84f3f") if frac <= 0.25 else (Color("#e6c84f") if frac <= 0.5 else Color("#58b368"))
	var f := _flat(c, 4)
	# v4.7: a lit top edge and darker base read as a rounded glass vial.
	f.border_width_top = 2
	f.border_width_bottom = 2
	f.border_color = c.lightened(0.35)
	f.border_blend = true
	return f

func _flash_enemy() -> void:
	if epanel == null:
		return
	epanel.modulate = Color(2.0, 1.4, 1.4)
	var tw := create_tween()
	if _fx_on():
		# The shake owns the panel's position while it runs (M4: a lunge
		# in flight yields — the hit read matters more).
		_claim_pos_tween(epanel)
		_pos_tweens[epanel] = tw
		var base: Vector2 = epanel.get_meta("lunge_base", epanel.position)
		epanel.position = base
		for k in range(4):
			tw.tween_property(epanel, "position", base + Vector2(randi_range(-5, 5), randi_range(-3, 3)), 0.045)
		tw.tween_property(epanel, "position", base, 0.05)
		tw.tween_callback(func() -> void: _pos_tweens.erase(epanel))
		tw.set_parallel(true)
	tw.tween_property(epanel, "modulate", Color.WHITE, 0.25)

func _flash_hero(hi: int) -> void:
	if hi < 0 or hi >= hero_cards.size():
		return
	var panel: PanelContainer = hero_cards[hi]["panel"]
	panel.modulate = Color(2.0, 1.3, 1.3)
	var tw := create_tween()
	tw.tween_property(panel, "modulate", Color.WHITE, 0.35)

func _float_text(parent: Node, pos: Vector2, text: String, colour: Color, size := 20) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.z_index = 60
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	parent.add_child(l)
	var tw := create_tween()
	tw.set_parallel(true)
	if _fx_on(): # effects off: the number still reads, it just doesn't rise
		tw.tween_property(l, "position", pos + Vector2(0, -38), 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.85).set_delay(0.15)
	tw.chain().tween_callback(l.queue_free)

func _burst(cell: int, colour: Color) -> void:
	if not _fx_on():
		return
	var p := CPUParticles2D.new()
	p.amount = 9
	p.lifetime = 0.65
	p.one_shot = true
	p.explosiveness = 0.9
	p.direction = Vector2(0, -1)
	p.spread = 75.0
	p.initial_velocity_min = 28.0
	p.initial_velocity_max = 70.0
	p.gravity = Vector2(0, 130)
	p.scale_amount_min = 4.0
	p.scale_amount_max = 7.0
	p.color = Color(colour, 0.7)
	p.texture = dot_tex
	p.position = _cell_pos(cell) + Vector2(CELL, CELL) * 0.5
	p.z_index = 40
	board_root.add_child(p)
	p.emitting = true
	var tw := create_tween()
	tw.tween_interval(0.8)
	tw.tween_callback(p.queue_free)

# ---------------- Flair (v1.6) ----------------
# Purely visual layer: every hook below only spawns short-lived nodes and
# tweens. No game logic moves — damage, healing and the sim stay exactly
# as synchronous as they were; the sparkle just arrives dressed.

# ---------------- Legends polish (M4 v4.0) ----------------
# Presentation only, aimed at the Game of Thrones: Legends battle feel:
# attackers LUNGE, cascades SHOUT, matched colour-light runs from the
# board to the hero it feeds, charged cards glow, and portraits breathe.
# Everything heavy routes through _fx_on() — the Options "Battle
# effects" toggle (Craig's reduced-motion escape hatch): off means no
# lunges, no particles, no breathing; text and flashes stay, unrisen.

var _pos_tweens := {} # Control -> Tween currently owning its position
var _breath_tweens: Array = []

func _fx_on() -> bool:
	return opt_effects

## Kill whatever tween currently owns a control's position, so a lunge
## and a hit-shake never fight over the same panel.
func _claim_pos_tween(node: Control) -> void:
	if _pos_tweens.has(node):
		var old: Tween = _pos_tweens[node]
		if old != null and old.is_valid():
			old.kill()
		_pos_tweens.erase(node)

## The attack itself: the actor's card lunges toward its target and
## settles back. The resting position is captured once (lunge_base) so
## container layout can never strand a card mid-lunge.
func _fx_lunge(node: Control, dir: Vector2, dist := 24.0) -> void:
	if not _fx_on() or node == null or not is_instance_valid(node):
		return
	_claim_pos_tween(node)
	if not node.has_meta("lunge_base"):
		node.set_meta("lunge_base", node.position)
	var base: Vector2 = node.get_meta("lunge_base")
	node.position = base
	var tw := create_tween()
	_pos_tweens[node] = tw
	tw.tween_property(node, "position", base + dir * dist, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "position", base, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void: _pos_tweens.erase(node))

## A big centred shout over the board — COMBO ×2, HUGE MATCH! — the
## callout that sells a cascade. Scales in, drifts up, fades fast.
func _fx_callout(text: String, colour: Color, size := 36) -> void:
	if not _fx_on():
		return
	var l := Label.new()
	l.text = text
	l.position = Vector2(340, 218)
	l.size = Vector2(600, 64)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 3)
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.pivot_offset = Vector2(300, 32)
	l.scale = Vector2(0.55, 0.55)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(l)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", 194.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.55)
	tw.chain().tween_callback(l.queue_free)

## Centre of a board cell, in fx_layer coordinates.
func _board_fx_pos(cell: int) -> Vector2:
	var gp: Vector2 = board_root.get_global_transform() * (_cell_pos(cell) + Vector2(CELL, CELL) * 0.5)
	return fx_layer.get_global_transform().affine_inverse() * gp

## Roster index of the fielded hero whose stone colour is c, or -1.
func _hero_for_colour(c: int) -> int:
	for hi in party_idx:
		if heroes[hi]["colour"] == c:
			return hi
	return -1

## Card index of the first fielded hero still standing, or -1.
func _first_alive_card() -> int:
	for hi in party_idx:
		if heroes[hi]["hp"] > 0:
			return hi
	return -1

## Idle life: hero portraits breathe on a slow swell, phased apart by
## their different periods so the party never moves in lockstep; the
## enemy's art drifts the same way. Killed wholesale when Battle
## effects are off, and every scale is restored to rest.
func _start_breathing_portraits() -> void:
	_stop_breathing_portraits()
	if not _fx_on():
		return
	for hi in range(hero_cards.size()):
		var tex: TextureRect = hero_cards[hi]["tex"]
		tex.pivot_offset = Vector2(47, 56) # centre of the 94x112 frame
		var period := 1.5 + 0.23 * float(hi)
		var tw := tex.create_tween()
		tw.set_loops()
		tw.tween_property(tex, "scale", Vector2(1.025, 1.025), period).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(tex, "scale", Vector2.ONE, period).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_breath_tweens.append(tw)
	if enemy_tex != null:
		enemy_tex.pivot_offset = Vector2(165, 110) # centre of the 330x220 frame
		var etw := enemy_tex.create_tween()
		etw.set_loops()
		etw.tween_property(enemy_tex, "scale", Vector2(1.045, 1.045), 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		etw.tween_property(enemy_tex, "scale", Vector2.ONE, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_breath_tweens.append(etw)

func _stop_breathing_portraits() -> void:
	for tw in _breath_tweens:
		if tw != null and (tw as Tween).is_valid():
			(tw as Tween).kill()
	_breath_tweens.clear()
	for c in hero_cards:
		(c["tex"] as TextureRect).scale = Vector2.ONE
	if enemy_tex != null:
		enemy_tex.scale = Vector2.ONE

## Centre of a UI control, in fx_layer coordinates.
func _fx_pos(c: Control) -> Vector2:
	var gp: Vector2 = c.get_global_rect().get_center()
	return fx_layer.get_global_transform().affine_inverse() * gp

## A glowing mote that streaks from A to B and shrinks out on arrival.
func _fx_orb(from_pos: Vector2, to_pos: Vector2, colour: Color, delay := 0.0, size := 30.0) -> void:
	if not _fx_on():
		return
	var orb := TextureRect.new()
	orb.texture = dot_tex
	orb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	orb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	orb.size = Vector2(size, size)
	orb.pivot_offset = Vector2(size, size) * 0.5
	orb.position = from_pos - Vector2(size, size) * 0.5
	orb.modulate = Color(colour.lightened(0.35), 0.95)
	orb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(orb)
	var tw := create_tween()
	if delay > 0.0:
		orb.modulate.a = 0.0
		tw.tween_interval(delay)
		tw.tween_property(orb, "modulate:a", 0.95, 0.05)
	tw.tween_property(orb, "position", to_pos - Vector2(size, size) * 0.5, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(orb, "scale", Vector2(0.2, 0.2), 0.08)
	tw.tween_callback(orb.queue_free)

## Three staggered motes — a spell leaving the caster's hand.
func _fx_streak(from_pos: Vector2, to_pos: Vector2, colour: Color) -> void:
	_fx_orb(from_pos, to_pos, colour, 0.0, 30.0)
	_fx_orb(from_pos, to_pos, colour, 0.05, 22.0)
	_fx_orb(from_pos, to_pos, colour, 0.1, 16.0)
	_fx_impact(to_pos, colour, 0.2)

## Particle burst + expanding ring at a point. Delay lets it land with a streak.
func _fx_impact(pos: Vector2, colour: Color, delay := 0.0) -> void:
	if not _fx_on():
		return
	var fire := func() -> void:
		var p := CPUParticles2D.new()
		p.amount = 16
		p.lifetime = 0.55
		p.one_shot = true
		p.explosiveness = 0.95
		p.spread = 180.0
		p.initial_velocity_min = 60.0
		p.initial_velocity_max = 150.0
		p.gravity = Vector2(0, 160)
		p.scale_amount_min = 3.0
		p.scale_amount_max = 6.0
		p.color = Color(colour, 0.85)
		p.texture = dot_tex
		p.position = pos
		fx_layer.add_child(p)
		p.emitting = true
		var pt := create_tween()
		pt.tween_interval(0.75)
		pt.tween_callback(p.queue_free)
		_fx_ring(pos, colour)
	if delay <= 0.0:
		fire.call()
	else:
		var tw := create_tween()
		tw.tween_interval(delay)
		tw.tween_callback(fire)

## An expanding, fading ring — impacts, wards, power moments.
func _fx_ring(pos: Vector2, colour: Color) -> void:
	if not _fx_on():
		return
	var r := TextureRect.new()
	r.texture = ring_tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.size = Vector2(90, 90)
	r.pivot_offset = Vector2(45, 45)
	r.position = pos - Vector2(45, 45)
	r.scale = Vector2(0.4, 0.4)
	r.modulate = Color(colour, 0.9)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(r)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(r, "scale", Vector2(1.9, 1.9), 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(r, "modulate:a", 0.0, 0.38)
	tw.chain().tween_callback(r.queue_free)

## Rising motes + a soft glow over a healed (or blessed, or mended) panel.
func _fx_heal(panel: Control, colour := Color("#7dd87d")) -> void:
	if not _fx_on():
		return
	var pos := _fx_pos(panel)
	var p := CPUParticles2D.new()
	p.amount = 16
	p.lifetime = 0.9
	p.one_shot = true
	p.explosiveness = 0.55
	p.direction = Vector2(0, -1)
	p.spread = 35.0
	p.initial_velocity_min = 25.0
	p.initial_velocity_max = 55.0
	p.gravity = Vector2(0, -30)
	p.scale_amount_min = 3.0
	p.scale_amount_max = 5.0
	p.color = Color(colour, 0.8)
	p.texture = dot_tex
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(120, 8)
	p.position = pos + Vector2(0, 34)
	fx_layer.add_child(p)
	p.emitting = true
	var pt := create_tween()
	pt.tween_interval(1.1)
	pt.tween_callback(p.queue_free)
	_fx_ring(pos, colour)
	panel.modulate = Color(1.25, 1.5, 1.25)
	var tw := create_tween()
	tw.tween_property(panel, "modulate", Color.WHITE, 0.6)

## The caster's card pops with a ring in their stone colour on any cast.
func _fx_cast_pulse(hi: int) -> void:
	var panel: PanelContainer = hero_cards[hi]["panel"]
	_fx_ring(_fx_pos(panel), Color(CHEX[heroes[hi]["colour"]]))
	panel.pivot_offset = panel.size * 0.5
	var tw := create_tween()
	tw.tween_property(panel, "scale", Vector2(1.035, 1.035), 0.09)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.16)

# ---------------- Gem view ----------------

func _cell_pos(i: int) -> Vector2:
	return Vector2((i % 8) * PITCH, (i / 8) * PITCH)

func _add_relic_ring(gem_node: TextureRect, blazing: bool) -> void:
	if gem_node.get_node_or_null("ring") != null:
		return
	var ring := TextureRect.new()
	ring.name = "ring"
	ring.texture = ring_tex
	ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ring.custom_minimum_size = Vector2(64, 64)
	ring.size = Vector2(64, 64)
	ring.position = Vector2(-5, -5)
	ring.pivot_offset = Vector2(32, 32)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.modulate = Color(1.0, 0.62, 0.18, 1.0) if blazing else Color(1.0, 0.84, 0.3, 0.95)
	gem_node.add_child(ring)
	if gem_node.is_inside_tree():
		_start_ring_pulse(ring)
	else:
		gem_node.tree_entered.connect(_start_ring_pulse.bind(ring), CONNECT_ONE_SHOT)

func _start_ring_pulse(ring: TextureRect) -> void:
	if not is_instance_valid(ring) or not _fx_on():
		return
	var base_a := ring.modulate.a
	var tw := ring.create_tween()
	tw.set_loops()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(1.1, 1.1), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(ring, "scale", Vector2(1.0, 1.0), 0.9).set_delay(0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(ring, "modulate:a", base_a * 0.65, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(ring, "modulate:a", base_a, 0.9).set_delay(0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _make_gem(type: int) -> TextureRect:
	var t := TextureRect.new()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture = relic_tex[Board.base_of(type)] if Board.is_relic(type) else gem_tex[Board.base_of(type)]
	t.custom_minimum_size = Vector2(CELL - 4, CELL - 4)
	t.size = Vector2(CELL - 4, CELL - 4)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.pivot_offset = Vector2(CELL - 4, CELL - 4) * 0.5
	t.z_index = 2
	if not _party_colour(Board.base_of(type)):
		t.self_modulate = Color(0.5, 0.48, 0.54) # benched: charges no one
	_gem_glow(t, Board.base_of(type))
	if Board.is_relic(type):
		if Board.is_blazing(type):
			_add_relic_ring(t, true)
		if t.is_inside_tree():
			_start_breathing(t)
		else:
			t.tree_entered.connect(_start_breathing.bind(t), CONNECT_ONE_SHOT)
	return t

## Relic gems breathe — a slow, subtle scale pulse so they feel alive and
## charged without a marker ring (the evolved art carries the read now).
func _start_breathing(node: TextureRect) -> void:
	if not is_instance_valid(node) or not _fx_on():
		return
	var tw := node.create_tween()
	tw.set_loops()
	tw.tween_property(node, "scale", Vector2(1.05, 1.05), 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(node, "scale", Vector2.ONE, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## The birth morph: the plain gem twists down and bursts back as its
## evolved relic form (blazing relics also gain the orange ring).
func _morph_to_relic(node: TextureRect, base: int, blazing: bool) -> void:
	if not _fx_on(): # reduced motion: the relic simply IS, no twist-burst
		node.texture = relic_tex[base]
		node.scale = Vector2.ONE
		node.modulate = Color.WHITE
		if blazing:
			_add_relic_ring(node, true)
		return
	var tw := node.create_tween()
	tw.tween_property(node, "scale", Vector2(0.1, 0.1), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		node.texture = relic_tex[base]
		if blazing:
			_add_relic_ring(node, true))
	tw.tween_property(node, "scale", Vector2(1.13, 1.13), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "scale", Vector2.ONE, 0.1)
	tw.tween_callback(_start_breathing.bind(node))

## A soft, translucent halo bloom behind a matched gem — the "magical"
## part of the match flash, replacing the old hard white strobe.
func _glow(cell: int, colour: Color) -> void:
	if not _fx_on():
		return
	var g := TextureRect.new()
	g.texture = dot_tex
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	g.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	g.custom_minimum_size = Vector2(104, 104)
	g.size = Vector2(104, 104)
	g.position = _cell_pos(cell) + Vector2(CELL, CELL) * 0.5 - Vector2(52, 52)
	g.pivot_offset = Vector2(52, 52)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.z_index = 1
	g.modulate = Color(colour, 0.0)
	g.scale = Vector2(0.65, 0.65)
	board_root.add_child(g)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(g, "modulate:a", 0.42, 0.16)
	tw.tween_property(g, "scale", Vector2(1.1, 1.1), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(g, "modulate:a", 0.0, 0.22).set_delay(0.16)
	tw.chain().tween_callback(g.queue_free)

# ---------------- Board juice (v4.1, Dec 2026) ----------------
# Craig's pick for the art-rebuild pass: board animation polish. Same
# contract as v1.6/M4 — presentation only, every hook respects _fx_on(),
# and nothing here changes grid state. Anything the resolve loop awaits
# is short and bounded so the autopilot sim (time_scale 4) still flows.

var _sel_tween: Tween
var _sel_node: TextureRect
var _hint_tweens: Array = []
var _glint_timer: Timer

## Shake the whole board around its resting spot. Shares the M4 position
## registry, so a second shake mid-shake takes over cleanly.
func _board_shake(strength := 5.0, dur := 0.22) -> void:
	if not _fx_on() or board_root == null:
		return
	_claim_pos_tween(board_root)
	if not board_root.has_meta("lunge_base"):
		board_root.set_meta("lunge_base", board_root.position)
	var base: Vector2 = board_root.get_meta("lunge_base")
	var tw := create_tween()
	_pos_tweens[board_root] = tw
	var steps := 6
	for k in range(steps):
		var fall := 1.0 - float(k) / steps
		var off := Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * strength * fall
		tw.tween_property(board_root, "position", base + off, dur / steps)
	tw.tween_property(board_root, "position", base, 0.05)
	tw.tween_callback(func() -> void: _pos_tweens.erase(board_root))

## Hit-stop: the board holds its breath for a beat before a big pop.
func _hit_stop(sec := 0.09) -> void:
	if not _fx_on():
		return
	await get_tree().create_timer(sec).timeout

## A light beam along a 4+ group's row or column.
func _fx_line_beam(cells: Array, colour: Color) -> void:
	if not _fx_on() or cells.size() < 2:
		return
	var a: Vector2 = _cell_pos(cells.min()) + Vector2(CELL, CELL) * 0.5
	var b: Vector2 = _cell_pos(cells.max()) + Vector2(CELL, CELL) * 0.5
	var horiz := absf(b.y - a.y) < 1.0
	var length := (absf(b.x - a.x) if horiz else absf(b.y - a.y)) + CELL * 1.6
	var beam := TextureRect.new()
	beam.texture = dot_tex
	beam.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	beam.stretch_mode = TextureRect.STRETCH_SCALE
	beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	beam.z_index = 35
	var thick := 34.0
	beam.size = Vector2(length, thick) if horiz else Vector2(thick, length)
	beam.pivot_offset = beam.size * 0.5
	beam.position = (a + b) * 0.5 - beam.size * 0.5
	beam.modulate = Color(colour.lightened(0.35), 0.0)
	beam.scale = Vector2(0.2, 1.0) if horiz else Vector2(1.0, 0.2)
	board_root.add_child(beam)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	beam.material = mat
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(beam, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(beam, "modulate:a", 0.85, 0.08)
	tw.tween_property(beam, "modulate:a", 0.0, 0.26).set_delay(0.14)
	tw.chain().tween_callback(beam.queue_free)

## Gem shards: a tight radial spray of the stone's colour as it pops.
func _fx_shards(cell: int, colour: Color, delay := 0.0) -> void:
	if not _fx_on():
		return
	var p := CPUParticles2D.new()
	p.amount = 6
	p.lifetime = 0.42
	p.one_shot = true
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 70.0
	p.initial_velocity_max = 130.0
	p.damping_min = 120.0
	p.damping_max = 180.0
	p.gravity = Vector2(0, 220)
	p.scale_amount_min = 0.3
	p.scale_amount_max = 0.55
	p.color = colour.lightened(0.45)
	p.texture = dot_tex
	p.position = _cell_pos(cell) + Vector2(CELL, CELL) * 0.5
	p.z_index = 41
	board_root.add_child(p)
	var tw := create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_callback(func() -> void: p.emitting = true)
	tw.tween_interval(0.6)
	tw.tween_callback(p.queue_free)

## The pop itself: each stone in a run goes in turn (a quick ripple from
## the group centre outward), swelling then snapping away with shards.
## Returns once the last stone is gone.
func _animate_pops(groups: Array, pop_cells: Array) -> void:
	var popping := {}
	for c in pop_cells:
		popping[c] = true
	var delay_of := {}
	for g in groups:
		var cells: Array = g["cells"]
		var mid := cells.size() / 2
		for k in range(cells.size()):
			var c: int = cells[k]
			var d := 0.03 * absi(k - mid) if _fx_on() else 0.0
			delay_of[c] = minf(delay_of.get(c, 9.0), d)
	var tw := create_tween()
	tw.set_parallel(true)
	var any := false
	for c in pop_cells:
		var node: TextureRect = gem_nodes[c]
		if node == null:
			continue
		any = true
		var d: float = delay_of.get(c, 0.0)
		if _fx_on():
			tw.tween_property(node, "scale", Vector2(1.32, 1.32), 0.07).set_delay(d).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(node, "scale", Vector2(0.05, 0.05), 0.11).set_delay(d + 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_property(node, "modulate", Color(1.6, 1.6, 1.6, 0.0), 0.11).set_delay(d + 0.07)
			_fx_shards(c, GEM_TINT[Board.base_of(grid[c])], d + 0.07)
		else:
			tw.tween_property(node, "scale", Vector2(0.05, 0.05), 0.15)
			tw.tween_property(node, "modulate:a", 0.0, 0.15)
	if any:
		await tw.finished
	else:
		tw.kill()

## A dealt board drops in row by row, bottom first, and lands with a
## squash. Used for a new encounter and both reshuffles.
func _drop_in_board() -> void:
	if not _fx_on():
		for n in gem_nodes:
			if n != null:
				n.modulate.a = 1.0
		return
	var was_busy := busy
	busy = true
	var tw := create_tween()
	tw.set_parallel(true)
	for i in range(Board.CELLS):
		var node: TextureRect = gem_nodes[i]
		if node == null:
			continue
		var row := i / 8
		var rest := _cell_pos(i) + Vector2(2, 2)
		node.position = rest - Vector2(0, 8 * PITCH * 0.55)
		node.modulate.a = 0.0
		var d := 0.025 * (7 - row) + 0.006 * (i % 8)
		tw.tween_property(node, "position", rest, 0.2).set_delay(d).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(node, "modulate:a", 1.0, 0.12).set_delay(d)
		if not Board.is_relic(grid[i]):
			_queue_squash(tw, node, d + 0.2)
	await tw.finished
	if not was_busy:
		busy = false

## Landing squash, appended to a parallel tween at time `at`.
func _queue_squash(tw: Tween, node: TextureRect, at: float) -> void:
	tw.tween_property(node, "scale", Vector2(1.12, 0.86), 0.05).set_delay(at)
	tw.tween_property(node, "scale", Vector2.ONE, 0.13).set_delay(at + 0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## A refused swap: both stones shiver and blush red before settling.
func _fx_reject(a: int, b: int) -> void:
	if not _fx_on():
		return
	for c in [a, b]:
		var node: TextureRect = gem_nodes[c]
		if node == null:
			continue
		var tw := node.create_tween()
		for k in range(4):
			tw.tween_property(node, "rotation", 0.16 * (1.0 if k % 2 == 0 else -1.0) * (1.0 - k * 0.2), 0.045)
		tw.tween_property(node, "rotation", 0.0, 0.05)
		var tc := node.create_tween()
		tc.tween_property(node, "self_modulate", Color(1.0, 0.55, 0.55), 0.06)
		tc.tween_property(node, "self_modulate", Color.WHITE, 0.2)

## Selected stone glows in a slow pulse (self_modulate, so it never fights
## the scale tweens relics breathe with); hint stones wiggle until cleared.
func _refresh_board_attention() -> void:
	if _sel_tween != null and _sel_tween.is_valid():
		_sel_tween.kill()
	if _sel_node != null and is_instance_valid(_sel_node):
		_sel_node.self_modulate = Color.WHITE
	_sel_node = null
	for t in _hint_tweens:
		if t != null and t.is_valid():
			t.kill()
	_hint_tweens.clear()
	for n in gem_nodes:
		if n != null and is_instance_valid(n) and n.rotation != 0.0 and not busy:
			n.rotation = 0.0
	if not _fx_on():
		return
	if selected >= 0 and selected < gem_nodes.size() and gem_nodes[selected] != null:
		_sel_node = gem_nodes[selected]
		_sel_tween = _sel_node.create_tween().set_loops()
		_sel_tween.tween_property(_sel_node, "self_modulate", Color(1.35, 1.3, 1.1), 0.35).set_trans(Tween.TRANS_SINE)
		_sel_tween.tween_property(_sel_node, "self_modulate", Color.WHITE, 0.35).set_trans(Tween.TRANS_SINE)
	for k in range(hint_cells.size()):
		var hn: TextureRect = gem_nodes[hint_cells[k]]
		if hn == null:
			continue
		var t := hn.create_tween().set_loops()
		t.tween_interval(0.15 * k)
		t.tween_property(hn, "rotation", 0.14, 0.08)
		t.tween_property(hn, "rotation", -0.14, 0.12)
		t.tween_property(hn, "rotation", 0.0, 0.08)
		t.tween_interval(0.9 - 0.15 * k)
		_hint_tweens.append(t)

## Idle glint: while the board waits on the player, a random stone catches
## the light now and then — a quick brighten, like a gem turning.
func _start_idle_glints() -> void:
	_glint_timer = Timer.new()
	_glint_timer.wait_time = 1.4
	_glint_timer.autostart = true
	add_child(_glint_timer)
	_glint_timer.timeout.connect(_idle_glint)

func _idle_glint() -> void:
	if not _fx_on() or busy or battle_over or gem_nodes.is_empty():
		return
	if pick_root != null and pick_root.visible:
		return
	var i := randi() % gem_nodes.size()
	var node: TextureRect = gem_nodes[i]
	if node == null or node == _sel_node or hint_cells.has(i):
		return
	var tw := node.create_tween()
	tw.tween_property(node, "self_modulate", Color(1.7, 1.7, 1.6), 0.12).set_trans(Tween.TRANS_SINE)
	tw.tween_property(node, "self_modulate", Color.WHITE, 0.3).set_trans(Tween.TRANS_SINE)

func _rebuild_gems() -> void:
	for n in gem_nodes:
		if n != null and is_instance_valid(n):
			n.queue_free()
	gem_nodes.clear()
	for i in range(Board.CELLS):
		var g := _make_gem(grid[i])
		g.position = _cell_pos(i) + Vector2(2, 2)
		board_root.add_child(g)
		gem_nodes.append(g)

func _update_highlights() -> void:
	_refresh_enemy_eye()
	sel_box.visible = selected >= 0
	if selected >= 0:
		sel_box.position = _cell_pos(selected)
	for k in range(2):
		var hb: Panel = hint_boxes[k]
		if k < hint_cells.size():
			hb.visible = true
			hb.position = _cell_pos(hint_cells[k])
		else:
			hb.visible = false
	_refresh_board_attention()

# ---------------- UI ----------------

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#17121d")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# v4.7: the chapter's painted place, dimmed, behind the whole battle.
	battle_bg = TextureRect.new()
	battle_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	battle_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	battle_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	battle_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	battle_bg.modulate = Color(0.62, 0.6, 0.68)
	add_child(battle_bg)
	_chapter_bg()
	var vig := TextureRect.new()
	var vg := GradientTexture2D.new()
	vg.fill = GradientTexture2D.FILL_RADIAL
	vg.fill_from = Vector2(0.5, 0.5)
	vg.fill_to = Vector2(1.05, 1.05)
	var grad := Gradient.new()
	grad.set_color(0, Color(0.04, 0.02, 0.06, 0.15))
	grad.set_color(1, Color(0.02, 0.01, 0.03, 0.82))
	vg.gradient = grad
	vg.width = 256
	vg.height = 144
	vig.texture = vg
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vig)
	# Top banner: carved wood across the head of the screen.
	var topbar := Panel.new()
	topbar.position = Vector2(4, 2)
	topbar.size = Vector2(1272, 50)
	topbar.add_theme_stylebox_override("panel", _banner_box())
	topbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(topbar)

	var title := Label.new()
	title.text = "Everwood: Singing Stones"
	title.add_theme_font_size_override("font_size", 19)
	title.add_theme_color_override("font_color", Color("#f3d58a"))
	title.position = Vector2(52, 4)
	_tfont(title, true)
	add_child(title)
	var ver := Label.new()
	ver.text = VERSION
	ver.add_theme_font_size_override("font_size", 11)
	ver.add_theme_color_override("font_color", Color("#a89878"))
	ver.position = Vector2(960, 29)
	ver.size = Vector2(262, 16)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(ver)

	turn_label = Label.new()
	turn_label.add_theme_font_size_override("font_size", 14)
	turn_label.add_theme_color_override("font_color", Color("#ece0c4"))
	turn_label.position = Vector2(52, 27)
	_tfont(turn_label, false, 3)
	add_child(turn_label)

	pools_label = Label.new()
	pools_label.add_theme_font_size_override("font_size", 14)
	pools_label.add_theme_color_override("font_color", Color("#e8dcc0"))
	pools_label.position = Vector2(560, 15)
	pools_label.add_theme_constant_override("outline_size", 3)
	pools_label.add_theme_color_override("font_outline_color", Color("#120a06"))
	add_child(pools_label)

	# --- Heroes (left) ---
	var hero_box := VBoxContainer.new()
	hero_box.position = Vector2(16, 58)
	hero_box.add_theme_constant_override("separation", 4)
	add_child(hero_box)
	for hi in range(heroes.size()):
		var h: Dictionary = heroes[hi]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(348, 204)
		var cbox := _card_box(Color.WHITE, 8)
		cbox.content_margin_left = 9
		cbox.content_margin_right = 9
		card.add_theme_stylebox_override("panel", cbox)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 4)
		card.add_child(cvb)
		# v1.2 layout (Craig): with only three heroes there's room to put
		# the portrait big on top, with name, health and skills underneath.
		var centre := CenterContainer.new()
		cvb.add_child(centre)
		var tex := TextureRect.new()
		# Portraits are tall busts (462x866): a centred square crop decapitated
		# everyone (Craig's v0.3.2 note). Show a top-anchored region instead —
		# head and shoulders, now in a bigger 94x112 frame (v1.4).
		var src: Texture2D = load("res://art/portraits/portrait_%s.png" % h["portrait"])
		var atlas := AtlasTexture.new()
		atlas.atlas = src
		var pw := src.get_width()
		var ph := int(round(pw * 112.0 / 94.0))
		atlas.region = Rect2(0, 36, pw, mini(ph, src.get_height() - 36))
		tex.texture = atlas
		tex.custom_minimum_size = Vector2(94, 112)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		# v4.7: the bust sits in a gilt mount, rimmed in the hero's stone colour.
		var mount := PanelContainer.new()
		var mst := _style(Color("#140d10"), Color("#c9a24e"), 2)
		mst.set_corner_radius_all(4)
		mst.shadow_color = Color(CHEX[h["colour"]], 0.45)
		mst.shadow_size = 6
		mount.add_theme_stylebox_override("panel", mst)
		mount.add_child(tex)
		centre.add_child(mount)
		var nm := Label.new()
		nm.add_theme_font_size_override("font_size", 14)
		nm.add_theme_color_override("font_color", Color("#f3dfa2"))
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_tfont(nm, false, 3)
		# v4.23 (Craig): a small stone beside the stone's name.
		var nrow := HBoxContainer.new()
		nrow.alignment = BoxContainer.ALIGNMENT_CENTER
		nrow.add_theme_constant_override("separation", 4)
		nrow.add_child(nm)
		nrow.add_child(_stone_icon(h["colour"], 18))
		var stn := Label.new()
		stn.add_theme_font_size_override("font_size", 14)
		stn.add_theme_color_override("font_color", GEM_TINT[h["colour"]])
		_tfont(stn, false, 3)
		nrow.add_child(stn)
		cvb.add_child(nrow)
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(326, 11)
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background", _bar_trough())
		bar.add_theme_stylebox_override("fill", _band_fill(1.0))
		cvb.add_child(bar)
		var spell_row := HBoxContainer.new()
		spell_row.add_theme_constant_override("separation", 4)
		cvb.add_child(spell_row)
		var sbtns: Array = []
		for si in range(h["spells"].size()):
			var b := Button.new()
			b.add_theme_font_size_override("font_size", 10)
			b.custom_minimum_size = Vector2(106, 37)
			b.clip_text = true # never let the text widen the card
			_spell_tablet(b, h["colour"])
			_animate_spell_btn(b, h["colour"], fmod(hi * 0.37 + si * 0.21, 1.0))
			b.pressed.connect(_on_spell.bind(hi, si))
			spell_row.add_child(b)
			sbtns.append(b)
		hero_box.add_child(card)
		hero_cards.append({"panel": card, "name": nm, "stone": stn, "bar": bar, "tex": tex, "spells": sbtns})

	# Flair layer (v1.6): spell streaks, impact bursts, heal sparkles —
	# above the board and cards, below banners (60) and dialogue (150).
	fx_layer = Control.new()
	fx_layer.position = Vector2.ZERO
	fx_layer.size = Vector2(1280, 720)
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.z_index = 55
	add_child(fx_layer)

	# --- Board (centre): static cell backs + gem nodes ---
	# v4.7: rune-stone frame around the board (drawn outside it).
	var bframe := Panel.new()
	bframe.position = Vector2(384 - 16, 66 - 16)
	bframe.size = Vector2(7 * PITCH + CELL + 32, 7 * PITCH + CELL + 32)
	var bfs := _nine(UI_BOARD, 39, 39, 0)
	bfs.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	bfs.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	bframe.add_theme_stylebox_override("panel", bfs)
	bframe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bframe)
	board_frame = bframe
	board_root = Control.new()
	board_root.position = Vector2(384, 66)
	board_root.custom_minimum_size = Vector2(8 * PITCH, 8 * PITCH)
	board_root.mouse_filter = Control.MOUSE_FILTER_STOP
	board_root.gui_input.connect(_on_board_input)
	add_child(board_root)
	for i in range(Board.CELLS):
		var back := Panel.new()
		back.custom_minimum_size = Vector2(CELL, CELL)
		back.size = Vector2(CELL, CELL)
		back.position = _cell_pos(i)
		# v4.7: carved sockets in the slate, faintly chequered.
		var cx := i % 8
		var cy := i / 8
		var sock := _style(Color(0.03, 0.03, 0.06, 0.55 if (cx + cy) % 2 == 0 else 0.38), Color(0.75, 0.82, 1.0, 0.08), 1)
		sock.set_corner_radius_all(7)
		back.add_theme_stylebox_override("panel", sock)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		board_root.add_child(back)
	sel_box = Panel.new()
	sel_box.size = Vector2(CELL, CELL)
	sel_box.add_theme_stylebox_override("panel", _style(Color(0, 0, 0, 0), Color("#ffd94d"), 3))
	sel_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sel_box.visible = false
	sel_box.z_index = 30
	board_root.add_child(sel_box)
	for k in range(2):
		var hb := Panel.new()
		hb.size = Vector2(CELL, CELL)
		hb.add_theme_stylebox_override("panel", _style(Color(0, 0, 0, 0), Color("#7dd87d"), 3))
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.visible = false
		hb.z_index = 30
		board_root.add_child(hb)
		hint_boxes.append(hb)
	for k in range(10):
		var eb := Panel.new()
		eb.size = Vector2(CELL, CELL)
		var est := _style(Color(0.9, 0.12, 0.08, 0.16), Color("#ff4a3a"), 4)
		eb.add_theme_stylebox_override("panel", est)
		eb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		eb.visible = false
		eb.z_index = 29
		board_root.add_child(eb)
		eye_boxes.append(eb)
	eye_label = Label.new()
	eye_label.position = Vector2(382, 580)
	eye_label.add_theme_constant_override("outline_size", 3)
	eye_label.add_theme_color_override("font_outline_color", Color("#120a06"))
	eye_label.size = Vector2(500, 22)
	eye_label.tooltip_text = "The match the enemy would make if its turn came now. Match or move those stones first."
	eye_label.add_theme_font_size_override("font_size", 13)
	eye_label.add_theme_color_override("font_color", Color("#ff9a7a"))
	eye_label.clip_text = true
	add_child(eye_label)

	var log_glass := Panel.new()
	log_glass.position = Vector2(372, 580)
	log_glass.size = Vector2(520, 96)
	log_glass.add_theme_stylebox_override("panel", _glass())
	log_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(log_glass)
	log_label = Label.new()
	log_label.position = Vector2(382, 601)
	log_label.size = Vector2(500, 72)
	log_label.clip_text = true
	log_label.max_lines_visible = 3
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_label.add_theme_font_size_override("font_size", 13)
	log_label.add_theme_color_override("font_color", Color("#cfc4dd"))
	add_child(log_label)

	var hint_btn := Button.new()
	hint_btn.text = "Hint"
	hint_btn.position = Vector2(384, 682)
	hint_btn.custom_minimum_size = Vector2(90, 30)
	hint_btn.pressed.connect(_on_hint)
	add_child(hint_btn)
	var restart_btn := Button.new()
	restart_btn.text = "Restart battle"
	restart_btn.position = Vector2(484, 682)
	restart_btn.custom_minimum_size = Vector2(130, 30)
	restart_btn.pressed.connect(func() -> void: _start_encounter())
	add_child(restart_btn)
	var sound_btn := Button.new()
	sound_btn.text = "Sound: on"
	sound_btn.position = Vector2(624, 682)
	sound_btn.custom_minimum_size = Vector2(100, 30)
	sound_btn.pressed.connect(func() -> void:
		var bus := AudioServer.get_bus_index("Master")
		var muted := AudioServer.is_bus_mute(bus)
		AudioServer.set_bus_mute(bus, not muted)
		sound_btn.text = "Sound: off" if not muted else "Sound: on")
	add_child(sound_btn)

	# --- Enemy (right) ---
	epanel = PanelContainer.new()
	epanel.position = Vector2(916, 66)
	epanel.custom_minimum_size = Vector2(348, 366)
	var eps := _card_box(Color(1.08, 0.95, 0.9), 8)
	eps.content_margin_left = 9
	eps.content_margin_right = 9
	epanel.add_theme_stylebox_override("panel", eps)
	var evb := VBoxContainer.new()
	epanel.add_child(evb)
	enemy_title_label = Label.new()
	enemy_title_label.add_theme_font_size_override("font_size", 19)
	enemy_title_label.add_theme_color_override("font_color", Color("#ffcf7a"))
	_tfont(enemy_title_label, false, 4)
	enemy_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	evb.add_child(enemy_title_label)
	enemy_sub_label = Label.new()
	enemy_sub_label.add_theme_font_size_override("font_size", 12)
	enemy_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	enemy_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	evb.add_child(enemy_sub_label)
	# The Armour FILLS his frame (v0.5.4 — Craig's progression: v0.5.2's crop
	# cut him off; v0.5.3's letterbox left him small with dead sides). The
	# portrait's parchment background was outpainted sideways into a true
	# landscape piece at the frame's exact 3:2 aspect, so COVER fills the
	# frame edge-to-edge while the figure himself stays whole.
	var frame := Panel.new()
	enemy_frame = frame
	frame.custom_minimum_size = Vector2(330, 172) # v4.6: shorter, to fit the attack meters
	frame.add_theme_stylebox_override("panel", _style(Color("#2a2016"), Color("#c7a24c"), 2))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_contents = true # M4: the portrait's idle drift must not bleed over the gilt frame
	enemy_tex = TextureRect.new()
	enemy_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	enemy_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	enemy_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	enemy_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(enemy_tex)
	evb.add_child(frame)
	enemy_hp_bar = ProgressBar.new()
	enemy_hp_bar.custom_minimum_size = Vector2(320, 16)
	enemy_hp_bar.show_percentage = false
	enemy_hp_bar.add_theme_stylebox_override("background", _bar_trough())
	enemy_hp_bar.add_theme_stylebox_override("fill", _band_fill(1.0))
	evb.add_child(enemy_hp_bar)
	enemy_hp_label = Label.new()
	enemy_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	evb.add_child(enemy_hp_label)
	enemy_mana_label = Label.new()
	enemy_mana_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	evb.add_child(enemy_mana_label)
	eab_box = VBoxContainer.new()
	eab_box.add_theme_constant_override("separation", 2)
	evb.add_child(eab_box)
	enemy_status_label = Label.new()
	enemy_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# v4.5: smaller, so surge/poison/daze clear the Way-Lantern panel.
	enemy_status_label.add_theme_font_size_override("font_size", 12)
	enemy_status_label.add_theme_color_override("font_color", Color("#e8c98a"))
	evb.add_child(enemy_status_label)
	add_child(epanel)
	var ehelp := Button.new()
	ehelp.text = "?"
	ehelp.tooltip_text = "How enemies fight"
	ehelp.add_theme_font_size_override("font_size", 14)
	ehelp.position = Vector2(1228, 72)
	ehelp.custom_minimum_size = Vector2(28, 28)
	var hb := _flat(Color("#2a1810"), 14)
	hb.border_color = Color("#d9a845")
	hb.set_border_width_all(2)
	hb.set_content_margin_all(2)
	var hbh := hb.duplicate() as StyleBoxFlat
	hbh.bg_color = Color("#5a3818")
	ehelp.add_theme_stylebox_override("normal", hb)
	ehelp.add_theme_stylebox_override("hover", hbh)
	ehelp.add_theme_stylebox_override("pressed", hbh)
	_tfont(ehelp, false, 3)
	ehelp.pressed.connect(func() -> void: _show_enemy_tip())
	add_child(ehelp)

	# --- Item panel (Way-Lantern) ---
	var ipanel := PanelContainer.new()
	ipanel.position = Vector2(916, 452)
	ipanel.custom_minimum_size = Vector2(348, 84)
	var ips := _card_box(Color(0.8, 1.0, 0.78), 8)
	ips.content_margin_left = 28
	ips.content_margin_right = 26
	ips.content_margin_top = 10
	ips.content_margin_bottom = 12
	ipanel.add_theme_stylebox_override("panel", ips)
	var ivb := VBoxContainer.new()
	ipanel.add_child(ivb)
	var ihead := Label.new() # v4.18: the worn charms (the Satchel on the map changes them)
	ihead.text = "CHARMS WORN"
	ihead.add_theme_font_size_override("font_size", 12)
	ihead.add_theme_color_override("font_color", Color("#e8d49a"))
	_tfont(ihead, false, 2)
	ivb.add_child(ihead)
	charm_panel_lbl = Label.new()
	charm_panel_lbl.add_theme_font_size_override("font_size", 11)
	charm_panel_lbl.add_theme_color_override("font_color", Color("#c4cfae"))
	charm_panel_lbl.custom_minimum_size = Vector2(290, 0)
	charm_panel_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	charm_panel_lbl.max_lines_visible = 3
	ivb.add_child(charm_panel_lbl)
	_refresh_charm_panel()
	add_child(ipanel)

	# Help lives in a scroll box (v0.5.3): the text outgrew the fixed panel
	# two versions ago and its tail was silently clipped.
	var help_glass := Panel.new()
	help_glass.position = Vector2(912, 542)
	help_glass.size = Vector2(356, 170)
	help_glass.add_theme_stylebox_override("panel", _glass())
	help_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(help_glass)
	var help_scroll := ScrollContainer.new()
	help_scroll.position = Vector2(922, 548)
	help_scroll.size = Vector2(340, 158)
	help_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(help_scroll)
	var help := Label.new()
	help.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.add_theme_font_size_override("font_size", 12)
	help.add_theme_color_override("font_color", Color("#b8aac9"))
	help.text = "HOW IT PLAYS\n\n• THE EXPEDITION: travel the map stop by stop, chapter by chapter. Win a fight to advance; fall, and the party retreats to Everwood — healed, and the stop still waits.\n\n• THE ROAD: between stops wait skirmishes (⚔) and events (✦). Clearing a road sets up the next fight; events offer a choice.\n\n• CHARMS: found on the road and in big fights. Wear up to 2 from the Satchel on the map — they work in every fight.\n\n• Click two neighbouring stones to swap. Match 3+ of a colour to charge that hero's spells — cast them free.\n\n• Shatter stones deal direct damage. The ★ Singing Stone is wild. Match 4+ for an EXTRA TURN — one in a row (a bonus move can't earn another; the same goes for enemies).\n\n• Benched companions' stones still fall, rarely and greyed out. They charge no one and make no Relic, but a foe that feeds on them can use them.\n\n• ENEMIES play the SAME board. When ITS swap matches stones, it charges the meters on its panel; a full meter (READY) strikes next turn. The RED RINGS show the match it wants next — take or break them to starve it. (? on its panel explains.)\n\n• Match 4+ and a stone MORPHS into a RELIC — match it again for a free signature spell. 5-match = BLAZING, half again as strong. Enemies fizzle relics they match.\n\n• Third spells bend the board itself — convert, transmute, reshuffle."
	help_scroll.add_child(help)

	banner_label = Label.new()
	banner_label.add_theme_font_size_override("font_size", 30)
	_tfont(banner_label, true, 6)
	banner_label.position = Vector2(384, 300)
	banner_label.size = Vector2(500, 60)
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.visible = false
	banner_label.z_index = 60 # over the gems — it was being drawn under them
	add_child(banner_label)

	# Chapter flow button (M1): appears when an encounter ends — Continue
	# after a win, Retreat after a fall (light retreat, Craig's pick).
	flow_btn = Button.new()
	flow_btn.text = "Continue →"
	flow_btn.add_theme_font_size_override("font_size", 18)
	flow_btn.position = Vector2(515, 376)
	flow_btn.custom_minimum_size = Vector2(250, 44)
	flow_btn.z_index = 50
	_tablet(flow_btn)
	flow_btn.visible = false
	flow_btn.pressed.connect(_on_flow)
	add_child(flow_btn)

	party_btn = Button.new()
	party_btn.text = "Party"
	party_btn.position = Vector2(734, 682)
	party_btn.custom_minimum_size = Vector2(90, 30)
	party_btn.pressed.connect(_open_pick)
	add_child(party_btn)
	var options_btn := Button.new()
	options_btn.text = "Options"
	options_btn.position = Vector2(830, 682)
	options_btn.custom_minimum_size = Vector2(80, 30)
	options_btn.pressed.connect(_open_options)
	add_child(options_btn)

	_build_pick_screen()
	_build_chapter_screens()

# ---------------- Battle state / UI refresh ----------------

## Install an enemy from ENEMY_DEFS into the live enemy panel (M1).
# ---------------- Animated enemies (v4.2, Dec 2026) ----------------
# Each enemy painting was animated on SpriteCook (idle loop + attack
# clip, 12 frames at 8 fps, see art-src/anim/). The strips live in
# art/anim/enemy_<img>_<idle|attack>.jpg as one horizontal row of frames.
# A missing strip just leaves the static painting — nothing depends on
# them. Presentation only: the attack clip is fired from _damage_party
# and never awaited, so the enemy turn's timing is unchanged.

const EANIM_FRAMES := 12
const EANIM_FPS := 8.0
var _eanim_cache := {} # "img:mode" -> Array[AtlasTexture] (empty = none)
var _eanim_img := ""
var _eanim_mode := "" # "idle" / "attack" / ""
var _eanim_frames: Array = []
var _eanim_i := 0
var _eanim_dir := 1
var _eanim_t := 0.0

func _eanim_load(img: String, which: String) -> Array:
	var key := "%s:%s" % [img, which]
	if _eanim_cache.has(key):
		return _eanim_cache[key]
	var frames: Array = []
	var path := "res://art/anim/enemy_%s_%s.jpg" % [img, which]
	if ResourceLoader.exists(path):
		var strip: Texture2D = load(path)
		var fw := float(strip.get_width()) / EANIM_FRAMES
		for k in range(EANIM_FRAMES):
			var at := AtlasTexture.new()
			at.atlas = strip
			at.region = Rect2(fw * k, 0, fw, strip.get_height())
			frames.append(at)
	_eanim_cache[key] = frames
	return frames

func _enemy_anim_start(img: String) -> void:
	_enemy_anim_stop() # a new enemy cuts in clean (no dissolve from the last one)
	_eanim_img = img
	_eanim_set("idle")

func _enemy_anim_stop() -> void:
	_eanim_img = ""
	_eanim_mode = ""
	_eanim_frames = []
	if _eanim_ghost != null and is_instance_valid(_eanim_ghost):
		_eanim_ghost.modulate.a = 0.0

func _eanim_set(which: String) -> void:
	var frames := _eanim_load(_eanim_img, which)
	if frames.is_empty():
		if which == "idle":
			_eanim_mode = ""
			_eanim_frames = []
		return # no attack clip: stay on idle
	if _eanim_mode != "" and _eanim_mode != which and _fx_on():
		_eanim_crossfade(enemy_tex.texture)
	_eanim_mode = which
	_eanim_frames = frames
	_eanim_i = 0
	_eanim_dir = 1
	_eanim_t = 0.0
	enemy_tex.texture = frames[0]

## Clip changes (idle -> attack -> idle) dissolve over a fifth of a second:
## the attack's last frame doesn't land exactly on the idle pose, so a hard
## cut would pop. A ghost of the outgoing frame sits over the panel art
## (same fit, inherits the M4 drift) and fades out.
var _eanim_ghost: TextureRect
func _eanim_crossfade(from_tex: Texture2D) -> void:
	if from_tex == null:
		return
	if _eanim_ghost == null or not is_instance_valid(_eanim_ghost):
		_eanim_ghost = TextureRect.new()
		_eanim_ghost.set_anchors_preset(Control.PRESET_FULL_RECT)
		_eanim_ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_eanim_ghost.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_eanim_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		enemy_tex.add_child(_eanim_ghost)
	_eanim_ghost.texture = from_tex
	_eanim_ghost.modulate.a = 1.0
	var tw := _eanim_ghost.create_tween()
	tw.tween_property(_eanim_ghost, "modulate:a", 0.0, 0.2)

func _enemy_anim_attack() -> void:
	if _eanim_img == "" or not _fx_on():
		return
	_eanim_set("attack")

func _process(delta: float) -> void:
	if _eanim_mode == "" or _eanim_frames.is_empty() or enemy_tex == null:
		return
	if not _fx_on():
		# Reduced motion: hold the first idle frame (the painting itself).
		if _eanim_mode != "idle" or _eanim_i != 0:
			_eanim_set("idle")
		return
	_eanim_t += delta
	var step := 1.0 / EANIM_FPS
	if _eanim_t < step:
		return
	_eanim_t -= step
	if _eanim_mode == "attack":
		_eanim_i += 1
		if _eanim_i >= _eanim_frames.size():
			_eanim_set("idle")
			return
	else:
		# Idle ping-pongs, so even an imperfect loop never pops.
		_eanim_i += _eanim_dir
		if _eanim_i >= _eanim_frames.size() - 1 or _eanim_i <= 0:
			_eanim_dir = -_eanim_dir
			_eanim_i = clampi(_eanim_i, 0, _eanim_frames.size() - 1)
	enemy_tex.texture = _eanim_frames[_eanim_i]

func _set_enemy(key: String) -> void:
	var def: Dictionary = ENEMY_DEFS[key]
	enemy_artwork = false
	enemy_hp_bar.visible = true
	var ehp := int(round(float(def["hp"]) * _enemy_hp_scale()))
	var ename: String = def["name"]
	var esub: String = def["sub"]
	if current_node.get("skirmish", false): # v4.17: a lesser foe on the road
		ehp = int(current_node["foe_hp"])
		ename = current_node["foe_name"]
		esub = current_node["foe_sub"]
	enemy = {"key": key, "name": ename, "sub": esub, "hp": ehp, "max": ehp, "poison": 0, "dazed": false, "def": def}
	enemy_mana = {0: 0, 1: 0, 2: 0, 3: 0, 4: 0}
	enemy_title_label.text = ename.to_upper()
	enemy_sub_label.text = esub
	enemy_tex.texture = load("res://art/portraits/portrait_%s_wide.png" % def["img"])
	enemy_tex.modulate = def.get("tint", Color.WHITE)
	_enemy_anim_start(String(def["img"]))

## Between encounters the monster box shows game artwork, not a picture
## of the last monster fought (Craig, v1.5).
func _enemy_to_artwork() -> void:
	enemy_artwork = true
	_enemy_anim_stop()
	enemy_title_label.text = "EVERWOOD"
	enemy_sub_label.text = "A city waits beneath the mountain"
	enemy_tex.texture = load("res://art/backdrop.jpg")
	enemy_tex.modulate = Color.WHITE
	enemy_hp_label.text = ""
	enemy_mana_label.text = ""
	enemy_status_label.text = ""
	enemy_hp_bar.visible = false

## Start the current node's encounter (battle waves, or Sing to the Door).
## The party camps between stops, so every encounter starts at full HP.
func _start_encounter() -> void:
	player_bonus = false
	_chapter_bg()
	mode = "sing" if current_node.get("kind", "battle") == "sing" else "battle"
	wave_keys = current_node.get("waves", [])
	wave_idx = 0
	for h in heroes:
		h["hp"] = h["max"]
	mana = {0: 0, 1: 0, 2: 0, 3: 0, 4: 0}
	enemy_mana = {0: 0, 1: 0, 2: 0, 3: 0, 4: 0}
	if lantern_on and mode == "battle":
		mana[Board.DAWN] = 3
	ward = 0
	if mode == "sing":
		# The door hums in the colours of the stones the party carries
		# (v1.1: with two colours benched, a fixed four-colour song could
		# have soft-locked the finale — the song now adapts to the trio).
		sing_need = {}
		for ah in _active_heroes():
			sing_need[ah["colour"]] = 16
		sing_got = {0: 0, 1: 0, 2: 0, 3: 0, 4: 0}
		enemy = {"key": "door", "name": String(current_node.get("sing_enemy", "The Sealed Door")), "hp": 1, "max": 1, "poison": 0, "dazed": false, "def": {}}
		enemy_title_label.text = String(current_node.get("sing_name", "THE SEALED DOOR"))
		enemy_sub_label.text = String(current_node.get("sing_sub", "It hums in your party's colours, patient as geology"))
		_enemy_anim_stop()
		enemy_tex.texture = load("res://art/portraits/portrait_%s_wide.png" % String(current_node.get("sing_img", "door")))
	elif not wave_keys.is_empty():
		_set_enemy(wave_keys[0])
		if tut_pending or (tips_enabled and chapter_started and chapter == 1 and current_node.get("id", "") == "road" and not seen_tutorial):
			_start_tutorial.call_deferred()
		elif tips_enabled and chapter_started and not seen_enemy_tip:
			_show_enemy_tip.call_deferred()
	grid = Board.new_board(rng)
	busy = false
	battle_over = false
	turn_side = "player"
	selected = -1
	hint_cells = []
	log_lines = []
	_apply_openers()
	banner_label.visible = false
	flow_btn.visible = false
	_rebuild_gems()
	_drop_in_board() # v4.1: the board deals itself in (not awaited; it holds busy)
	if mode == "sing":
		var names: Array = []
		var skeys: Array = sing_need.keys()
		skeys.sort()
		for t in skeys:
			names.append(CNAME[t])
		_log(String(current_node.get("sing_log", "The door hums in your party's colours: %s. Feed it those — Shatter is only noise here.")) % ", ".join(names))
	else:
		_log("%s — the expedition holds its ground." % current_node.get("title", "Battle"))
	_refresh()

func _sing_progress() -> int: # progress, capped per colour at its need
	var total := 0
	for t in sing_need.keys():
		total += mini(sing_got.get(t, 0), sing_need[t])
	return total

func _sing_target() -> int:
	var total := 0
	for t in sing_need.values():
		total += t
	return total

func _sing_done() -> bool:
	for t in sing_need.keys():
		if sing_got.get(t, 0) < sing_need[t]:
			return false
	return true

var log_echo := false # --log-echo: copy the battle log to stdout (sims/debugging)

func _log(msg: String) -> void:
	if log_echo:
		print("LOG ", msg)
	log_lines.append(msg)
	while log_lines.size() > 5:
		log_lines.pop_front()
	log_label.text = "\n".join(log_lines)
	# Newest lines win: skip whatever wrapped lines no longer fit.
	log_label.lines_skipped = 0
	log_label.lines_skipped = maxi(0, log_label.get_line_count() - 3)

func _refresh() -> void:
	_update_highlights()
	if tut_active:
		if battle_over:
			_tut_finish(false)
			_refresh_enemy_eye()
		elif tut_waiting.has("spell_ready") and not busy and turn_side == "player":
			for hi2 in range(heroes.size()):
				if _in_party(hi2):
					for sp3 in heroes[hi2]["spells"]:
						if heroes[hi2]["hp"] > 0 and mana[heroes[hi2]["colour"]] >= sp3["cost"]:
							_tut_notify("spell_ready")
	for hi in range(heroes.size()):
		var h: Dictionary = heroes[hi]
		var c: Dictionary = hero_cards[hi]
		c["panel"].visible = _in_party(hi)
		if not _in_party(hi):
			continue
		c["name"].text = "%s (%s)  HP %d/%d  " % [h["name"], h["role"], h["hp"], h["max"]]
		c["stone"].text = "%s %d" % [CNAME[h["colour"]], mana[h["colour"]]]
		var bar: ProgressBar = c["bar"]
		bar.max_value = h["max"]
		# Health colour bands (Craig, Nov 15): green above half, yellow
		# above quarter, red at quarter or below.
		var frac := float(h["hp"]) / float(maxi(1, h["max"]))
		bar.add_theme_stylebox_override("fill", _band_fill(frac))
		if not battle_over and _fx_on() and Engine.get_process_frames() > 2:
			var tw := create_tween()
			tw.tween_property(bar, "value", float(h["hp"]), 0.35)
		else:
			bar.value = h["hp"]
		c["tex"].modulate = Color(1, 1, 1) if h["hp"] > 0 else Color(0.35, 0.35, 0.35)
		for si in range(h["spells"].size()):
			var sp: Dictionary = h["spells"][si]
			var btn: Button = c["spells"][si]
			btn.text = "%s (%d)\n%s" % [sp["name"], sp["cost"], sp["desc"]]
			_fit_spell_text(btn)
			var sing_ok: bool = mode != "sing" or sp["kind"] in ["convert", "wildify", "shuffle"]
			btn.disabled = busy or battle_over or h["hp"] <= 0 or mana[h["colour"]] < sp["cost"] or not sing_ok
			# Stone-to-gold flash the moment a spell powers up (v1.4).
			var was_dis: bool = btn.get_meta("was_dis", true)
			if was_dis and not btn.disabled:
				var tw := create_tween()
				btn.modulate = Color(1.7, 1.45, 0.85)
				tw.tween_property(btn, "modulate", Color.WHITE, 0.5)
				if Engine.get_process_frames() > 2:
					_spell_sparks(btn, h["colour"])
			btn.set_meta("was_dis", btn.disabled)
			_spell_life(btn, not btn.disabled)
		# M4 card polish: a hero holding a castable spell carries a
		# living border in their own stone colour — the charge reads
		# from across the room, no mana-counting needed.
		var charged := false
		if not battle_over and h["hp"] > 0:
			for sp2 in h["spells"]:
				if mana[h["colour"]] >= sp2["cost"]:
					charged = true
					break
		if bool(c["panel"].get_meta("charged", false)) != charged:
			c["panel"].set_meta("charged", charged)
			# v4.7: a charged hero's frame glows in their stone colour.
			var cb := _card_box(Color.WHITE.lerp(Color(CHEX[h["colour"]]), 0.55) * 1.35 if charged else Color.WHITE, 8)
			cb.content_margin_left = 9
			cb.content_margin_right = 9
			c["panel"].add_theme_stylebox_override("panel", cb)
	if enemy_artwork:
		enemy_hp_label.text = ""
		enemy_mana_label.text = ""
		enemy_status_label.text = ""
	elif mode == "sing":
		enemy_hp_bar.max_value = _sing_target()
		enemy_hp_bar.add_theme_stylebox_override("fill", _band_fill(float(_sing_progress()) / float(maxi(1, _sing_target()))))
		if _fx_on():
			var stw := create_tween()
			stw.tween_property(enemy_hp_bar, "value", float(_sing_progress()), 0.35)
		else:
			enemy_hp_bar.value = _sing_progress()
		enemy_hp_label.text = "Song %d / %d" % [_sing_progress(), _sing_target()]
		var feed_names: Array = []
		var fkeys: Array = sing_need.keys()
		fkeys.sort()
		for t in fkeys:
			feed_names.append(CNAME[t])
		enemy_mana_label.text = "Feed the song: " + " · ".join(feed_names)
		if eab_box != null:
			eab_box.visible = false
		enemy_mana_label.add_theme_color_override("font_color", Color("#ece4f5"))
		enemy_status_label.text = ""
	else:
		enemy_hp_bar.max_value = enemy["max"]
		enemy_hp_bar.add_theme_stylebox_override("fill", _band_fill(float(enemy["hp"]) / float(maxi(1, enemy["max"]))))
		if _fx_on():
			var etw := create_tween()
			etw.tween_property(enemy_hp_bar, "value", float(enemy["hp"]), 0.35)
		else:
			enemy_hp_bar.value = enemy["hp"]
		enemy_hp_label.text = "HP %d / %d" % [enemy["hp"], enemy["max"]]
		var def: Dictionary = enemy.get("def", {})
		# v4.6 (Craig: "the whole monster attack scheme is unclear"): the
		# old one-line "Leaf 0 · Dawn 0 — Kindle 9 · Glare 6" is now a
		# plain sentence plus one meter per attack (see _refresh_enemy_meters).
		var feed_names: Array = []
		for ab in def.get("abilities", []):
			if not feed_names.has(CNAME[ab["colour"]]):
				feed_names.append(CNAME[ab["colour"]])
		enemy_mana_label.text = "Only ITS %s matches charge it — yours starve it:" % " / ".join(feed_names)
		enemy_mana_label.add_theme_font_size_override("font_size", 12)
		enemy_mana_label.add_theme_color_override("font_color", Color("#cdbfdd"))
		_refresh_enemy_meters()
		var status_parts: Array = []
		if enemy["poison"] > 0:
			status_parts.append("☠ Poisoned (%d turns)" % enemy["poison"])
		if enemy["dazed"]:
			status_parts.append("✺ Dazed: casts nothing next turn")
		enemy_status_label.text = " · ".join(status_parts)
	if mode == "sing":
		turn_label.text = String(current_node.get("sing_header", "SING TO THE DOOR — no enemy here, only the song")) if not battle_over else String(current_node.get("sing_banner", "THE DOOR OPENS"))
	elif not battle_over and turn_side == "enemy":
		turn_label.text = "⚔ %s TURN — it casts, then swaps" % _poss(enemy["name"]).to_upper()
		turn_label.add_theme_color_override("font_color", Color("#ff8a70"))
	elif not battle_over:
		turn_label.text = "★ YOUR TURN — cast spells, then swap stones" if not busy else "★ YOUR TURN — your match resolves…"
		turn_label.add_theme_color_override("font_color", Color("#ffe08a"))
	else:
		turn_label.text = "ENCOUNTER OVER"
		turn_label.add_theme_color_override("font_color", Color("#d8cbb0"))
	_apply_turn_glow()
	if mode == "sing":
		var sparts: Array = []
		var pkeys: Array = sing_need.keys()
		pkeys.sort()
		for t in pkeys:
			sparts.append("%s %d/%d" % [CNAME[t], mini(sing_got.get(t, 0), sing_need[t]), sing_need[t]])
		pools_label.text = String(current_node.get("sing_bar", "The door's song")) + " — " + " · ".join(sparts)
	else:
		var pool_parts: Array = []
		for ah in _active_heroes():
			pool_parts.append("%s %d" % [CNAME[ah["colour"]], mana[ah["colour"]]])
		pools_label.text = "Party mana — " + " · ".join(pool_parts) + (("   Ward %d" % ward) if ward > 0 else "")

# ---------------- Player actions ----------------

func _on_board_input(event: InputEvent) -> void:
	if busy or battle_over or dlg_root.visible or map_root.visible or finale_root.visible or pick_root.visible:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			drag_from = -1
			return
		var cx := int(event.position.x) / PITCH
		var cy := int(event.position.y) / PITCH
		if cx < 0 or cx > 7 or cy < 0 or cy > 7:
			return
		_on_cell(cy * 8 + cx)
		# Pressing selects the stone; sliding off it toward a neighbour swaps
		# (v4.19 — swipe on phones and tablets, drag with a mouse).
		drag_from = cy * 8 + cx if selected == cy * 8 + cx else -1
		drag_start = event.position
	elif event is InputEventMouseMotion and drag_from >= 0:
		var d: Vector2 = event.position - drag_start
		if d.length() < PITCH * 0.4:
			return
		var fx := drag_from % 8
		var fy := drag_from / 8
		if absf(d.x) > absf(d.y):
			fx += 1 if d.x > 0 else -1
		else:
			fy += 1 if d.y > 0 else -1
		var from := drag_from
		drag_from = -1
		if fx < 0 or fx > 7 or fy < 0 or fy > 7 or selected != from:
			return
		_on_cell(fy * 8 + fx)

## v4.23: a small picture of a hero's stone, for beside its name.
func _stone_icon(colour: int, px: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = load("res://art/gems/gem_%s.png" % GEM_FILES[colour])
	r.custom_minimum_size = Vector2(px, px)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

func _on_cell(i: int) -> void:
	if busy or battle_over:
		return
	_play("stone_press" if sfx.has("stone_press") else "click", 1.0)
	hint_cells = []
	if selected == -1:
		selected = i
	elif selected == i:
		selected = -1
	elif _adjacent(selected, i):
		var a := selected
		selected = -1
		_update_highlights()
		_player_swap(a, i)
		return
	else:
		selected = i
	_update_highlights()
	_refresh()

func _adjacent(a: int, b: int) -> bool:
	var ax := a % 8
	var ay := a / 8
	var bx := b % 8
	var by := b / 8
	return absi(ax - bx) + absi(ay - by) == 1

func _swap_grid(a: int, b: int) -> void:
	var tmp = grid[a]
	grid[a] = grid[b]
	grid[b] = tmp
	var n = gem_nodes[a]
	gem_nodes[a] = gem_nodes[b]
	gem_nodes[b] = n

func _animate_swap(a: int, b: int) -> void:
	var na: TextureRect = gem_nodes[a]
	var nb: TextureRect = gem_nodes[b]
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(na, "position", _cell_pos(b) + Vector2(2, 2), 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(nb, "position", _cell_pos(a) + Vector2(2, 2), 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	await tw.finished

func _player_swap(a: int, b: int) -> void:
	busy = true
	_refresh()
	await _animate_swap(a, b)
	_swap_grid(a, b)
	if Board.find_matches(grid)["cells"].is_empty():
		await _animate_swap(a, b)
		_swap_grid(a, b)
		_fx_reject(a, b)
		_play("nomatch")
		_log("No match — the stones slide back.")
		busy = false
		_refresh()
		return
	var extra: bool = await _resolve("player")
	if _check_end():
		busy = false
		_refresh()
		return
	if mode == "sing":
		busy = false
		_refresh()
		return
	if extra and player_bonus:
		# v4.16: one extra turn in a row. A 4+ made on the bonus move
		# still leaves its Relic, but play passes to the enemy.
		extra = false
		_log("Another 4-match — but a bonus move can't earn a second one.")
	player_bonus = extra
	tut_extra = extra
	await _tut_hook("matched")
	if extra:
		_log("Extra turn! The stones are singing.")
		_turn_banner("EXTRA TURN!", Color("#ffe08a"))
		busy = false
		_refresh()
		return
	await _tut_hook("pre_enemy")
	await _enemy_turn()
	busy = false
	if not battle_over:
		_set_turn("player")
	_refresh()
	if not battle_over:
		await _tut_hook("player_again")

func _on_spell(hi: int, si: int) -> void:
	if busy or battle_over:
		return
	var h: Dictionary = heroes[hi]
	var sp: Dictionary = h["spells"][si]
	if h["hp"] <= 0 or mana[h["colour"]] < sp["cost"]:
		return
	mana[h["colour"]] -= sp["cost"]
	_tut_notify("cast")
	_play_spell_sfx(sp)
	_fx_cast_pulse(hi)
	if sp["kind"] in ["dmg", "poison", "sneak", "drain", "daze"]:
		# The spell streaks to the enemy; its impact burst lands with it
		# (the _damage_enemy calls below pass burst=false to avoid doubling).
		_fx_streak(_fx_pos(hero_cards[hi]["panel"]), _fx_pos(epanel), Color(CHEX[h["colour"]]))
		_fx_lunge(hero_cards[hi]["panel"], Vector2(1, -0.05), 24.0) # M4: the caster lunges with the cast
	if sp["kind"] == "convert" or sp["kind"] == "wildify":
		busy = true
		_refresh()
		var candidates: Array = []
		for i in range(Board.CELLS):
			if sp["kind"] == "convert" and grid[i] == Board.EMBER:
				candidates.append(i)
			elif sp["kind"] == "wildify" and grid[i] >= 0 and grid[i] <= 4:
				candidates.append(i)
		candidates.shuffle()
		var n := mini(sp["amount"], candidates.size())
		var tw := create_tween()
		tw.set_parallel(true)
		for k in range(n):
			var cell: int = candidates[k]
			grid[cell] = h["colour"] if sp["kind"] == "convert" else Board.WILD
			var node: TextureRect = gem_nodes[cell]
			tw.tween_property(node, "scale", Vector2(0.15, 0.15), 0.14)
		await tw.finished
		var tw2 := create_tween()
		tw2.set_parallel(true)
		for k in range(n):
			var cell2: int = candidates[k]
			var node2: TextureRect = gem_nodes[cell2]
			node2.texture = gem_tex[grid[cell2]]
			node2.self_modulate = Color.WHITE if _party_colour(Board.base_of(grid[cell2])) else Color(0.5, 0.48, 0.54)
			_gem_reglow(node2, Board.base_of(grid[cell2]))
			tw2.tween_property(node2, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_burst(cell2, GEM_TINT[grid[cell2]])
		await tw2.finished
		_log("%s casts %s — the board itself shifts." % [h["name"], sp["name"]])
		await _resolve("player")
		busy = false
		_check_end()
		_refresh()
		return
	var horn := 2 if _has_charm("horn") else 0 # v4.18 Hunter's Horn
	var mend := 3 if _has_charm("letter") else 0 # v4.22 Sealed Letter
	match sp["kind"]:
		"dmg":
			_damage_enemy(sp["amount"] + horn, "%s casts %s" % [h["name"], sp["name"]], Color.WHITE, false)
		"poison":
			enemy["poison"] = 3
			_damage_enemy(sp["amount"] + horn, "Bram's Poison Shiv bites in", Color.WHITE, false)
			_float_text(epanel, Vector2(122, 168), "POISONED!", Color("#c39aff"), 19)
		"sneak":
			var amt: int = (sp["amount"] * 2 if enemy["poison"] > 0 else sp["amount"]) + horn
			_damage_enemy(amt, "Bram's Sneak Attack" + (" — the poison did its work!" if enemy["poison"] > 0 else ""), Color.WHITE, false)
		"drain":
			for f in enemy.get("def", {}).get("feeds", []):
				enemy_mana[f] = maxi(0, enemy_mana[f] - 2)
			_damage_enemy(sp["amount"] + horn, "Thal's vines snare and drain", Color.WHITE, false)
		"shield":
			ward += sp["amount"]
			for hh in _active_heroes():
				_fx_ring(_fx_pos(hero_cards[heroes.find(hh)]["panel"]), Color("#ffd94d"))
			_log("Serra raises Shield Wall — Ward %d." % ward)
		"daze":
			enemy["dazed"] = true
			_damage_enemy(sp["amount"] + horn, "Serra's Shield Bash rings the helm", Color.WHITE, false)
			_float_text(epanel, Vector2(138, 168), "DAZED!", Color("#ffd94d"), 19)
		"bless":
			var bt: Dictionary = _weakest_hero()
			if not bt.is_empty():
				bt["hp"] = mini(bt["max"], bt["hp"] + sp["amount"] + mend)
				_float_text(hero_cards[heroes.find(bt)]["panel"], Vector2(250, 4), "+%d" % (sp["amount"] + mend), Color("#7dd87d"), 17)
				_fx_heal(hero_cards[heroes.find(bt)]["panel"], Color("#ffd94d"))
			ward += 5
			_log("Pell's Blessing settles on %s (+%d HP, +5 Ward)." % [bt.get("name", "the party"), sp["amount"] + mend])
		"heal_lowest":
			var target: Dictionary = _weakest_hero()
			target["hp"] = mini(target["max"], target["hp"] + sp["amount"] + mend)
			_float_text(hero_cards[heroes.find(target)]["panel"], Vector2(250, 4), "+%d" % (sp["amount"] + mend), Color("#7dd87d"), 17)
			_fx_heal(hero_cards[heroes.find(target)]["panel"])
			_log("Pell heals %s for %d." % [target["name"], sp["amount"] + mend])
		"heal_all":
			for hh in _active_heroes():
				if hh["hp"] > 0:
					hh["hp"] = mini(hh["max"], hh["hp"] + sp["amount"] + mend)
					_fx_heal(hero_cards[heroes.find(hh)]["panel"])
			_log("Wild Growth washes over the party (+%d each)." % (sp["amount"] + mend))
		"shuffle":
			_log("Bram's Smoke Bomb — when the smoke clears, the stones have rearranged themselves.")
			busy = true
			var tws := create_tween()
			tws.set_parallel(true)
			for node in gem_nodes:
				if node != null:
					tws.tween_property(node, "modulate:a", 0.0, 0.22)
			await tws.finished
			grid = Board.new_board(rng)
			_rebuild_gems()
			await _drop_in_board()
			busy = false
	_check_end()
	_refresh()

func _weakest_hero() -> Dictionary:
	var best: Dictionary = {}
	for h in _active_heroes():
		if h["hp"] > 0 and (best.is_empty() or h["hp"] * best["max"] < best["hp"] * h["max"]):
			best = h
	return best

func _damage_enemy(amount: int, why: String, fx_colour := Color("#ffb37a"), burst := true) -> void:
	if mode == "sing":
		return # there is no enemy at the Sealed Door — nothing to wound
	enemy["hp"] = maxi(0, enemy["hp"] - amount)
	_flash_enemy()
	if burst:
		_fx_impact(_fx_pos(epanel), fx_colour)
	_float_text(epanel, Vector2(150, 210), "-%d" % amount, Color("#ff9a7a"), 22)
	_log("%s — %d damage to %s." % [why, amount, enemy["name"]])

func _damage_party(amount: int, why: String) -> void:
	_fx_lunge(epanel, Vector2(-1, 0.04), 22.0) # M4: the enemy lunges as it strikes
	_enemy_anim_attack() # v4.2: and its painting plays its attack clip
	var remaining := amount
	if ward > 0:
		var absorbed := mini(ward, remaining)
		ward -= absorbed
		remaining -= absorbed
		if remaining == 0:
			_play("ward_block")
			_log("%s — Ward absorbs it all." % why)
			var fh := _first_alive_card()
			if fh >= 0:
				_float_text(hero_cards[fh]["panel"], Vector2(140, 4), "WARD!", Color("#ffd94d"), 18)
			return
	var alive: Array = _active_heroes().filter(func(h): return h["hp"] > 0)
	if alive.is_empty():
		return
	var target: Dictionary
	if _in_party(0) and heroes[0]["hp"] > 0 and rng.randf() < 0.55:
		target = heroes[0]
	else:
		target = alive[rng.randi_range(0, alive.size() - 1)]
	target["hp"] = maxi(0, target["hp"] - remaining)
	_play("hurt")
	var ti: int = heroes.find(target)
	_flash_hero(ti)
	_fx_orb(_fx_pos(epanel), _fx_pos(hero_cards[ti]["panel"]), Color("#ff8a5c"))
	_fx_impact(_fx_pos(hero_cards[ti]["panel"]), Color("#ff8a5c"), 0.18)
	_float_text(hero_cards[ti]["panel"], Vector2(250, 4), "-%d" % remaining, Color("#ff9a7a"), 17)
	if target["hp"] == 0:
		_float_text(hero_cards[ti]["panel"], Vector2(128, 34), "DOWN!", Color("#ff6a5c"), 22)
	_log("%s — %s takes %d.%s" % [why, target["name"], remaining, " %s is DOWN!" % target["name"] if target["hp"] == 0 else ""])

# ---------------- Gravity + resolution (animated) ----------------

## Computes the post-gravity grid plus per-gem movement for animation.
## Returns {grid, moves: [{from (old idx or -1 for a fresh gem), to, spawn_row}]}
func _compute_gravity() -> Dictionary:
	var new_grid: Array = []
	new_grid.resize(Board.CELLS)
	var moves: Array = []
	for x in range(8):
		var stack: Array = [] # old indices, bottom-first
		for y in range(7, -1, -1):
			var i := y * 8 + x
			if grid[i] != Board.EMPTY:
				stack.append(i)
		var write_y := 7
		for old_i in stack:
			var to := write_y * 8 + x
			new_grid[to] = grid[old_i]
			moves.append({"from": old_i, "to": to, "spawn_row": 0})
			write_y -= 1
		var fresh := write_y + 1 # number of new gems in this column
		for k in range(fresh):
			var to2 := write_y * 8 + x
			new_grid[to2] = Board.rand_type(rng)
			moves.append({"from": -1, "to": to2, "spawn_row": write_y - fresh})
			write_y -= 1
	return {"grid": new_grid, "moves": moves}

func _animate_gravity() -> void:
	var result := _compute_gravity()
	var new_nodes: Array = []
	new_nodes.resize(Board.CELLS)
	var tw := create_tween()
	tw.set_parallel(true)
	var max_dur := 0.0
	for mv in result["moves"]:
		var to: int = mv["to"]
		var node: TextureRect
		if mv["from"] >= 0:
			node = gem_nodes[mv["from"]]
		else:
			node = _make_gem(result["grid"][to])
			node.position = Vector2((to % 8) * PITCH + 2, mv["spawn_row"] * PITCH + 2)
			board_root.add_child(node)
		new_nodes[to] = node
		var dist := absf((to / 8) - (mv["from"] / 8)) if mv["from"] >= 0 else absf(float(to / 8 - mv["spawn_row"]))
		var dur: float = clampf(0.12 + 0.05 * dist, 0.12, 0.5)
		max_dur = maxf(max_dur, dur)
		var moved: bool = mv["from"] < 0 or mv["from"] != to
		var lag := 0.012 * float(to % 8) if (_fx_on() and moved) else 0.0
		tw.tween_property(node, "position", _cell_pos(to) + Vector2(2, 2), dur).set_delay(lag).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if mv["from"] < 0 and _fx_on():
			# v4.1: fresh stones fade in as they enter, rather than
			# appearing over the UI above the board.
			# The fall eases in (quadratic), so the stone crosses the
			# board's top edge at dur * sqrt(rows above / rows fallen).
			node.modulate.a = 0.0
			var above := float(-mv["spawn_row"]) - 0.6
			var fallen := float(to / 8 - mv["spawn_row"])
			var t_edge := dur * sqrt(clampf(above / fallen, 0.0, 1.0))
			tw.tween_property(node, "modulate:a", 1.0, 0.07).set_delay(lag + maxf(t_edge - 0.02, 0.0))
		if moved and _fx_on() and not Board.is_relic(result["grid"][to]):
			_queue_squash(tw, node, lag + dur)
			max_dur = maxf(max_dur, lag + dur + 0.18)
	grid = result["grid"]
	gem_nodes = new_nodes
	if max_dur > 0.0:
		await tw.finished

## Resolves all matches/cascades for `actor`. Returns true on a first-wave 4+.
## v4.10 (Craig: "Why would the Druid pick the leaf gem if it is going
## to power the wolves?"): it doesn't — only the enemy's OWN matches
## charge it. Every stone of its colours YOU take is one it can't have.
## Tallied per move and said out loud, so the race reads.
var denied_move := {}

func _report_denied() -> void:
	tut_last_denied = denied_move.duplicate()
	if denied_move.is_empty() or battle_over:
		denied_move = {}
		return
	var bits: Array = []
	var cols: Array = denied_move.keys()
	cols.sort()
	for c in cols:
		bits.append("%d %s" % [denied_move[c], CNAME[c]])
	var who: Array = []
	for c2 in cols:
		var hi := _hero_for_colour(c2)
		if hi >= 0 and not who.has(heroes[hi]["name"]):
			who.append(heroes[hi]["name"])
	var to_whom := (" — it charges %s instead" % " & ".join(who)) if not who.is_empty() else ""
	_log("Starved: %s kept from the %s%s." % [" + ".join(bits), enemy["name"], to_whom])
	_float_text(epanel, Vector2(96, 236), "Starved −%s" % " −".join(bits), Color("#9fe39a"), 16)
	denied_move = {}

func _resolve(actor: String) -> bool:
	if actor == "player":
		denied_move = {}
		tut_last_gain = {}
	var extra := false
	var first := true
	var wave := 0
	while true:
		var m := Board.find_matches(grid)
		if m["cells"].is_empty():
			break
		wave += 1
		# M4 callouts: cascades shout their multiplier; a first-wave
		# 5-match gets its own headline. Garnish only — no logic reads these.
		if wave >= 2:
			_fx_callout("COMBO ×%d" % wave, Color("#ffd94d") if actor == "player" else Color("#ff9a7a"), 34)
		elif wave == 1:
			for g0 in m["groups"]:
				if g0["size"] >= 5:
					_fx_callout("HUGE MATCH!", Color("#ffd94d") if actor == "player" else Color("#ff9a7a"), 34)
					break
		if first:
			for g in m["groups"]:
				if g["size"] >= 4:
					extra = true
			first = false
		if m["shatter"] > 0:
			_play("shatter")
		else:
			_play("match", 1.0 + 0.07 * float(wave - 1))
		# Relics (v0.5): a group of 4+ leaves a Relic behind on one of its
		# stones instead of popping it; a relic caught in a match fires.
		var seeds := {}
		for g in m["groups"]:
			if g["size"] >= 4 and _party_colour(g["type"]):
				var cands: Array = []
				for cell in g["cells"]:
					if not Board.is_relic(grid[cell]) and not seeds.has(cell):
						cands.append(cell)
				if not cands.is_empty():
					seeds[cands[cands.size() / 2]] = {"type": g["type"], "blazing": g["size"] >= 5}
		var triggers: Array = []
		for c in m["cells"]:
			if Board.is_relic(grid[c]):
				triggers.append({"cell": c, "base": Board.base_of(grid[c]), "blazing": Board.is_blazing(grid[c])})
		var pop_cells: Array = []
		for c in m["cells"]:
			if not seeds.has(c):
				pop_cells.append(c)
		# Gentle swell + a soft translucent halo — no hard strobe
		# (Craig's v0.3 note: the 1.9x white flash was overwhelming).
		var tw := create_tween()
		tw.set_parallel(true)
		for c in m["cells"]:
			var node: TextureRect = gem_nodes[c]
			if node != null:
				tw.tween_property(node, "scale", Vector2(1.14, 1.14), 0.15)
				tw.tween_property(node, "modulate", Color(1.26, 1.26, 1.26, 0.88), 0.15)
				_glow(c, GEM_TINT[Board.base_of(grid[c])])
		await tw.finished
		# v4.1 board juice: big moments freeze a beat, beam and shake.
		var biggest := 0
		for gb in m["groups"]:
			biggest = maxi(biggest, gb["size"])
			if gb["size"] >= 4:
				_fx_line_beam(gb["cells"], GEM_TINT[gb["type"]])
		if biggest >= 5 or wave >= 3:
			await _hit_stop(0.1)
		if biggest >= 5:
			_board_shake(7.0, 0.26)
		elif wave >= 3 or m["shatter"] >= 4:
			_board_shake(4.5, 0.2)
		elif m["shatter"] > 0 or biggest >= 4:
			_board_shake(2.5, 0.14)
		# Bursts + floating gains per group.
		var lunged := {}
		for g in m["groups"]:
			var centre: int = g["cells"][g["cells"].size() / 2]
			_burst(centre, GEM_TINT[g["type"]])
			# M4: the hero a colour feeds lunges with their match, and
			# the matched light runs from the board up to their card.
			# The enemy gets the mirror flow to its own panel.
			if g["type"] >= 0 and g["type"] <= 4:
				if actor == "player":
					var mhi := _hero_for_colour(g["type"])
					if mhi >= 0:
						if not lunged.has(mhi):
							lunged[mhi] = true
							_fx_lunge(hero_cards[mhi]["panel"], Vector2(1, -0.05), 22.0)
						_fx_orb(_board_fx_pos(centre), _fx_pos(hero_cards[mhi]["panel"]), GEM_TINT[g["type"]], 0.03, 20.0)
				else:
					if not lunged.has(-1):
						lunged[-1] = true
						_fx_lunge(epanel, Vector2(-1, 0.04), 16.0)
					_fx_orb(_board_fx_pos(centre), _fx_pos(epanel), GEM_TINT[g["type"]], 0.03, 20.0)
			if actor == "player":
				if g["type"] == Board.SHATTER:
					pass # damage float appears over the Armour via _damage_enemy
				else:
					_float_text(board_root, _cell_pos(centre) + Vector2(6, 10), "+%d %s" % [g["size"], CNAME[g["type"]]], GEM_TINT[g["type"]], 16)
		# Apply gains.
		var ended := false
		if actor == "player":
			for t in m["mana"].keys():
				if m["mana"][t] > 0:
					mana[t] += m["mana"][t]
					tut_last_gain[t] = int(tut_last_gain.get(t, 0)) + int(m["mana"][t])
					if mode != "sing" and not enemy_artwork:
						for ab in enemy.get("def", {}).get("abilities", []):
							if int(ab["colour"]) == int(t):
								denied_move[t] = int(denied_move.get(t, 0)) + int(m["mana"][t])
								break
			if lantern_on:
				var dawn_groups := 0
				for g in m["groups"]:
					if g["type"] == Board.DAWN:
						dawn_groups += 1
				if dawn_groups > 0:
					mana[Board.DAWN] += dawn_groups
			if mode == "sing":
				# Sing to the Door: matched colours feed the song itself.
				# Shatter is noise — it earns nothing here.
				for t in m["mana"].keys():
					if m["mana"][t] > 0:
						sing_got[t] = sing_got.get(t, 0) + m["mana"][t]
				ended = _sing_done()
			elif m["shatter"] > 0:
				var dmg := 0
				for g in m["groups"]:
					if g["type"] == Board.SHATTER:
						dmg += g["size"] * 2 + (2 if g["size"] >= 4 else 0) + (g["size"] if _has_charm("whetstone") else 0)
				var doom := false
				for tr in triggers:
					if tr["base"] == Board.SHATTER:
						doom = true
				if doom:
					dmg *= 2
				_damage_enemy(dmg, "Shatter match — the DOOMSHARD doubles it!" if doom else "Shatter match", Color("#c9cfdd"))
				ended = enemy["hp"] <= 0
		else:
			for t in m["mana"].keys():
				if m["mana"][t] > 0:
					enemy_mana[t] = enemy_mana.get(t, 0) + m["mana"][t]
			_announce_enemy_gain(m["mana"])
			if m["shatter"] > 0:
				var dmg2 := 0
				for g in m["groups"]:
					if g["type"] == Board.SHATTER:
						dmg2 += g["size"] * 2
				_damage_party(dmg2, "%s's Shatter match" % enemy["name"])
				ended = _party_wiped()
		# Relics caught in the match discharge now.
		if actor == "player":
			if mode == "sing":
				for tr in triggers:
					if tr["base"] != Board.SHATTER:
						sing_got[tr["base"]] = sing_got.get(tr["base"], 0) + 4
						_log("The %s relic's note joins the song (+4 %s)." % [CNAME[tr["base"]], CNAME[tr["base"]]])
						ended = _sing_done()
			else:
				for tr in triggers:
					if tr["base"] != Board.SHATTER:
						_fire_relic(tr["base"], tr["blazing"])
						if enemy["hp"] <= 0:
							ended = true
		else:
			for tr in triggers:
				_burst(tr["cell"], Color(0.6, 0.6, 0.65))
				_float_text(board_root, _cell_pos(tr["cell"]) + Vector2(2, 8), "fizzled…", Color("#9aa1a9"), 14)
				_log("%s's match reaches your %s relic — it gutters out, spent." % [enemy["name"], CNAME[tr["base"]]])
		_refresh()
		# Pop (seed stones stay — they are becoming relics).
		await _animate_pops(m["groups"], pop_cells)
		for c in pop_cells:
			if gem_nodes[c] != null:
				gem_nodes[c].queue_free()
				gem_nodes[c] = null
			grid[c] = Board.EMPTY
		for sc in seeds.keys():
			var info: Dictionary = seeds[sc]
			grid[sc] = info["type"] + (20 if info["blazing"] else 10)
			var snode: TextureRect = gem_nodes[sc]
			if snode != null:
				snode.modulate = Color.WHITE
				_morph_to_relic(snode, info["type"], info["blazing"])
			_burst(sc, Color("#ffd94d"))
			_float_text(board_root, _cell_pos(sc) + Vector2(0, 6), "RELIC!", Color("#ffd94d"), 15)
			_play("relic", 1.3)
			_log("The %s match leaves a %sRelic — match it again to unleash it." % [CNAME[info["type"]], "BLAZING " if info["blazing"] else ""])
		if ended:
			return extra
		await _animate_gravity()
		_refresh()
	if Board.legal_moves(grid).is_empty() and not battle_over:
		_log("No moves remain — the stones shift and reshuffle.")
		var tws := create_tween()
		tws.set_parallel(true)
		for node in gem_nodes:
			if node != null:
				tws.tween_property(node, "modulate:a", 0.0, 0.2)
		await tws.finished
		grid = Board.new_board(rng)
		_rebuild_gems()
		await _drop_in_board()
	if actor == "player":
		_report_denied()
	return extra

## A player-matched relic unleashes its companion's signature spell.
func _fire_relic(base: int, blazing: bool) -> void:
	var mult := 1.5 if blazing else 1.0
	if _has_charm("polish"):
		mult *= 1.5
	_play("relic_fire" if sfx.has("relic_fire") else "relic", 0.85 if blazing else 1.0)
	# M4: a striking relic lunges its owner's card, like a cast.
	if base in [Board.EMBER, Board.RUNE, Board.SHADOW]:
		var owner := _hero_for_colour(base)
		if owner >= 0:
			_fx_lunge(hero_cards[owner]["panel"], Vector2(1, -0.05), 22.0)
	match base:
		Board.EMBER:
			_damage_enemy(int(round(16.0 * mult)), "Serra's Ember Relic breaks — COLOSSAL BLOW", GEM_TINT[Board.EMBER])
		Board.LEAF:
			var amt := int(round(8.0 * mult))
			for hh in _active_heroes():
				if hh["hp"] > 0:
					hh["hp"] = mini(hh["max"], hh["hp"] + amt)
					_fx_heal(hero_cards[heroes.find(hh)]["panel"], GEM_TINT[Board.LEAF])
			_play("heal")
			_log("Thal's Leaf Relic blooms — Verdant Renewal (+%d HP to all)." % amt)
		Board.RUNE:
			_damage_enemy(int(round(12.0 * mult)), "Edwin's Rune Relic — RUNE DETONATION", GEM_TINT[Board.RUNE])
		Board.DAWN:
			var target: Dictionary = _weakest_hero()
			var hamt := int(round(18.0 * mult))
			if not target.is_empty():
				target["hp"] = mini(target["max"], target["hp"] + hamt)
				_float_text(hero_cards[heroes.find(target)]["panel"], Vector2(250, 4), "+%d" % hamt, Color("#7dd87d"), 17)
				_fx_heal(hero_cards[heroes.find(target)]["panel"], Color("#ffd94d"))
			ward += int(round(8.0 * mult))
			_play("heal")
			_log("Pell's Dawn Relic flares — DAWN MIRACLE (%s +%d HP, Ward up)." % [target.get("name", "the party"), hamt])
		Board.SHADOW:
			enemy["poison"] = 3
			_damage_enemy(int(round(12.0 * mult)), "Bram's Shadow Relic strikes — ASSASSINATE", GEM_TINT[Board.SHADOW])
			_float_text(epanel, Vector2(122, 168), "POISONED!", Color("#c39aff"), 19)

func _party_wiped() -> bool:
	for h in _active_heroes():
		if h["hp"] > 0:
			return false
	return true

# ---------------- Enemy ----------------

func _enemy_turn() -> void:
	await _set_turn("enemy")
	# v4.5 difficulty pass: SURGE — some foes draw mana from the deep
	# itself every turn (shown as +N/turn on their mana line), so a
	# perfectly starved board still has a clock on it.
	var surge: Dictionary = _surge_of()
	if not battle_over and not surge.is_empty():
		var before := enemy_mana.duplicate()
		for f in surge:
			enemy_mana[f] = enemy_mana.get(f, 0) + int(surge[f])
		# v4.6: say so when the surge is what readies an attack.
		for ab in enemy["def"].get("abilities", []):
			var c := int(ab["colour"])
			if surge.has(c) and int(before.get(c, 0)) < int(ab["cost"]) and int(enemy_mana.get(c, 0)) >= int(ab["cost"]):
				_log("%s surges (+%d %s) — %s READY." % [enemy["name"], int(surge[c]), CNAME[c], ab["name"]])
				_float_text(epanel, Vector2(130, 236), "⟳ +%d %s" % [int(surge[c]), CNAME[c]], GEM_TINT[c], 17)
	var chained := 0
	while chained < 2 and not battle_over: # v4.16: one extra move at most (was 2)
		chained += 1
		if enemy["poison"] > 0:
			enemy["poison"] -= 1
			_damage_enemy(3, "Poison")
			_refresh()
			if _check_end():
				return
		var was_dazed: bool = enemy["dazed"]
		if was_dazed:
			enemy["dazed"] = false
			_log("%s reels, dazed — it casts nothing." % enemy["name"])
			_float_text(epanel, Vector2(138, 168), "DAZED!", Color("#ffd94d"), 19)
			_refresh()
		var casted := not was_dazed
		# v4.5: at most "casts" abilities per move (default 1). Before, a
		# foe could dump every stockpiled cast in one turn — the swingiest
		# thing in the game, and what wiped fragile trios.
		var cast_cap := int(enemy["def"].get("casts", 1))
		var casts := 0
		while casted and not battle_over and casts < cast_cap:
			casted = false
			casts += 1
			var abilities: Array = enemy["def"].get("abilities", [])
			# Heals first (the Armour's Mend rule), then attacks, best first.
			for ab in abilities:
				if ab["kind"] == "heal" and enemy_mana[ab["colour"]] >= ab["cost"] and enemy["hp"] <= enemy["max"] - int(ab.get("min_missing", 1)):
					enemy_mana[ab["colour"]] -= ab["cost"]
					enemy["hp"] = mini(enemy["max"], enemy["hp"] + ab["amount"])
					_fx_heal(epanel, Color("#6ab0ff"))
					_float_text(epanel, Vector2(150, 210), "+%d" % ab["amount"], Color("#7dd87d"), 20)
					_play_foe_sfx(ab, "heal")
					_log("%s (+%d HP)." % [ab["verb"], ab["amount"]])
					casted = true
					break
			if not casted:
				for ab in abilities:
					if ab["kind"] == "dmg" and enemy_mana[ab["colour"]] >= ab["cost"]:
						enemy_mana[ab["colour"]] -= ab["cost"]
						_play_foe_sfx(ab, "slam" if ab["name"] == "Slam" else "")
						_damage_party(ab["amount"], ab["verb"])
						casted = true
						if _check_end():
							return
						if _has_charm("thorn"):
							_damage_enemy(3, "The Thorn Locket bites back", Color("#ff8a8a"))
							if _check_end():
								return
						break
			_refresh()
		var moves := Board.legal_moves(grid)
		if moves.is_empty():
			return
		var weights: Dictionary = enemy["def"].get("weights", {})
		var best: Vector2i = moves[0]
		var best_score := -999.0
		for mv in moves:
			var s := Board.score_swap(grid, mv.x, mv.y, weights, 1.5) + rng.randf() * 1.5
			if s > best_score:
				best_score = s
				best = mv
		await _telegraph_enemy_swap(best.x, best.y)
		await _animate_swap(best.x, best.y)
		_swap_grid(best.x, best.y)
		var extra: bool = await _resolve("enemy")
		if _check_end():
			return
		if not extra:
			break
		_log("%s moves again — a 4-match!" % enemy["name"])
		_turn_banner("%s GOES AGAIN" % enemy["name"].to_upper(), Color("#ff8a70"))
		await get_tree().create_timer(0.7).timeout

func _on_hint() -> void:
	if busy or battle_over:
		return
	var moves := Board.legal_moves(grid)
	if moves.is_empty():
		return
	var weights := {0: 1.0, 1: 1.0, 2: 1.0, 3: 1.0, 4: 1.0}
	var best: Vector2i = moves[0]
	var best_score := -999.0
	for mv in moves:
		var s := Board.score_swap(grid, mv.x, mv.y, weights, 1.6)
		if s > best_score:
			best_score = s
			best = mv
	hint_cells = [best.x, best.y]
	selected = -1
	_log("Hint: try the two stones ringed in green.")
	_refresh()

func _check_end() -> bool:
	if mode == "sing":
		if _sing_done() and not battle_over:
			battle_over = true
			last_won = true
			_play("victory")
			banner_label.text = String(current_node.get("sing_banner", "THE DOOR OPENS"))
			banner_label.visible = true
			flow_btn.text = "Behold →"
			flow_btn.visible = true
			_log(String(current_node.get("sing_winlog", "Stone grinds on stone. A seam of light becomes a doorway.")))
			_refresh()
			return true
		return false
	if enemy["hp"] <= 0:
		if wave_idx + 1 < wave_keys.size():
			# Wave fights (the Cave): the next foe arrives on the same board.
			wave_idx += 1
			_set_enemy(wave_keys[wave_idx])
			banner_label.text = "WAVE %d — %s" % [wave_idx + 1, enemy["name"].to_upper()]
			banner_label.visible = true
			_log("Down — but the dark isn't done. Wave %d: %s!" % [wave_idx + 1, enemy["name"]])
			get_tree().create_timer(1.5).timeout.connect(func() -> void:
				if not battle_over:
					banner_label.visible = false)
			_refresh()
			return false
		battle_over = true
		last_won = true
		_play("victory")
		banner_label.text = "%s — CLEARED!" % current_node.get("title", "BATTLE").to_upper()
		banner_label.visible = true
		flow_btn.text = "Continue →"
		flow_btn.visible = true
		_enemy_to_artwork()
		_log("The way onward is open.")
		_refresh()
		return true
	if _party_wiped():
		battle_over = true
		last_won = false
		_play("defeat")
		banner_label.text = "THE PARTY FALLS BACK"
		banner_label.visible = true
		flow_btn.text = "Retreat to Everwood"
		flow_btn.visible = true
		_enemy_to_artwork()
		_log("Pell's last prayer is a stretcher, not a spell. Everwood will patch them up — the road will still be there.")
		_refresh()
		return true
	return false

# ---------------- Auto-sim (balance smoke test) ----------------

var sim_bot := "expert" # "player": a random swap 20% of the time; "casual": 40%

func _sim_battle() -> void:
	await get_tree().create_timer(0.5).timeout
	var turns := 0
	while not battle_over and turns < 300:
		turns += 1
		var casted := true
		while casted and not battle_over:
			casted = false
			for hi in party_idx:
				var h: Dictionary = heroes[hi]
				if h["hp"] <= 0:
					continue
				for si in range(h["spells"].size()):
					var sp: Dictionary = h["spells"][si]
					if mana[h["colour"]] < sp["cost"]:
						continue
					if sp["kind"] in ["convert", "wildify", "shuffle"]:
						continue
					if sp["kind"] in ["heal_lowest", "heal_all", "bless"] and _weakest_hero().get("hp", 0) >= _weakest_hero().get("max", 1):
						continue
					_on_spell(hi, si)
					casted = true
		if battle_over:
			break
		var moves := Board.legal_moves(grid)
		if moves.is_empty():
			break
		var weights := {0: 1.0, 1: 1.0, 2: 1.0, 3: 1.0, 4: 1.0}
		var best: Vector2i = moves[0]
		var best_score := -999.0
		for mv in moves:
			var s := Board.score_swap(grid, mv.x, mv.y, weights, 1.6)
			if s > best_score:
				best_score = s
				best = mv
		var slop: float = {"casual": 0.4, "player": 0.2}.get(sim_bot, 0.0)
		if rng.randf() < slop:
			best = moves[rng.randi_range(0, moves.size() - 1)]
		await _player_swap(best.x, best.y)
		if turns % 5 == 0:
			print("SIM turn %d — enemy HP %d" % [turns, enemy["hp"]])
	var party_hp := 0
	for h in _active_heroes():
		party_hp += h["hp"]
	var party_max := 0
	var downs := 0
	for h in _active_heroes():
		party_max += h["max"]
		if h["hp"] <= 0:
			downs += 1
	print("SIMSTAT %s %s %d %d %d %d %d" % [current_node.get("id", "?"), sim_bot, 1 if enemy["hp"] <= 0 else 0, turns, party_hp, party_max, downs])
	print("SIM RESULT: %s after %d player turns — enemy HP %d, party HP total %d, ward %d" % ["WIN" if enemy["hp"] <= 0 else "LOSE", turns, enemy["hp"], party_hp, ward])
	get_tree().quit()

# ---------------- Chapter 1 flow (M1) ----------------

func _build_chapter_screens() -> void:
	# --- Node map ---
	map_root = Control.new()
	map_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_root.z_index = 90
	map_root.visible = false
	add_child(map_root)
	_build_painted_map()
	# --- Dialogue card ---
	dlg_root = Control.new()
	dlg_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	dlg_root.z_index = 150
	dlg_root.visible = false
	add_child(dlg_root)
	var ddim := ColorRect.new()
	ddim.color = Color(0, 0, 0, 0.55)
	ddim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dlg_root.add_child(ddim)
	var dpanel := PanelContainer.new()
	dpanel.position = Vector2(140, 452)
	dpanel.custom_minimum_size = Vector2(1000, 224)
	var dps := _card_box(Color.WHITE, 16)
	dpanel.add_theme_stylebox_override("panel", dps)
	dlg_root.add_child(dpanel)
	var dhb := HBoxContainer.new()
	dhb.add_theme_constant_override("separation", 14)
	dpanel.add_child(dhb)
	dlg_portrait = TextureRect.new()
	dlg_portrait.custom_minimum_size = Vector2(150, 192)
	dlg_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dlg_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	dlg_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dhb.add_child(dlg_portrait)
	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 8)
	dhb.add_child(dvb)
	dlg_name = Label.new()
	dlg_name.add_theme_font_size_override("font_size", 19)
	dlg_name.add_theme_color_override("font_color", Color("#f3d58a"))
	_tfont(dlg_name, false, 3)
	dvb.add_child(dlg_name)
	dlg_text = Label.new()
	dlg_text.add_theme_font_size_override("font_size", 17)
	dlg_text.add_theme_color_override("font_color", Color("#ece4f5"))
	dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dlg_text.custom_minimum_size = Vector2(790, 108)
	dvb.add_child(dlg_text)
	var dcont := Button.new()
	dcont.text = "Continue ▸"
	dcont.add_theme_font_size_override("font_size", 16)
	dcont.custom_minimum_size = Vector2(160, 38)
	_tablet(dcont)
	dcont.pressed.connect(_dlg_advance)
	dvb.add_child(dcont)

	# --- Finale: the city, and Level 2 ---
	finale_root = Control.new()
	finale_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	finale_root.z_index = 160
	finale_root.visible = false
	add_child(finale_root)
	var fbg := TextureRect.new()
	fbg.texture = load("res://art/backdrop.jpg")
	fbg.set_anchors_preset(Control.PRESET_FULL_RECT)
	fbg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fbg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	finale_root.add_child(fbg)
	finale_bg = fbg
	var fdim := ColorRect.new()
	fdim.color = Color(0.04, 0.03, 0.07, 0.35)
	finale_dim = fdim
	fdim.set_anchors_preset(Control.PRESET_FULL_RECT)
	fdim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	finale_root.add_child(fdim)
	var ftitle := Label.new()
	ftitle.text = "CHAPTER 1 COMPLETE"
	ftitle.add_theme_font_size_override("font_size", 38)
	_tfont(ftitle, true, 6)
	ftitle.add_theme_color_override("font_color", Color("#ffd94d"))
	ftitle.position = Vector2(0, 120)
	ftitle.size = Vector2(1280, 48)
	ftitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	finale_root.add_child(ftitle)
	var ftext := Label.new()
	ftext.text = "Below the Sealed Door, a city under the mountain keeps its hundred-year silence — lit, waiting,\nand now expecting you. The party closes the door gently, and walks home under a sky full of stars."
	ftext.add_theme_font_size_override("font_size", 17)
	ftext.add_theme_color_override("font_color", Color("#ece4f5"))
	ftext.position = Vector2(0, 196)
	ftext.size = Vector2(1280, 60)
	ftext.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	finale_root.add_child(ftext)
	var flvl := Label.new()
	flvl.text = "THE PARTY REACHES LEVEL 2"
	flvl.add_theme_font_size_override("font_size", 26)
	flvl.add_theme_color_override("font_color", Color("#7dd87d"))
	flvl.position = Vector2(0, 292)
	flvl.size = Vector2(1280, 36)
	flvl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	finale_root.add_child(flvl)
	var fstat := Label.new()
	fstat.text = "+4 max HP for every companion — the road is already making them hardier."
	fstat.add_theme_font_size_override("font_size", 15)
	fstat.add_theme_color_override("font_color", Color("#cfc4dd"))
	fstat.position = Vector2(0, 334)
	fstat.size = Vector2(1280, 24)
	fstat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	finale_root.add_child(fstat)
	var fbtn := Button.new()
	fbtn.text = "Return to Everwood"
	fbtn.add_theme_font_size_override("font_size", 18)
	fbtn.position = Vector2(490, 404)
	fbtn.custom_minimum_size = Vector2(300, 46)
	_tablet(fbtn)
	fbtn.pressed.connect(_on_finale_done)
	finale_root.add_child(fbtn)
	finale_title = ftitle
	finale_text = ftext
	finale_level = flvl
	finale_btn = fbtn

func _speaker_name(who: String) -> String:
	return {"serra": "Serra — Fighter", "thal": "Thal — Druid", "edwin": "Edwin — Wizard", "pell": "Pell — Cleric", "bram": "Bram — Rogue", "armour": "The Animated Armour", "narr": "Everwood"}.get(who, "Everwood")

func _show_dialogue(lines: Array, on_done: Callable) -> void:
	# Only the chosen three make story comments (Craig, v1.2): a benched
	# companion isn't on the road, so their lines don't play. The narrator
	# and the Armour always speak. A scene that empties out just skips.
	var who_idx := {"serra": 0, "thal": 1, "edwin": 2, "pell": 3, "bram": 4}
	dlg_queue = []
	for line in lines:
		var wi: int = who_idx.get(line["who"], -1)
		if wi < 0 or _in_party(wi):
			dlg_queue.append(line)
	dlg_idx = 0
	dlg_done = on_done
	if dlg_queue.is_empty():
		if on_done.is_valid():
			on_done.call()
		return
	dlg_root.visible = true
	_dlg_render()

func _dlg_render() -> void:
	var line: Dictionary = dlg_queue[dlg_idx]
	var who: String = line["who"]
	dlg_name.text = _speaker_name(who)
	dlg_text.text = line["text"]
	if who == "narr":
		dlg_portrait.texture = load("res://art/backdrop.jpg")
	elif who == "armour":
		dlg_portrait.texture = load("res://art/portraits/portrait_armour.png")
	else:
		dlg_portrait.texture = _head_atlas(who, 150, 192)

func _dlg_advance() -> void:
	_play("click", 1.05)
	dlg_idx += 1
	if dlg_idx >= dlg_queue.size():
		dlg_root.visible = false
		var cb := dlg_done
		dlg_done = Callable()
		if cb.is_valid():
			cb.call()
	else:
		_dlg_render()

func _show_map() -> void:
	_refresh_map()
	map_root.visible = true
	_save_progress()

func _refresh_map() -> void:
	map_title.text = CH_META[chapter]["map_title"]
	map_sub.text = CH_META[chapter]["map_sub"]
	map_bg.texture = load("res://art/ui/map_ch%d.jpg" % chapter)
	_map_card_close()
	var stops: Array = MAP_STOPS[chapter]
	var nodes := _nodes()
	for i in range(map_rows.size()):
		var btn: Button = map_rows[i]
		var plate: Label = map_plates[i]
		var shown := i < nodes.size()
		btn.visible = shown
		plate.visible = shown
		if not shown:
			continue
		var c: Vector2 = stops[i]
		btn.position = c - btn.size / 2
		btn.tooltip_text = nodes[i]["title"]
		plate.text = nodes[i]["title"]
		plate.reset_size()
		plate.position = Vector2(clampf(c.x - plate.size.x / 2, 8, 1272 - plate.size.x), c.y + MAP_R + 6)
		var col := Color("#f6e3b0") if i == node_idx else (Color("#cfe8c4") if i < node_idx else Color("#9a93a6"))
		plate.add_theme_color_override("font_color", col)
	# The party token: it walks one stop along the road after a win.
	if not heroes.is_empty():
		map_token_face.texture = _head_atlas(heroes[0]["portrait"], 56, 56)
	var here := _token_stop()
	var target: Vector2 = stops[here]
	if map_token_tw != null:
		map_token_tw.kill()
	if map_last == Vector2i(chapter, here - 1) and here > 0:
		map_token_pos = stops[here - 1]
		_place_token()
		map_token_tw = create_tween()
		map_token_tw.tween_interval(0.35)
		map_token_tw.tween_method(_walk_token.bind(here - 1), 0.0, 1.0, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		map_token_tw.tween_callback(_play.bind("click", 0.8))
	else:
		map_token_pos = target
		_place_token()
	map_last = Vector2i(chapter, here)
	map_layer.queue_redraw()

func _build_painted_map() -> void:
	map_bg = TextureRect.new()
	map_bg.texture = load("res://art/ui/map_ch1.jpg")
	map_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	map_bg.modulate = Color(0.9, 0.88, 0.92)
	map_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_root.add_child(map_bg)
	# Soft shade top and bottom so the title and notes read on the paint.
	for top in [true, false]:
		var g := Gradient.new()
		g.set_color(0, Color(0.03, 0.02, 0.05, 0.82))
		g.set_color(1, Color(0.03, 0.02, 0.05, 0.0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill_from = Vector2(0, 0) if top else Vector2(0, 1)
		gt.fill_to = Vector2(0, 1) if top else Vector2(0, 0)
		var shade := TextureRect.new()
		shade.texture = gt
		shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shade.stretch_mode = TextureRect.STRETCH_SCALE
		shade.position = Vector2(0, 0 if top else 600)
		shade.size = Vector2(1280, 150 if top else 120)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		map_root.add_child(shade)
	map_layer = Control.new()
	map_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_layer.draw.connect(_draw_map_layer)
	map_root.add_child(map_layer)
	var pulse := create_tween().set_loops()
	pulse.tween_method(_map_tick, 0.0, TAU, 2.4)
	var mtitle := Label.new()
	mtitle.add_theme_font_size_override("font_size", 30)
	mtitle.add_theme_color_override("font_color", Color("#f3d58a"))
	_tfont(mtitle, true)
	mtitle.position = Vector2(0, 22)
	mtitle.size = Vector2(1280, 40)
	mtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_root.add_child(mtitle)
	var msub := Label.new()
	msub.add_theme_font_size_override("font_size", 15)
	msub.add_theme_color_override("font_color", Color("#e2d8ee"))
	msub.add_theme_constant_override("outline_size", 4)
	msub.add_theme_color_override("font_outline_color", Color("#0c0710"))
	msub.position = Vector2(0, 64)
	msub.size = Vector2(1280, 24)
	msub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_root.add_child(msub)
	map_title = mtitle
	map_sub = msub
	# Stops: a medallion (drawn on map_layer) with a click target and a plate.
	for i in range(NODES.size()):
		var btn := Button.new()
		btn.size = Vector2(MAP_R * 2 + 12, MAP_R * 2 + 12)
		btn.flat = true
		for st in ["normal", "hover", "pressed", "disabled", "focus"]:
			btn.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.pressed.connect(_on_stop_pressed.bind(i))
		btn.mouse_entered.connect(map_layer.queue_redraw)
		btn.mouse_exited.connect(map_layer.queue_redraw)
		map_root.add_child(btn)
		map_rows.append(btn)
		var plate := Label.new()
		plate.add_theme_font_size_override("font_size", 14)
		_tfont(plate, false, 0)
		var pb := StyleBoxFlat.new()
		pb.bg_color = Color(0.06, 0.04, 0.07, 0.78)
		pb.border_color = Color(0.78, 0.6, 0.3, 0.7)
		pb.set_border_width_all(1)
		pb.set_corner_radius_all(6)
		pb.content_margin_left = 9
		pb.content_margin_right = 9
		pb.content_margin_top = 2
		pb.content_margin_bottom = 3
		plate.add_theme_stylebox_override("normal", pb)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		map_root.add_child(plate)
		map_plates.append(plate)
	# The party token: the leader's face in a gold ring, pinned above the stop.
	map_token = Control.new()
	map_token.size = Vector2(56, 70)
	map_token.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_root.add_child(map_token)
	var pin := Panel.new()
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color("#d9aa52")
	ps.set_corner_radius_all(3)
	pin.add_theme_stylebox_override("panel", ps)
	pin.position = Vector2(26, 50)
	pin.size = Vector2(4, 18)
	pin.rotation = 0.0
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_token.add_child(pin)
	var disc := Panel.new()
	var ds := StyleBoxFlat.new()
	ds.bg_color = Color("#2a1d14")
	ds.set_corner_radius_all(28)
	ds.set_border_width_all(3)
	ds.border_color = Color("#e8c46a")
	ds.shadow_color = Color(0, 0, 0, 0.6)
	ds.shadow_size = 6
	disc.add_theme_stylebox_override("panel", ds)
	disc.size = Vector2(56, 56)
	disc.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_token.add_child(disc)
	map_token_face = TextureRect.new()
	map_token_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_token_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	map_token_face.position = Vector2(3, 3)
	map_token_face.size = Vector2(50, 50)
	map_token_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc.add_child(map_token_face)
	var ring := Panel.new()
	var rs := StyleBoxFlat.new()
	rs.draw_center = false
	rs.set_corner_radius_all(28)
	rs.set_border_width_all(3)
	rs.border_color = Color("#f3d58a")
	ring.add_theme_stylebox_override("panel", rs)
	ring.size = Vector2(56, 56)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_token.add_child(ring)
	# The stop card: title, what waits there, and "Set out".
	map_card = PanelContainer.new()
	map_card.add_theme_stylebox_override("panel", _card_box(Color.WHITE, 26))
	map_card.custom_minimum_size = Vector2(400, 0)
	map_card.z_index = 5
	map_card.visible = false
	map_root.add_child(map_card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 6)
	map_card.add_child(cv)
	var top_row := HBoxContainer.new()
	cv.add_child(top_row)
	map_card_title = Label.new()
	map_card_title.add_theme_font_size_override("font_size", 21)
	map_card_title.add_theme_color_override("font_color", Color("#f3d58a"))
	_tfont(map_card_title, true, 3)
	map_card_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_card_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	map_card_title.custom_minimum_size = Vector2(300, 0)
	top_row.add_child(map_card_title)
	var close := Button.new()
	close.text = "✕"
	close.flat = true
	close.custom_minimum_size = Vector2(30, 30)
	for st in ["normal", "hover", "pressed", "focus"]:
		close.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	close.add_theme_color_override("font_color", Color("#c9b48a"))
	close.add_theme_color_override("font_hover_color", Color("#fff1c8"))
	close.pressed.connect(_map_card_close)
	top_row.add_child(close)
	map_card_kind = Label.new()
	map_card_kind.add_theme_font_size_override("font_size", 14)
	_tfont(map_card_kind, false, 0)
	cv.add_child(map_card_kind)
	map_card_blurb = Label.new()
	map_card_blurb.add_theme_font_size_override("font_size", 16)
	map_card_blurb.add_theme_color_override("font_color", Color("#eadfca"))
	map_card_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	map_card_blurb.custom_minimum_size = Vector2(348, 0)
	cv.add_child(map_card_blurb)
	map_card_go = Button.new()
	map_card_go.text = "Set out  →"
	map_card_go.custom_minimum_size = Vector2(200, 42)
	map_card_go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	map_card_go.add_theme_font_size_override("font_size", 18)
	_tablet(map_card_go)
	map_card_go.pressed.connect(func() -> void: _on_node_clicked(map_card_idx))
	cv.add_child(map_card_go)
	# No "Change party" button here (v1.1, Craig's call): the party is
	# locked for the whole expedition once it sets out.
	map_note = Label.new()
	map_note.add_theme_font_size_override("font_size", 16)
	map_note.add_theme_color_override("font_color", Color("#ffc58f"))
	map_note.add_theme_constant_override("outline_size", 4)
	map_note.add_theme_color_override("font_outline_color", Color("#0c0710"))
	map_note.position = Vector2(0, 676)
	map_note.size = Vector2(1280, 26)
	map_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_root.add_child(map_note)
	_build_road_ui()

# ---------------- v4.18 charms & road events ----------------

func _has_charm(id: String) -> bool:
	return charms_equipped.has(id)

func _sync_charms() -> void:
	lantern_on = charms_equipped.has("lantern")
	_refresh_charm_panel()
	if satchel_btn != null:
		satchel_btn.text = "Satchel  (%d/%d)" % [charms_equipped.size(), CHARM_SLOTS]

## A new charm joins the satchel; it is worn at once if a slot is free.
func _gain_charm(id: String) -> void:
	if not charms_owned.has(id):
		charms_owned.append(id)
	if charms_equipped.size() < CHARM_SLOTS and not charms_equipped.has(id):
		charms_equipped.append(id)
	_sync_charms()

func _charm_icon(id: String) -> Texture2D:
	var path := "res://art/ui/charms/%s.png" % id
	return load(path) if ResourceLoader.exists(path) else null

func _next_text(d: Dictionary) -> String:
	var parts: Array = []
	if int(d.get("mana", 0)) > 0:
		parts.append("+%d mana for each hero" % int(d["mana"]))
	if int(d.get("ward", 0)) > 0:
		parts.append("%d Ward" % int(d["ward"]))
	if int(d.get("foe_mana", 0)) > 0:
		parts.append("the foe starts with +%d mana" % int(d["foe_mana"]))
	return ", ".join(parts)

func _add_next(d: Dictionary) -> void:
	for k in d:
		next_fight[k] = int(next_fight.get(k, 0)) + int(d[k])

## The foe's Surge after the Muffling Cloth.
func _surge_of() -> Dictionary:
	var out := {}
	var su: Dictionary = enemy.get("def", {}).get("surge", {})
	for f in su:
		var v := int(su[f]) - (1 if _has_charm("muffle") else 0)
		if v > 0:
			out[f] = v
	return out

## Charms and the road's set-up, applied as a fight opens.
func _apply_openers() -> void:
	var notes: Array = []
	if mode == "battle":
		if _has_charm("wardstone"):
			ward += 8
			notes.append("Wardstone: 8 Ward")
		if _has_charm("prism"):
			for ah in _active_heroes():
				mana[ah["colour"]] += 2
			notes.append("Prism Shard: +2 mana each")
		if _has_charm("bell") and enemy.has("dazed"):
			enemy["dazed"] = true
			notes.append("Wayfarer's Bell: the foe is Dazed")
	var road_set: bool = not next_fight.is_empty() and not current_node.get("skirmish", false)
	if road_set:
		var nf := next_fight
		next_fight = {}
		if mode == "sing":
			# The song takes the road's mana as notes already sung.
			for c in sing_need:
				sing_got[c] = int(sing_got.get(c, 0)) + int(nf.get("mana", 0))
			if int(nf.get("mana", 0)) > 0:
				notes.append("from the road: +%d to each note of the song" % int(nf["mana"]))
		else:
			for ah in _active_heroes():
				mana[ah["colour"]] += int(nf.get("mana", 0))
			ward += int(nf.get("ward", 0))
			var fm := int(nf.get("foe_mana", 0))
			if fm > 0 and not enemy.is_empty():
				var abs_list: Array = enemy.get("def", {}).get("abilities", [])
				var first_dmg := -1
				for ab in abs_list:
					if ab["kind"] == "dmg":
						first_dmg = int(ab["colour"])
						break
				if first_dmg >= 0:
					enemy_mana[first_dmg] = int(enemy_mana.get(first_dmg, 0)) + fm
			var t := _next_text(nf)
			if t != "":
				notes.append("from the road: " + t)
	for n in notes:
		_log.call_deferred(n[0].to_upper() + n.substr(1) + ".")

func _build_road_ui() -> void:
	satchel_btn = Button.new()
	satchel_btn.position = Vector2(22, 18)
	satchel_btn.custom_minimum_size = Vector2(196, 42)
	satchel_btn.add_theme_font_size_override("font_size", 17)
	_tablet(satchel_btn)
	satchel_btn.pressed.connect(_open_satchel)
	map_root.add_child(satchel_btn)
	# --- Road event / found-loot card ---
	event_root = Control.new()
	event_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	event_root.z_index = 8
	event_root.visible = false
	map_root.add_child(event_root)
	var scrim := ColorRect.new()
	scrim.color = Color(0.02, 0.01, 0.04, 0.6)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	event_root.add_child(scrim)
	var card := PanelContainer.new()
	card.name = "card"
	card.add_theme_stylebox_override("panel", _card_box(Color.WHITE, 34))
	event_root.add_child(card)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	card.add_child(hb)
	event_icon = TextureRect.new()
	event_icon.custom_minimum_size = Vector2(104, 104)
	event_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	event_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	event_icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	hb.add_child(event_icon)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	hb.add_child(vb)
	event_title = Label.new()
	event_title.add_theme_font_size_override("font_size", 24)
	event_title.add_theme_color_override("font_color", Color("#f3d58a"))
	_tfont(event_title, true, 3)
	vb.add_child(event_title)
	event_body = Label.new()
	event_body.add_theme_font_size_override("font_size", 17)
	event_body.add_theme_color_override("font_color", Color("#eadfca"))
	event_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	event_body.custom_minimum_size = Vector2(500, 0)
	vb.add_child(event_body)
	event_choices = VBoxContainer.new()
	event_choices.add_theme_constant_override("separation", 8)
	vb.add_child(event_choices)
	# --- Satchel ---
	satchel_root = Control.new()
	satchel_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	satchel_root.z_index = 9
	satchel_root.visible = false
	map_root.add_child(satchel_root)
	var scrim2 := ColorRect.new()
	scrim2.color = Color(0.02, 0.01, 0.04, 0.6)
	scrim2.set_anchors_preset(Control.PRESET_FULL_RECT)
	satchel_root.add_child(scrim2)
	var sp := PanelContainer.new()
	sp.name = "card"
	sp.add_theme_stylebox_override("panel", _card_box(Color.WHITE, 30))
	sp.position = Vector2(250, 40)
	sp.custom_minimum_size = Vector2(780, 640)
	satchel_root.add_child(sp)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 8)
	sp.add_child(svb)
	var st := Label.new()
	st.text = "THE SATCHEL"
	st.add_theme_font_size_override("font_size", 26)
	st.add_theme_color_override("font_color", Color("#f3d58a"))
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tfont(st, true, 3)
	svb.add_child(st)
	var ssub := Label.new()
	ssub.text = "Wear up to %d charms. Worn charms work in every fight; the rest wait in the bag." % CHARM_SLOTS
	ssub.add_theme_font_size_override("font_size", 15)
	ssub.add_theme_color_override("font_color", Color("#cfc4dd"))
	ssub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	svb.add_child(ssub)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(720, 460)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	svb.add_child(scroll)
	satchel_list = VBoxContainer.new()
	satchel_list.add_theme_constant_override("separation", 6)
	satchel_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(satchel_list)
	satchel_note = Label.new()
	satchel_note.add_theme_font_size_override("font_size", 15)
	satchel_note.add_theme_color_override("font_color", Color("#ffc58f"))
	satchel_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	svb.add_child(satchel_note)
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(180, 42)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.add_theme_font_size_override("font_size", 17)
	_tablet(close)
	close.pressed.connect(func() -> void:
		satchel_root.visible = false
		_play("click", 0.9))
	svb.add_child(close)
	_sync_charms()

func _open_satchel() -> void:
	if dlg_root.visible or event_root.visible:
		return
	_play("click", 1.05)
	_map_card_close()
	satchel_note.text = ""
	_fill_satchel()
	satchel_root.visible = true

func _fill_satchel() -> void:
	for c in satchel_list.get_children():
		c.queue_free()
	for id in CHARM_ORDER:
		var row := PanelContainer.new()
		var worn: bool = charms_equipped.has(id)
		var owned: bool = charms_owned.has(id)
		var rs := _flat(Color(0.16, 0.1, 0.07, 0.9) if worn else Color(0.07, 0.05, 0.08, 0.75), 8)
		rs.border_color = Color("#e8c46a") if worn else Color(0.5, 0.42, 0.3, 0.5)
		rs.set_border_width_all(2 if worn else 1)
		rs.content_margin_left = 10
		rs.content_margin_right = 12
		rs.content_margin_top = 6
		rs.content_margin_bottom = 6
		row.add_theme_stylebox_override("panel", rs)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 14)
		row.add_child(hb)
		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(56, 56)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = _charm_icon(id)
		if not owned:
			ic.modulate = Color(0, 0, 0, 0.55) # a silhouette: still to find
		hb.add_child(ic)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 0)
		hb.add_child(tv)
		var nm := Label.new()
		nm.text = CHARMS[id]["name"] if owned else "? ? ?"
		nm.add_theme_font_size_override("font_size", 17)
		nm.add_theme_color_override("font_color", Color("#f6e3b0") if owned else Color("#8a8296"))
		_tfont(nm, false, 2)
		tv.add_child(nm)
		var ds := Label.new()
		ds.text = CHARMS[id]["desc"] if owned else "Not found yet. Somewhere on the road…"
		ds.add_theme_font_size_override("font_size", 14)
		ds.add_theme_color_override("font_color", Color("#e6dccb") if owned else Color("#8a8296"))
		tv.add_child(ds)
		if owned:
			var lo := Label.new()
			lo.text = CHARMS[id]["lore"]
			lo.add_theme_font_size_override("font_size", 12)
			lo.add_theme_color_override("font_color", Color("#a99f8e"))
			tv.add_child(lo)
			var b := Button.new()
			b.text = "Worn ✓" if worn else "Wear"
			b.custom_minimum_size = Vector2(120, 38)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.add_theme_font_size_override("font_size", 16)
			_tablet(b)
			b.pressed.connect(_toggle_charm.bind(id))
			hb.add_child(b)
		satchel_list.add_child(row)

func _toggle_charm(id: String) -> void:
	if charms_equipped.has(id):
		charms_equipped.erase(id)
		satchel_note.text = "%s goes back in the bag." % CHARMS[id]["name"]
	elif charms_equipped.size() >= CHARM_SLOTS:
		satchel_note.text = "Two charms at most — take one off first."
		_play("nomatch", 1.0)
		return
	else:
		charms_equipped.append(id)
		satchel_note.text = "%s worn." % CHARMS[id]["name"]
	_play("click", 1.1)
	_sync_charms()
	_fill_satchel()
	_save_progress()
	map_layer.queue_redraw()

func _event_card_show() -> void:
	event_root.visible = true
	var card := event_root.get_node("card") as PanelContainer
	card.reset_size()
	await get_tree().process_frame
	card.reset_size()
	card.position = (DESIGN_SIZE - card.size) * 0.5

func _event_button(text: String, cb: Callable, hint := "") -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(500, 46 if hint == "" else 62)
	b.add_theme_font_size_override("font_size", 16)
	_tablet(b)
	b.pressed.connect(cb)
	if hint == "":
		b.text = text
	else:
		# Title in the plate's lettering, the consequence underneath in
		# plain text (v4.18: all-caps hints wrapped badly).
		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 0)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(vb)
		var t := Label.new()
		t.text = text
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.add_theme_font_size_override("font_size", 16)
		t.add_theme_color_override("font_color", Color("#f6e3b0"))
		_tfont(t, false, 3)
		vb.add_child(t)
		var h := Label.new()
		h.text = hint
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		h.add_theme_font_size_override("font_size", 14)
		h.add_theme_color_override("font_color", Color("#e9d7b4"))
		h.add_theme_constant_override("outline_size", 3)
		h.add_theme_color_override("font_outline_color", Color("#1a0e04"))
		vb.add_child(h)
	event_choices.add_child(b)
	return b

func _clear_event_choices() -> void:
	for c in event_choices.get_children():
		event_choices.remove_child(c)
		c.queue_free()

func _show_event(key: String) -> void:
	var ev: Dictionary = ROAD_EVENTS[key]
	event_key = key
	event_title.text = ev["name"]
	event_body.text = ev["text"]
	event_icon.texture = null
	event_icon.visible = false
	_clear_event_choices()
	var choices: Array = ev["choices"]
	for ci in range(choices.size()):
		var ch: Dictionary = choices[ci]
		var hint: Array = []
		if ch.has("charm"):
			hint.append("gain a charm")
		if ch.has("next"):
			hint.append("next fight: " + _next_text(ch["next"]))
		var hs := "; ".join(hint)
		_event_button(ch["label"], _on_event_choice.bind(ci), hs[0].to_upper() + hs.substr(1))
	_event_card_show()

func _on_event_choice(ci: int) -> void:
	var ev: Dictionary = ROAD_EVENTS[event_key]
	var ch: Dictionary = ev["choices"][ci]
	_play("click", 1.0)
	if not road_done.has(event_key):
		road_done.append(event_key)
	var lines: Array = [ch["result"]]
	if ch.has("charm"):
		var cid: String = ch["charm"]
		_gain_charm(cid)
		event_icon.texture = _charm_icon(cid)
		event_icon.visible = event_icon.texture != null
		lines.append("Found: %s — %s.%s" % [CHARMS[cid]["name"], CHARMS[cid]["desc"], " (Worn.)" if charms_equipped.has(cid) else " (In the Satchel — wear it from the map.)"])
		_play("relic", 1.2)
	if ch.has("next"):
		_add_next(ch["next"])
		lines.append("Next fight: " + _next_text(ch["next"]) + ".")
	event_body.text = "\n\n".join(lines)
	_clear_event_choices()
	_event_button("Continue  →", _close_event)
	_save_progress()
	_event_card_show()

func _close_event() -> void:
	event_root.visible = false
	_play("click", 0.9)
	current_node = _nodes()[node_idx]
	map_note.text = "%s lies ahead." % current_node["title"]
	_show_map()

## A fight's first-win loot, shown over the map.
func _show_found(cid: String) -> void:
	event_title.text = "Found: " + CHARMS[cid]["name"]
	event_body.text = "%s.\n\n%s\n\n%s" % [CHARMS[cid]["desc"], CHARMS[cid]["lore"], "It is worn." if charms_equipped.has(cid) else "It waits in the Satchel — wear it from the map."]
	event_icon.texture = _charm_icon(cid)
	event_icon.visible = event_icon.texture != null
	_clear_event_choices()
	_event_button("Continue  →", func() -> void:
		event_root.visible = false
		_play("click", 0.9)
		_show_map())
	_play("relic", 1.2)
	_event_card_show()

func _refresh_charm_panel() -> void:
	if charm_panel_lbl == null:
		return
	var lines: Array = []
	for id in charms_equipped:
		lines.append("%s — %s" % [CHARMS[id]["name"], CHARMS[id]["short"]])
	if lines.is_empty():
		lines.append("No charms worn. Open the Satchel on the map.")
	charm_panel_lbl.text = "\n".join(lines)

func _event_pending(stop: int) -> Dictionary:
	var k := _skirmish_key(stop)
	if not ROAD_EVENTS.has(k) or road_done.has(k):
		return {}
	return ROAD_EVENTS[k]

## Anything (fight or event) still waiting on the road into `stop`.
func _road_pending(stop: int) -> bool:
	return not _skirmish_pending(stop).is_empty() or not _event_pending(stop).is_empty()

func _skirmish_key(stop: int) -> String:
	return "%d:%d" % [chapter, stop]

## The skirmish still waiting on the road into `stop`, or {}.
func _skirmish_pending(stop: int) -> Dictionary:
	var k := _skirmish_key(stop)
	if not SKIRMISHES.has(k) or road_done.has(k):
		return {}
	return SKIRMISHES[k]

func _skirmish_node(stop: int) -> Dictionary:
	var sk: Dictionary = SKIRMISHES[_skirmish_key(stop)]
	return {"id": "sk%d_%d" % [chapter, stop], "title": sk["name"], "kind": "battle", "waves": [sk["foe"]],
		"skirmish": true, "key": _skirmish_key(stop), "foe_hp": sk["hp"], "foe_name": sk["name"],
		"foe_sub": sk["sub"], "blurb": sk["intro"]}

## Where the party token stands: the stop it's heading for, or the last
## stop it cleared while a skirmish still blocks the road.
func _token_stop() -> int:
	var n := _nodes().size()
	var here := mini(node_idx, n - 1)
	if node_idx < n and node_idx > 0 and _road_pending(node_idx):
		here = node_idx - 1
	return here

func _skirmish_point(stop: int) -> Vector2:
	var path := _road_path(stop - 1)
	return _path_at(path, _path_length(path) * 0.5)

func _map_tick(t: float) -> void:
	map_phase = t
	if map_root != null and map_root.visible:
		map_layer.queue_redraw()

func _walk_token(t: float, seg: int) -> void:
	var path := _road_path(seg)
	map_token_pos = _path_at(path, t * _path_length(path))
	_place_token(sin(t * PI * 8.0) * 4.0)
	map_layer.queue_redraw()

func _place_token(hop := 0.0) -> void:
	map_token.position = map_token_pos + Vector2(-28, -MAP_R - 66 - absf(hop))

## The road, then the medallions, drawn under the click targets.
func _draw_map_layer() -> void:
	if map_root == null or not map_root.visible:
		return
	var stops: Array = MAP_STOPS[chapter]
	var n := mini(_nodes().size(), stops.size())
	var gold := Color("#f0c766")
	for i in range(n - 1):
		var walked := i + 1 <= _token_stop()
		var path := _road_path(i)
		var a: Vector2 = stops[i]
		var b: Vector2 = stops[i + 1]
		var total := _path_length(path)
		var d := 0.0
		while d <= total:
			var p := _path_at(path, d)
			d += 15.0
			if p.distance_to(a) < MAP_R + 7 or p.distance_to(b) < MAP_R + 7:
				continue
			if walked:
				map_layer.draw_circle(p, 4.5, Color(0.1, 0.06, 0.02, 0.7))
				map_layer.draw_circle(p, 3.2, gold)
			else:
				map_layer.draw_circle(p, 3.6, Color(0.05, 0.03, 0.05, 0.55))
				map_layer.draw_circle(p, 2.2, Color(0.92, 0.88, 0.8, 0.55))
	# v4.17: skirmish markers halfway along each road.
	for i in range(1, n):
		var is_event := ROAD_EVENTS.has(_skirmish_key(i))
		if not SKIRMISHES.has(_skirmish_key(i)) and not is_event:
			continue
		var sp := _skirmish_point(i)
		var done := road_done.has(_skirmish_key(i))
		var live := not done and i == node_idx
		var rr := 15.0
		var dia := PackedVector2Array([sp + Vector2(0, -rr - 3), sp + Vector2(rr + 3, 0), sp + Vector2(0, rr + 3), sp + Vector2(-rr - 3, 0)])
		var inner := PackedVector2Array([sp + Vector2(0, -rr), sp + Vector2(rr, 0), sp + Vector2(0, rr), sp + Vector2(-rr, 0)])
		if live:
			var w2 := 0.5 + 0.5 * sin(map_phase * 1.5)
			map_layer.draw_circle(sp, rr + 9 + w2 * 4, Color(1.0, 0.35, 0.2, 0.18))
		map_layer.draw_colored_polygon(dia, Color("#2a1608") if not done else Color("#3b2a14"))
		var live_col := Color("#3d6fb8") if is_event else Color("#b8452c")
		var idle_col := Color("#46506b") if is_event else Color("#6b4a3a")
		map_layer.draw_colored_polygon(inner, live_col if live else (Color("#5d7a48") if done else idle_col))
		if done:
			map_layer.draw_polyline(PackedVector2Array([sp + Vector2(-5, 0), sp + Vector2(-1, 4), sp + Vector2(6, -4)]), Color("#f2ffe8"), 2.5, true)
		elif is_event: # a four-point sparkle: something to find
			var sc := Color("#eaf2ff") if live else Color("#c9cfdc")
			var st := PackedVector2Array()
			for k2 in range(8):
				var rr2 := 8.0 if k2 % 2 == 0 else 2.6
				var ang := -PI / 2 + k2 * PI / 4
				st.append(sp + Vector2(cos(ang), sin(ang)) * rr2)
			map_layer.draw_colored_polygon(st, sc)
		else:
			_draw_stop_icon(sp, "battle", Color("#ffe2c0") if live else Color("#d8c6b4"), 0.62)
	for i in range(n):
		var c: Vector2 = stops[i]
		var hover: bool = (map_rows[i] as Button).is_hovered()
		var r := MAP_R + (2.0 if hover else 0.0)
		map_layer.draw_circle(c + Vector2(0, 3), r + 4, Color(0, 0, 0, 0.5))
		if i == node_idx:
			var w := 0.5 + 0.5 * sin(map_phase)
			for k in range(4):
				map_layer.draw_circle(c, r + 8 + k * 5 + w * 4, Color(1.0, 0.82, 0.4, 0.13 - k * 0.028))
			map_layer.draw_circle(c, r + 3, Color("#7a4f1c"))
			map_layer.draw_circle(c, r, Color("#f3cf72"))
			map_layer.draw_circle(c, r - 4, Color("#b8822e"))
			map_layer.draw_arc(c, r - 4, PI * 1.1, PI * 1.9, 18, Color(1, 0.95, 0.75, 0.6), 2.0)
			_draw_stop_icon(c, _nodes()[i]["kind"], Color("#2a1608"))
		elif i < node_idx:
			map_layer.draw_circle(c, r + 3, Color("#3b2a14"))
			map_layer.draw_circle(c, r, Color("#c9a35a"))
			map_layer.draw_circle(c, r - 4, Color("#3f7a3a"))
			map_layer.draw_polyline(PackedVector2Array([c + Vector2(-10, 0), c + Vector2(-3, 8), c + Vector2(11, -8)]), Color("#f2ffe8"), 4.0, true)
		else:
			map_layer.draw_circle(c, r + 3, Color("#1c1820"))
			map_layer.draw_circle(c, r, Color("#6f6878"))
			map_layer.draw_circle(c, r - 4, Color("#3a3542"))
			# padlock
			map_layer.draw_arc(c + Vector2(0, -3), 6.5, PI, TAU, 14, Color("#b9b2c4"), 3.0, true)
			map_layer.draw_rect(Rect2(c + Vector2(-9, -3), Vector2(18, 13)), Color("#b9b2c4"))
			map_layer.draw_circle(c + Vector2(0, 3), 2.2, Color("#3a3542"))

## The road from stop i to stop i+1 as a smooth polyline (Catmull-Rom).
func _road_path(i: int) -> PackedVector2Array:
	var stops: Array = MAP_STOPS[chapter]
	var ctrl: Array = [stops[i]]
	var roads: Array = MAP_ROADS.get(chapter, [])
	if i < roads.size():
		ctrl.append_array(roads[i])
	ctrl.append(stops[i + 1])
	var out := PackedVector2Array()
	for k in range(ctrl.size() - 1):
		var p0: Vector2 = ctrl[maxi(k - 1, 0)]
		var p1: Vector2 = ctrl[k]
		var p2: Vector2 = ctrl[k + 1]
		var p3: Vector2 = ctrl[mini(k + 2, ctrl.size() - 1)]
		for j in range(12):
			var t := j / 12.0
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(ctrl[ctrl.size() - 1])
	return out

func _path_length(path: PackedVector2Array) -> float:
	var total := 0.0
	for k in range(path.size() - 1):
		total += path[k].distance_to(path[k + 1])
	return total

func _path_at(path: PackedVector2Array, d: float) -> Vector2:
	for k in range(path.size() - 1):
		var seg := path[k].distance_to(path[k + 1])
		if d <= seg:
			return path[k].lerp(path[k + 1], d / maxf(seg, 0.001))
		d -= seg
	return path[path.size() - 1]

func _draw_stop_icon(c: Vector2, kind: String, col: Color, sc := 1.0) -> void:
	if kind == "battle": # crossed swords
		for sgn in [-1.0, 1.0]:
			var a := c + Vector2(-11 * sgn, 11) * sc
			var b := c + Vector2(10 * sgn, -10) * sc
			map_layer.draw_line(a, b, col, maxf(2.0, 3.5 * sc), true)
			var g := c + Vector2(-6 * sgn, 6) * sc
			var perp := Vector2(1, 1 * sgn).normalized() * 5.0 * maxf(sc, 0.8)
			map_layer.draw_line(g - perp, g + perp, col, maxf(1.8, 3.0 * sc), true)
	elif kind == "sing": # a note
		map_layer.draw_circle(c + Vector2(-5, 8), 5.5, col)
		map_layer.draw_line(c + Vector2(0, 8), c + Vector2(0, -12), col, 3.0)
		map_layer.draw_line(c + Vector2(0, -12), c + Vector2(9, -6), col, 3.0, true)
	else: # story: a five-point star
		var pts := PackedVector2Array()
		for k in range(10):
			var rr := 12.0 if k % 2 == 0 else 5.0
			var ang := -PI / 2 + k * PI / 5
			pts.append(c + Vector2(cos(ang), sin(ang)) * rr)
		map_layer.draw_colored_polygon(pts, col)

func _on_stop_pressed(i: int) -> void:
	if dlg_root.visible or i >= _nodes().size():
		return
	_play("click", 1.1)
	var node: Dictionary = _nodes()[i]
	map_card_idx = i
	map_card_title.text = node["title"]
	var kinds := {"story": "Story", "battle": "Battle", "sing": "The Song"}
	var kind: String = kinds.get(node["kind"], "")
	if i < node_idx:
		map_card_kind.text = "✓ Cleared  ·  " + kind
		map_card_kind.add_theme_color_override("font_color", Color("#a9dba0"))
	elif i == node_idx:
		map_card_kind.text = "Next stop  ·  " + kind
		map_card_kind.add_theme_color_override("font_color", Color("#f0c766"))
		var skp := _skirmish_pending(i)
		var evp := _event_pending(i)
		if not skp.is_empty():
			map_card_kind.text += "\n⚔ On the road first: %s (skirmish)" % skp["name"]
		elif not evp.is_empty():
			map_card_kind.text += "\n✦ On the road first: %s" % evp["name"]
	else:
		map_card_kind.text = "Locked — clear %s first" % _nodes()[i - 1]["title"]
		map_card_kind.add_theme_color_override("font_color", Color("#a8a0b4"))
	map_card_blurb.text = node["blurb"]
	if i == node_idx and not next_fight.is_empty() and not _road_pending(i):
		map_card_blurb.text += "\nFrom the road: " + _next_text(next_fight) + "."
	map_card_go.visible = i == node_idx
	map_card.reset_size()
	map_card.visible = true
	await get_tree().process_frame # let the card size itself to its text
	var stops: Array = MAP_STOPS[chapter]
	var c: Vector2 = stops[i]
	var sz := map_card.size
	var cands: Array = [
		Vector2(c.x + MAP_R + 24, c.y - sz.y / 2), Vector2(c.x - MAP_R - 24 - sz.x, c.y - sz.y / 2),
		Vector2(c.x + MAP_R + 24, c.y + 10), Vector2(c.x - MAP_R - 24 - sz.x, c.y + 10),
		Vector2(c.x + MAP_R + 24, c.y - sz.y - 10), Vector2(c.x - MAP_R - 24 - sz.x, c.y - sz.y - 10),
		Vector2(c.x - sz.x / 2, c.y + MAP_R + 40), Vector2(c.x - sz.x / 2, c.y - MAP_R - 80 - sz.y)]
	# Fallbacks: corners and edges of the map, nudged off the stop.
	for fx in [8.0, 640.0 - sz.x / 2, 1272.0 - sz.x]:
		for fy in [110.0, 360.0 - sz.y / 2, 650.0 - sz.y]:
			cands.append(Vector2(fx, fy))
	var best := Vector2.ZERO
	var best_cost := INF
	for cand in cands:
		var pos := Vector2(clampf(cand.x, 8, 1272 - sz.x), clampf(cand.y, 96, 712 - sz.y))
		var r := Rect2(pos, sz).grow(10)
		var cost := pos.distance_to(cand) * 0.5 + (r.get_center().distance_to(c) * 0.4)
		for k in range(mini(stops.size(), _nodes().size())):
			if r.intersects(Rect2(stops[k] - Vector2(MAP_R, MAP_R), Vector2(MAP_R, MAP_R) * 2)):
				cost += 1000.0
			if r.intersects(Rect2((map_plates[k] as Label).position, (map_plates[k] as Label).size)):
				cost += 300.0
		if r.intersects(Rect2(map_token.position, map_token.size)):
			cost += 500.0
		if cost < best_cost:
			best_cost = cost
			best = pos
	map_card.position = best

func _map_card_close() -> void:
	if map_card != null:
		map_card.visible = false
	map_card_idx = -1

func _on_node_clicked(i: int) -> void:
	if i != node_idx or dlg_root.visible:
		return
	_play("click", 1.0)
	_map_card_close()
	map_root.visible = false
	map_note.text = ""
	if not _event_pending(i).is_empty():
		map_root.visible = true
		_show_event(_skirmish_key(i))
		return
	if not _skirmish_pending(i).is_empty():
		current_node = _skirmish_node(i)
		_show_dialogue([{"who": "narr", "text": current_node["blurb"]}], _begin_node)
		return
	current_node = _nodes()[i]
	_show_dialogue(DIALOGUE.get(current_node["id"] + "_pre", []), _begin_node)

func _begin_node() -> void:
	if current_node["kind"] == "story":
		if current_node.get("finale", false):
			node_idx = _nodes().size()
			_show_finale()
		else:
			node_idx += 1
			_show_map()
	else:
		_start_encounter()

func _on_flow() -> void:
	flow_btn.visible = false
	banner_label.visible = false
	if not last_won:
		# Light retreat (Craig's pick): Everwood patches the party up,
		# progress stands, and the failed stop still waits on the map.
		for h in heroes:
			h["hp"] = h["max"]
		map_note.text = "The party limps home under Pell's lantern. Everwood patches them up — %s still waits." % current_node["title"]
		_show_map()
		return
	_show_dialogue(DIALOGUE.get(current_node["id"] + "_post", []), _after_node_won)

func _after_node_won() -> void:
	if current_node.get("skirmish", false):
		road_done.append(current_node["key"])
		current_node = _nodes()[node_idx]
		if current_node["kind"] in ["battle", "sing"]:
			_add_next({"mana": 2})
			map_note.text = "The road is clear. %s lies ahead — the party arrives warmed up (+2 mana each)." % current_node["title"]
		else:
			map_note.text = "The road is clear. %s lies ahead." % current_node["title"]
		_show_map()
		return
	var loot_key := _skirmish_key(node_idx)
	if STOP_LOOT.has(loot_key) and not charms_owned.has(STOP_LOOT[loot_key]) and current_node.get("kind", "") == "battle":
		var cid: String = STOP_LOOT[loot_key]
		_gain_charm(cid)
		node_idx += 1
		current_node = _nodes()[mini(node_idx, _nodes().size() - 1)]
		map_root.visible = true # the token walks on once the card closes
		_show_found(cid)
		_save_progress()
		return
	if current_node.get("finale", false):
		_show_finale()
	else:
		node_idx += 1
		_show_map()

func _show_finale() -> void:
	var target := chapter + 1
	if party_level < target:
		party_level = target
		for h in heroes:
			h["max"] += 4
			h["hp"] = h["max"]
	node_idx = _nodes().size()
	finale_bg.texture = load("res://art/portraits/portrait_farside_wide.png" if chapter == 5 else "res://art/backdrop.jpg")
	finale_dim.color.a = 0.62 if chapter == 5 else 0.35 # the sunlit valley needs more veil under the text
	finale_title.text = CH_META[chapter]["ftitle"]
	finale_text.text = CH_META[chapter]["ftext"]
	finale_level.text = "THE PARTY REACHES LEVEL %d" % target
	finale_btn.text = CH_META[chapter]["fbtn"]
	finale_root.visible = true
	_save_progress()

func _on_finale_done() -> void:
	finale_root.visible = false
	if chapter < 5:
		# Next expedition: back in Everwood, the party may be re-picked
		# in town (Craig's rule locks the party only mid-expedition),
		# then the next chapter's map opens.
		chapter += 1
		chapter_started = false
		node_idx = 0
		current_node = _nodes()[0]
		party_btn.visible = true
		_refresh_pick()
		pick_root.visible = true
		_save_progress()
	else:
		map_note.text = "Chapters 1–5 complete. The road runs both ways now, and Everwood has a hundred years of letters to answer. (More to come.)"
		_show_map()

func _sim_sing() -> void:
	await get_tree().create_timer(0.5).timeout
	var swaps := 0
	while not battle_over and swaps < 250:
		swaps += 1
		var moves := Board.legal_moves(grid)
		if moves.is_empty():
			break
		var weights := {}
		for t in range(5):
			weights[t] = 2.2 if sing_need.has(t) and sing_got.get(t, 0) < sing_need[t] else 0.15
		var best: Vector2i = moves[0]
		var best_score := -999.0
		for mv in moves:
			var s := Board.score_swap(grid, mv.x, mv.y, weights, 0.05)
			if s > best_score:
				best_score = s
				best = mv
		await _player_swap(best.x, best.y)
	print("SING SIM RESULT: %s after %d swaps — progress %d/%d" % ["OPEN" if battle_over else "STUCK", swaps, _sing_progress(), _sing_target()])
	get_tree().quit()

# ---------------- Party pick (v0.4) ----------------

const BENCH_WARNINGS := {
	0: "No Serra: Ember stones turn rare and grey — they charge no one, and your hardest hits are gone.",
	1: "No Thal: Leaf stones turn rare and grey — no mana drain and no party-wide heal.",
	2: "No Edwin: Rune stones turn rare and grey — no big nukes.",
	3: "No Pell: Dawn stones turn rare and grey — no focused healing, and the Way-Lantern idles.",
	4: "No Bram: Shadow stones turn rare and grey — no poison, no sneak attacks, no Smoke Bomb.",
}

func _in_party(hi: int) -> bool:
	return party_idx.has(hi)

func _active_heroes() -> Array:
	var out: Array = []
	for hi in party_idx:
		out.append(heroes[hi])
	return out

func _benched_idx() -> int:
	for hi in range(heroes.size()):
		if not party_idx.has(hi):
			return hi
	return -1

## Spawn weights for the party (v4.16): the benched companions' colours
## still fall, but rarely (BENCH_WEIGHT each), and the party's colours share
## the rest. With only 3 colours + Shatter on the board, 4- and 5-matches
## formed by themselves (an extra turn ~3 turns in 4; see
## tests/analyse_matches.gd); two rare "dead" colours bring that to ~1 in 4.
const BENCH_WEIGHT := 9

func _apply_party() -> void:
	var w := [17, 17, 17, 17, 16, 13, 3]
	var active_colours: Array = []
	for hi in party_idx:
		var c: int = heroes[hi]["colour"]
		if not active_colours.has(c):
			active_colours.append(c)
	var pool := 0
	for c in range(5):
		if not active_colours.has(c):
			pool += w[c] - BENCH_WEIGHT
			w[c] = BENCH_WEIGHT
	if not active_colours.is_empty():
		var per := pool / active_colours.size()
		var rem := pool % active_colours.size()
		for k in range(active_colours.size()):
			w[active_colours[k]] += per + (1 if k < rem else 0)
	Board.active_weights = w

func _head_atlas(portrait: String, fw: float, fh: float) -> AtlasTexture:
	var src: Texture2D = load("res://art/portraits/portrait_%s.png" % portrait)
	var atlas := AtlasTexture.new()
	atlas.atlas = src
	var pw := src.get_width()
	var ph := int(round(pw * fh / fw))
	atlas.region = Rect2(0, 36, pw, mini(ph, src.get_height() - 36))
	return atlas

func _build_pick_screen() -> void:
	pick_root = Control.new()
	pick_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	pick_root.z_index = 100
	add_child(pick_root)
	var bg := ColorRect.new()
	bg.color = Color("#12101a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	pick_root.add_child(bg)
	var pbg := TextureRect.new() # v4.7: Everwood at dusk behind the roster
	pbg.texture = load("res://art/backdrop.jpg")
	pbg.set_anchors_preset(Control.PRESET_FULL_RECT)
	pbg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pbg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pbg.modulate = Color(0.42, 0.4, 0.5)
	pbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pick_root.add_child(pbg)
	var title := Label.new()
	title.text = "CHOOSE YOUR PARTY"
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("#f3d58a"))
	_tfont(title, true)
	title.position = Vector2(0, 26)
	title.size = Vector2(1280, 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pick_root.add_child(title)
	var sub := Label.new()
	sub.text = "The deep road takes three. The two left in Everwood have their stones fall rare and grey. Choose once — the party is locked when you set out."
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color("#b8aac9"))
	sub.position = Vector2(0, 70)
	sub.size = Vector2(1280, 24)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pick_root.add_child(sub)
	for hi in range(heroes.size()):
		var h: Dictionary = heroes[hi]
		var card := PanelContainer.new()
		card.position = Vector2(58 + hi * 236, 116)
		card.custom_minimum_size = Vector2(220, 428)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.gui_input.connect(_on_pick_card_input.bind(hi))
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		card.add_child(vb)
		var tex := TextureRect.new()
		tex.texture = _head_atlas(h["portrait"], 188, 228)
		tex.custom_minimum_size = Vector2(188, 228)
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(tex)
		var nm := Label.new()
		nm.text = "%s — %s" % [h["name"], h["role"]]
		nm.add_theme_font_size_override("font_size", 17)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(nm)
		var col := Label.new()
		col.text = "Stones: %s" % CNAME[h["colour"]]
		col.add_theme_font_size_override("font_size", 13)
		col.add_theme_color_override("font_color", GEM_TINT[h["colour"]])
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var crow := HBoxContainer.new()
		crow.alignment = BoxContainer.ALIGNMENT_CENTER
		crow.add_theme_constant_override("separation", 5)
		crow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		crow.add_child(_stone_icon(h["colour"], 22))
		crow.add_child(col)
		vb.add_child(crow)
		var spells := Label.new()
		var lines: Array = []
		for sp in h["spells"]:
			lines.append("• %s" % sp["name"])
		spells.text = "\n".join(lines)
		spells.add_theme_font_size_override("font_size", 13)
		spells.add_theme_color_override("font_color", Color("#cfc4dd"))
		spells.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(spells)
		var status := Label.new()
		status.add_theme_font_size_override("font_size", 14)
		status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(status)
		pick_root.add_child(card)
		pick_cards.append({"panel": card, "tex": tex, "status": status})
	pick_warn = Label.new()
	pick_warn.add_theme_font_size_override("font_size", 14)
	pick_warn.add_theme_color_override("font_color", Color("#ffb37a"))
	pick_warn.position = Vector2(90, 548)
	pick_warn.size = Vector2(1100, 50)
	pick_warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pick_warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pick_root.add_child(pick_warn)
	pick_go = Button.new()
	pick_go.text = "TO BATTLE →"
	pick_go.add_theme_font_size_override("font_size", 19)
	pick_go.position = Vector2(540, 600)
	pick_go.custom_minimum_size = Vector2(200, 44)
	_tablet(pick_go)
	pick_go.pressed.connect(_on_to_battle)
	pick_root.add_child(pick_go)
	continue_btn = Button.new()
	continue_btn.add_theme_font_size_override("font_size", 15)
	continue_btn.custom_minimum_size = Vector2(610, 44)
	_tablet(continue_btn)
	continue_btn.pressed.connect(_on_continue)
	continue_btn.visible = false
	pick_root.add_child(continue_btn)
	var note := Label.new()
	note.text = "Click a companion to swap them in or out. The expedition starts from the chapter map."
	note.add_theme_font_size_override("font_size", 12)
	note.add_theme_color_override("font_color", Color("#8d7fa3"))
	note.position = Vector2(0, 656)
	note.size = Vector2(1280, 20)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pick_root.add_child(note)
	_refresh_pick()

func _refresh_pick() -> void:
	for hi in range(heroes.size()):
		var c: Dictionary = pick_cards[hi]
		var panel: PanelContainer = c["panel"]
		if _in_party(hi):
			var gold_box := _card_box(Color(1.15, 1.08, 0.95), 12)
			gold_box.content_margin_left = 10
			gold_box.content_margin_right = 10
			panel.add_theme_stylebox_override("panel", gold_box)
			c["tex"].modulate = Color.WHITE
			c["status"].text = "— IN THE PARTY —"
			c["status"].add_theme_color_override("font_color", Color("#dcba68"))
		else:
			var slate_box := _card_box(Color(0.5, 0.5, 0.55), 12)
			slate_box.content_margin_left = 10
			slate_box.content_margin_right = 10
			panel.add_theme_stylebox_override("panel", slate_box)
			c["tex"].modulate = Color(0.45, 0.45, 0.45)
			c["status"].text = "— STAYS IN EVERWOOD —"
			c["status"].add_theme_color_override("font_color", Color("#9aa1a9"))
	var warns: Array = []
	for hi in range(heroes.size()):
		if not _in_party(hi):
			warns.append(BENCH_WARNINGS.get(hi, ""))
	pick_warn.text = "\n".join(warns)
	pick_go.disabled = party_idx.size() != 3
	if party_idx.size() == 3 and continue_btn != null and continue_btn.visible:
		pick_go.text = "NEW EXPEDITION →"
	elif party_idx.size() == 3:
		pick_go.text = "BEGIN THE EXPEDITION →"
	elif party_idx.size() < 3:
		pick_go.text = "PICK %d MORE" % (3 - party_idx.size())
	else:
		pick_go.text = "%d TOO MANY" % (party_idx.size() - 3)

func _on_pick_card_input(event: InputEvent, hi: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_pick_toggle(hi)

func _pick_toggle(hi: int) -> void:
	_play("click", 1.05)
	if _in_party(hi):
		party_idx.erase(hi)
	else:
		party_idx.append(hi)
	_new_confirm = false
	_refresh_pick()

func _on_to_battle() -> void:
	if party_idx.size() != 3:
		return
	# Starting Chapter 1 fresh over a mid-game save asks once first.
	if continue_btn != null and continue_btn.visible and chapter == 1 and not chapter_started:
		var sv := _read_save()
		if not sv.is_empty() and (sv["chapter"] > 1 or sv["chapter_started"]):
			if not _new_confirm:
				_new_confirm = true
				pick_warn.text = "You have a saved expedition (Chapter %d). Press again to start over from Chapter 1 — the save will be replaced." % sv["chapter"]
				pick_go.text = "START OVER →"
				return
	_new_confirm = false
	if continue_btn != null:
		continue_btn.visible = false
		_layout_pick_buttons()
	_apply_party()
	pick_root.visible = false
	if not chapter_started:
		chapter_started = true
		node_idx = 0
		current_node = _nodes()[0]
		next_fight = {}
		road_done = road_done.filter(func(k: String) -> bool: return not k.begins_with("%d:" % chapter))
		if chapter == 1: # a fresh expedition starts with just the Way-Lantern
			charms_owned = ["lantern"]
			charms_equipped = ["lantern"]
			_sync_charms()
		party_btn.visible = false # locked for the expedition (v1.1)
	_show_map()

func _open_pick() -> void:
	if busy or chapter_started:
		return # party is locked once the expedition sets out (v1.1)
	_refresh_pick()
	pick_root.visible = true


# ---------------- Gameplay video harness (v4.23, YouTube trailer) ----------------
# --video <title|pick|road|span|fargate|finale>: plays a scene at real speed
# with a visible pointer that clicks the real buttons and stones, for
# Godot's Movie Maker (--write-movie). Dev-only, like the shot flags.

var vid_cursor: Node2D

func _vid_make_cursor() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	vid_cursor = Node2D.new()
	layer.add_child(vid_cursor)
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(0, 30), Vector2(7.5, 23), Vector2(13, 35), Vector2(18, 33), Vector2(12.5, 21.5), Vector2(22, 21.5)])
	var shadow := Polygon2D.new()
	shadow.polygon = pts
	shadow.color = Color(0, 0, 0, 0.35)
	shadow.position = Vector2(3, 3)
	vid_cursor.add_child(shadow)
	var outline := Polygon2D.new()
	var big := PackedVector2Array()
	for q in pts:
		big.append(q * 1.12 - Vector2(1.4, 1.6))
	outline.polygon = big
	outline.color = Color(0.08, 0.05, 0.1)
	vid_cursor.add_child(outline)
	var fill := Polygon2D.new()
	fill.polygon = pts
	fill.color = Color(0.98, 0.96, 0.9)
	vid_cursor.add_child(fill)
	vid_cursor.position = get_viewport_rect().size * Vector2(0.55, 0.62)

func _vid_wait(t: float) -> void:
	await get_tree().create_timer(t).timeout

func _vid_move(target: Vector2, t := 0.45) -> void:
	var tw := create_tween()
	tw.tween_property(vid_cursor, "position", target, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished

func _vid_tap() -> void:
	var tw := create_tween()
	tw.tween_property(vid_cursor, "scale", Vector2(0.82, 0.82), 0.06)
	tw.tween_property(vid_cursor, "scale", Vector2.ONE, 0.1)
	await get_tree().create_timer(0.07).timeout

func _vid_at(c: Control) -> Vector2:
	return c.get_global_rect().get_center() + Vector2(-4, -2)

func _vid_click_button(b: Control, t := 0.5) -> void:
	await _vid_move(_vid_at(b), t)
	await _vid_wait(0.12)
	await _vid_tap()
	if b is BaseButton:
		(b as BaseButton).pressed.emit()

func _vid_dialogue(pause := 2.6) -> void:
	while dlg_root.visible:
		await _vid_wait(pause)
		var btns := dlg_root.find_children("*", "Button", true, false)
		if btns.is_empty() or not dlg_root.visible:
			break
		await _vid_click_button(btns[0], 0.4)
		await _vid_wait(0.2)

func _vid_play_fight(max_turns := 400) -> void:
	var turns := 0
	while not battle_over and turns < max_turns:
		while (busy or dlg_root.visible) and not battle_over:
			await get_tree().process_frame
		if battle_over:
			break
		turns += 1
		await _vid_wait(0.35)
		var casted := true
		while casted and not battle_over:
			casted = false
			for hi in party_idx:
				var h: Dictionary = heroes[hi]
				if h["hp"] <= 0 or battle_over or busy:
					continue
				for si in range(h["spells"].size()):
					var sp: Dictionary = h["spells"][si]
					if mana[h["colour"]] < sp["cost"] or sp["kind"] in ["convert", "wildify", "shuffle"]:
						continue
					if sp["kind"] in ["heal_lowest", "heal_all", "bless"] and _weakest_hero().get("hp", 0) >= _weakest_hero().get("max", 1) - 4:
						continue
					var sb: Control = hero_cards[hi]["spells"][si]
					await _vid_move(_vid_at(sb), 0.5)
					await _vid_wait(0.18)
					await _vid_tap()
					_on_spell(hi, si)
					casted = true
					await _vid_wait(0.9)
					while busy and not battle_over:
						await get_tree().process_frame
					break
		if battle_over:
			break
		var moves := Board.legal_moves(grid)
		if moves.is_empty():
			break
		var weights := {0: 1.0, 1: 1.0, 2: 1.0, 3: 1.0, 4: 1.0}
		if mode == "sing":
			for t in range(5):
				weights[t] = 2.2 if sing_need.has(t) and sing_got.get(t, 0) < sing_need[t] else 0.15
		var best: Vector2i = moves[0]
		var best_score := -999.0
		for mv in moves:
			var sc := Board.score_swap(grid, mv.x, mv.y, weights, 0.05 if mode == "sing" else 1.6)
			if sc > best_score:
				best_score = sc
				best = mv
		# Point at the first stone, press, then the neighbour: a real swap.
		await _vid_move(_vid_at(gem_nodes[best.x]), 0.55)
		await _vid_wait(0.15)
		await _vid_tap()
		_on_cell(best.x)
		await _vid_wait(0.22)
		await _vid_move(_vid_at(gem_nodes[best.y]), 0.22)
		await _vid_tap()
		_on_cell(best.y)
		await get_tree().process_frame
		while busy and not battle_over:
			await get_tree().process_frame

func _vid_level(ch: int) -> void:
	chapter = ch
	while party_level < ch:
		party_level += 1
		for h in heroes:
			h["max"] += 4
			h["hp"] = h["max"]
	for k in SKIRMISHES:
		if not road_done.has(k):
			road_done.append(k)
	for k in ROAD_EVENTS:
		if not road_done.has(k):
			road_done.append(k)

func _vid_stop(ch: int, idx: int, fight_turns := 400) -> void:
	_vid_level(ch)
	chapter_started = true
	pick_root.visible = false
	node_idx = idx
	_show_map()
	await _vid_wait(1.6)
	await _vid_click_button(map_rows[idx], 0.8)
	await _vid_wait(1.8)
	await _vid_click_button(map_card_go, 0.5)
	await _vid_wait(0.4)
	await _vid_dialogue()
	await _vid_wait(1.0)
	await _vid_play_fight(fight_turns)
	print("VIDEO fight over: %s turns enemy_hp=%d" % [mode, int(enemy.get("hp", 0))])
	await _vid_wait(2.5)
	if flow_btn.visible:
		await _vid_click_button(flow_btn, 0.6)
		await _vid_wait(0.4)
		await _vid_dialogue()
	await _vid_wait(2.5)

func _video_scene(scene: String) -> void:
	seen_tutorial = true
	seen_enemy_tip = true
	tips_enabled = false
	_vid_make_cursor()
	match scene:
		"title":
			vid_cursor.visible = false
			_build_title()
			await _vid_wait(8.0)
		"pick":
			vid_cursor.position = Vector2(60, 520)
			await _vid_wait(1.0)
			for cx in [167.0, 407.0, 640.0, 873.0, 1113.0]:
				await _vid_move(Vector2(cx, 360), 0.8)
				await _vid_wait(0.6)
			await _vid_move(Vector2(700, 622), 0.9)
			await _vid_wait(1.5)
		"road":
			await _vid_stop(1, 1)
		"span":
			await _vid_stop(5, 2)
		"fargate":
			await _vid_stop(5, 3)
		"finale":
			_vid_level(5)
			chapter_started = true
			pick_root.visible = false
			_show_finale()
			vid_cursor.position = Vector2(1500, 900)
			await _vid_wait(9.0)
	_delete_save()
	get_tree().quit()
