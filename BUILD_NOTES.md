# Everwood: Singing Stones — Build Notes

## M5 v4.23 — Stone Buttons (Dec 15, 2026)
Craig: "the sound for selecting a stone needs to change to a click like
depressing a stone button. Currently, it is a knock sound. Lastly, add a
small graphic next to the text on the character screens to show what the
stone looks like next to its name."
- STONE PRESS: picking a stone on the board (_on_cell) now plays
  sfx_stone_press, a crisp stone push-button click (ElevenLabs, take a of
  four: one clean transient, 2% of its energy under 400 Hz vs 37% in the
  old knock; 0.35 s, -23 LUFS). Menu buttons keep sfx_click. Takes:
  art-src/elevenlabs/press_a..d.mp3. 32 credits.
- STONE ICONS (_stone_icon): the party-pick cards show the hero's stone
  beside "Stones: Ember"; the battle hero cards split the name line into
  name + HP | stone icon | stone name and mana (in the stone's colour).

### Desktop builds (v4.23)
- Windows (64-bit `SingingStones.exe`, everything in one file) and macOS
  (universal `.app` for Apple Silicon and Intel, ad-hoc signed, not
  notarized) exported from the existing presets. The official Godot 4.7
  export templates were installed for both.
- Windows file version: 4.23.0.0. App icon: the singing gem.
- Checked: the packed game data in both builds loads in the engine and
  passes the sound and save checks. Not launched on real Windows or Mac
  hardware.
- Zips: `everwood-singing-stones-windows-v4.23.zip` and
  `everwood-singing-stones-mac-v4.23.zip`. Each includes a README covering
  the first-launch security prompt.

### Gameplay video (v4.23)
- New dev-only flag `--video <title|pick|road|span|fargate|finale>`. It plays a
  scene at real speed while a drawn pointer clicks the real stones, spells
  and buttons. It is for Godot's Movie Maker
  (`--write-movie out.avi --fixed-fps 30`) and does nothing in normal play.
- 1080p needs a temporary `override.cfg` with
  `display/window/size/window_width_override=1920` and `..._height_override=1080`.
  Delete it afterwards. `--resolution` is ignored when writing a movie.
- The result is `youtube/everwood-singing-stones-gameplay.mp4`: 2:37, 1080p30,
  -15 LUFS, with captions and an end card. All footage is real, unstaged play
  by the auto-player: it won the Forest Road, the Great Span (on its second
  take) and the Far Gate song.

## M5 v4.22 — The Far Side (Dec 15, 2026)
Craig: "Then do 4" (more game: road encounters, a fifth chapter, animated
foes).
- CHAPTER 5 — THE FAR SIDE (CH5_NODES): the party rides the Wayfarer down
  the road to where the letters came from.
  town5 (story) → The Long Dark (Brass Moths) → The Great Span (the Span
  Sentinel, boss music) → The Far Gate (sing) → The Far Side (finale).
  Ch4's finale button now reads "Begin the Fifth Expedition"; after Ch5
  the map note says the road runs both ways (more to come). Saves accept
  chapter 5 (CH_META). Party reaches Level 6.
- NEW FOES: Brass Moths (feed Dawn/Shadow, Shadow surge 2, Gorge heals,
  Corrode 12, Dust Storm 9) and the Span Sentinel (feeds Ember/Leaf/Dawn,
  Dawn surge 1, Rebuild 16, Stonefist 12, Rune Flare 11, 290 HP).
  ENEMY_HP_SCALE[5] = 0.62. Sims: deep WIN 12–30 turns; span 3/3 WIN after
  the tune (it was 1/3 at 320 HP with 14/12 hits).
- ROADS: 5:1 The Engine's Heart and 5:2 The Sorting Room (events);
  5:3 Span Hounds and 5:4 Gate Moths (skirmishes, 70/65 HP).
- NEW CHARMS: Wayfarer's Bell (the first foe of each fight starts Dazed)
  and Sealed Letter (healing spells +3).
- STORY: 8 scenes, roster-proof like Ch4 (narrator carries the plot).
- ANIMATION: SpriteCook idle + attack clips for the Moths and the Sentinel,
  the Lamp Wisps' idle + attack, and attack clips for the Outrider and
  the Wayfarer — every foe is now animated both ways. 8 clips, 160 credits.
- ART (SpriteCook gpt-image-2 low, 2 credits each): scenes_e (moths,
  sentinel, far gate, far side), backgrounds_b (bg_ch5 = the bridge),
  map_ch5, charms_b (bell, letter). tools/slice_ch5_art.py cuts them and
  lifts the darker paintings/clips to the game's brightness. The Ch5
  chapter-complete screen shows the far-side valley (stronger veil).
- AUDIO (ElevenLabs): music_ch5 (folk-orchestral journey, loop
  21.69→149.20 s, -23 LUFS, 450 credits), sfx_foe_corrode and
  sfx_foe_stonefist (8 each). FOE_SFX covers all six new abilities.
  _music_chapter() falls back to the newest chapter track if one is missing.
- Tools: --m5-flow-check (Ch4 finale → Ch5 → Ch5 finale, speakers, art,
  roads, Bell charm), --m5-shot-{map,deep,span,fargate,finale,event}.
- Verification: board tests ALL PASS; event, map-click, save, sound, m5
  flow ALL PASSED; title-flow, tut, tut-skip and m4-flow run clean; sims
  road, hall, wayfarer, sk1_2, deep, span all WIN.

## M4 v4.21 — Open House (Dec 15, 2026)
Craig: "Do 1 then on 2 change the sound when it is the player's turn to a
more muted horn. Then do 4."
- ITCH.IO PAGE KIT (outside the project, /home/user/everwood/itch-page/):
  a 630x500 cover (title_art.png + Cinzel title), six 1280x720
  screenshots, description.txt, and ITCH_PAGE_SETUP.md (embed settings:
  1280x720, mobile friendly landscape, fullscreen button, no
  auto-start, no SharedArrayBuffer; comments on).
- SEND FEEDBACK (Options): a card pointing players at the itch.io
  comments. FEEDBACK_URL is blank until Craig's page exists; the web build
  then tries document.referrer (only works if itch passes the full
  path), otherwise the card just says where to comment. Esc closes it.
  --feedback-shot saves builds/shot_opts.png and shot_feedback.png.
- YOUR-TURN SOUND: a soft, low hunting-horn call (ElevenLabs take d of
  four, G3 rising to D#4, the darkest), low-passed at 2.2 kHz, -25 LUFS
  (3 dB under the old cue). Old file: art-src/audio-v4.20/; takes:
  art-src/elevenlabs/horn_a..d.mp3. 32 credits.
- The staged --m4-shot log line no longer says "(staged)".

## M4 v4.20 — Battle Sound (Dec 15, 2026)
Craig: "upgrade the sound effects across the board … spell effects and
weapon effects and battle music that replaces the normal ambient music."
- ALL NEW AUDIO, made with ElevenLabs (sound effects:
  eleven_text_to_sound_v3; music: eleven_music_v2_5). One flow,
  "Everwood battle audio" (ZGO8xvLIPQ5DYQ1NX6Xj). Raw takes and a
  manifest are in art-src/elevenlabs/. The old synthesized sounds are
  kept in art-src/audio-synth-v1/; tools/make_audio.py would overwrite
  the new ones, so don't re-run it.
- EVERY SPELL HAS ITS OWN SOUND (15): Heavy Blow's sword clang, Shield
  Wall, Shield Bash, Vine Snare's creaking vines, Wild Growth, Overgrow,
  Magic Missile's zap, Arcane Nova's blast, Transmute's chimes, Cure
  Wounds' choir, Smite's holy crack, Blessing, Poison Shiv's stab and
  hiss, Sneak Attack's double slash, Smoke Bomb. Key: "spell_" + name in
  snake_case (_spell_sfx_key); a missing file falls back to the old
  sound.
- EVERY FOE ABILITY HAS A SOUND (FOE_SFX; 16 shared sounds for 23
  abilities): bite, lunge, rat swarm, bat dive, screech, armour slam,
  crate crash, seal brand, bell (Toll Bell, Waybell), Reckon's force
  blast, Glare, the Outrider's lance charge, Trample, the Wayfarer's Haul
  quake, machine mend (Mend, Re-Knit, Overhaul, Tithe), Kindle. The
  hero-hit thud still lands with each attack.
- BOARD AND BATTLE SOUNDS REPLACED: click, match, Shatter, no-match,
  relic forms, hero hit, heal, your turn / enemy turn, victory and
  defeat. New: relic_fire (a relic unleashed) and ward_block (Ward
  soaks a whole hit).
- BATTLE MUSIC. music_battle.ogg (144 s loop, ~144 BPM, folk-orchestral)
  plays in ordinary fights and road skirmishes; music_boss.ogg (90 s
  loop, ~152 BPM, dark brass and choir) plays at the Entrance Hall, the
  Niche Guards, the Toll House and the Wayfarer (BOSS_NODES).
  - Rules (_fight_music_on): it starts once the fight is on screen; story
    cards before it keep the chapter's music. Cards mid-fight keep the
    battle music, and wave changes don't interrupt it. The chapter track
    returns when the fight ends. Song stops keep the chapter's music.
  - The usual 1.4 s crossfade.
- PROCESSING (scratch scripts, recorded here):
  - Effects: start at the real onset (impacts start just before their
    loudest moment), capped at 0.35–4.7 s with a short fade, levelled to
    −24…−16 LUFS by role (UI quiet, big hits loud), mono Ogg.
  - Music: the beat grid found with librosa. The loop is the most
    self-similar start/end pair a whole number of 4-beat bars apart
    (battle 19.7 → 163.8 s, boss 58.0 → 147.6 s, skipping the boss intro
    and fade), with a 2-beat crossfade at the seam, set to −20 LUFS by
    plain gain so the seam is untouched.
  - Both tracks were transcribed to check for sung words: none.
- Web download grows by about 6 MB (the two music loops).
- Checks: new --sound-check (every spell and foe ability has a loaded
  sound; music picks the chapter track on the map, chapter before the
  fight, battle in the fight, battle through a mid-fight card, chapter
  after the win, boss at the Hall, battle on a road skirmish, chapter at
  a song) passes. Board tests, save, map-click, event, title-flow,
  tutorial, tut-skip and m4-flow all pass. Sims: road, hall, wayfarer
  and a skirmish all WIN.

## M4 v4.19.1 — Play Anywhere, with sound (Dec 15, 2026)
Craig: "It works but there is no sound."
- NO SOUND ON THE WEB. The game made its Music and SFX buses in code at
  startup (_ensure_audio_buses). Godot's web audio plays samples through
  a JS copy of the bus layout built when the engine starts, so sounds
  sent to buses added later were silent. They are now declared in
  default_bus_layout.tres (Master → Music, SFX). _ensure_audio_buses
  stays as a harmless fallback.
- OPTIONS OVER THE TITLE. Controls get input in tree order, not z-order,
  so the title screen took the clicks meant for the Options panel: the
  sliders didn't move. _open_options now calls move_to_front().
- Checked in headless Chromium by measuring the page's audio output:
  - silent before the first click (browser rule), music playing after;
  - Music slider at 0 silent, at 10 louder than at 5;
  - click sound effects and the theme and Chapter 1 tracks all start.

## M4 v4.19 — Play Anywhere (Dec 15, 2026)
Craig: share the game with friends easily. A web build for itch.io.
- WEB EXPORT. New "Web" preset in export_presets.cfg: single-threaded
  (no SharedArrayBuffer / special headers needed on itch.io), exports to
  builds/web/index.html, leaves out art-src/, builds/, tests/, tools/ and
  *.md. Godot 4.7 web templates live in
  ~/.local/share/godot/export_templates/4.7.stable/ (install them before
  exporting on another machine).
- SMALLER DOWNLOAD. 51 large textures (maps, portraits, backdrops,
  animation sheets; each over 300 KB once imported) now import as lossy
  WebP at quality 0.85 rather than lossless. Game data went from 68 MB to
  14 MB; with the engine (10 MB gzipped) a first visit is about 25 MB.
- SYMBOL FONTS. Browsers can't borrow glyphs from system fonts, so
  ★ ⚔ ✦ ✓ ⚠ ☠ ▸ ✕ ⟳ (and → in Cinzel) showed as boxes. Small Noto
  subsets (art/fonts/Noto*-subset.ttf, OFL) are fallbacks on every game
  font; their line metrics are trimmed to match Alegreya so layouts don't
  grow. "💫 Dazed" is now "✺ Dazed".
- SWIPE / DRAG TO SWAP. Pressing a stone and sliding toward a neighbour
  swaps them, alongside click-click. It works with a mouse and with a
  finger on phones and tablets.
- WIDE WINDOWS. The title screen and the tutorial now live inside the
  centred stage. Before, in windows wider than 16:9 the title sat on the
  left and the party screen peeked out beside it (desktop too).
- WEB ONLY: the Quit buttons are hidden (a browser tab can't quit). A
  phone held upright shows "Turn your phone sideways" until it is turned.
- Party-screen subtitle shortened; it ran off the edge.
- Project icon is the Singing Stone (browser tab, home-screen icon); the
  boot splash background is the game's dark purple.
- Checks: board tests, save, m4-flow, title-flow, tutorial, tut-skip,
  map-click and event checks all pass. In headless Chromium the web build
  loads with no script errors. Tested there: new game, the story, the
  map, the save surviving a page reload (Continue), the tutorial, a mouse
  drag swap, a touch swipe swap on a phone-sized screen, casting a spell,
  and the portrait / landscape switch.

## M4 v4.18 — Charms & Choices (Dec 13, 2026)
Craig: "Do 1 and 2": road events (not just fights) and loot.
- CHARMS. 8 charms kept for the whole expedition, CHARM_SLOTS = 2 worn
  at a time. Icons are from one SpriteCook sheet, sliced into
  art/ui/charms/*.png.
  Way-Lantern (the old single item; you start with it): +1 Dawn per Dawn
  match, fights open with +3 Dawn. Wardstone: fights open with 8 Ward.
  Whetstone: Shatter +1 damage per stone. Prism Shard: fights open with
  +2 mana for each hero. Hunter's Horn: damage spells +2. Relic Polish:
  relics you fire are x1.5. Muffling Cloth: foes Surge 1 less. Thorn
  Locket: a foe takes 3 damage when it attacks.
  THE SATCHEL (button on the map) lists every charm. Ones not yet found
  show as silhouettes. Wear and take off from there (the 2-charm cap is
  enforced). New charms are worn at once if a slot is free.
  The battle screen's item panel now shows "Charms worn" (short lines).
- WHERE CHARMS COME FROM. Road events give 5. First wins at the Entrance
  Hall (Wardstone) and the Niche Guards (Whetstone) give 2, shown on a
  "Found" card over the map.
- ROAD EVENTS. 5 roads now hold a choice instead of a skirmish (the other
  10 are still fights): The Old Shrine (Ch1), The Sealed Cache (Ch2), The
  Stranded Lamplighter and The Echo Well (Ch3), Spilled Cargo (Ch4). Each
  is a charm, usually at a price (the next foe starts with +3/+4 mana),
  or a boost for the next fight (mana for each hero, Ward). Every option
  shows its consequence before you pick. The map marks events with a
  blue diamond and a sparkle; the stop card says "On the road first: X".
- The road's set-up for the next fight (next_fight: mana / ward /
  foe_mana) replaces v4.17's +2 mana flag. Skirmish wins add +2 mana for
  each hero, but only when the next stop is a fight or a song (a song
  takes it as notes already sung). Saved with the run.
- Saves: charms, worn charms and next_fight (older saves read
  "lantern"). A fresh expedition starts with the Way-Lantern only.
- Checks: new --event-check (event, choice, charm, foe mana in the next
  fight, Hall loot card, the 2-slot cap, Wardstone Ward, Muffling Cloth
  Surge); --save-test covers charms; sim harness --charms id,id; new
  --road-shots.

## M4 v4.17 — On the Road (Dec 12, 2026)
Craig: art in the border when the game doesn't fill the screen; mini
encounters between the major points on the map; spell text didn't fit
its plate.
- PAINTED BORDER. New art/ui/border_frame.jpg (SpriteCook, gpt-image-2):
  a carved walnut-and-gold frame with ivy, the five stone colours as gems
  and candles in the lower corners. It sits behind the stage with its
  opening on the stage edge (BORDER_SIZE / BORDER_OPENING), so any margin
  the window leaves (16:10, 4:3, ultrawide) shows the frame. Past the
  frame's outer edge the dimmed backdrop carries on.
- ROAD SKIRMISHES. 15 short fights, one on each road between stops
  (SKIRMISHES, key "chapter:stop"; none before the Forest Road tutorial).
  Each is one lesser foe with its own name and a one-line scene: Wolf
  Straggler, Bat Flight, Rats in the Walls, Stray Armour, Little Porter,
  Lone Hound, Toll Porter, Stray Wisp, Bronze Scout and more, on existing
  art at fixed HP (32-80).
  "Set out" meets the skirmish first. Winning clears the road (the token
  walks on to the stop) and the stop's own fight opens with +2 mana for
  each hero. Losing retreats as usual and the skirmish waits.
  The map draws a diamond halfway along each road: pulsing red when it's
  next, a green check when cleared, muted ahead. The gold trail stops at
  the party, and the stop card says "On the road first: X (skirmish)".
  Saved and restored (progress/road, progress/road_bonus). Starting a
  chapter resets its roads.
  Sims: all 15 skirmishes won (2 runs each), in 2-18 player turns,
  mostly costing the party 0-30 HP.
- SPELL TEXT FITS. Lit plates keep 19px clear of the ruby studs, and
  _fit_spell_text steps the font 10 -> 8 until both lines fit. Spell
  buttons clip instead of widening the card. Shorter descriptions:
  "6 dmg, drains 4", "Heal 6 · +5 Ward", "9 dmg · ×2 poisoned",
  "Shuffle the board".
- The party screen no longer says benched stones "will not sing on the
  board" (they fall rare and grey since v4.16).
- Checks: --map-click-check now covers skirmish, then road clear, then
  the stop with its bonus; --save-test covers the road save; new
  --m1-sim sk<chapter>_<stop>; --glow-shot --all-lit lights every spell.

## M4 v4.16 — Fewer Freebies (Dec 12, 2026)
Craig: 4- and 5-matches felt too easy. Analysis (new
tests/analyse_matches.gd, 1,500 simulated turns per setup) showed why: with
a party of 3 the two benched colours were removed from the board, leaving
3 colours + Shatter + wild. A 4+ match was on the board 72-93% of turns,
best play got an EXTRA TURN 72% of turns, with runs of up to 23 in a row,
and 79% of turns left a Relic. With 5 colours those were 22% and 5.
Craig: "Do both changes".
- BENCHED COLOURS FALL AGAIN, rarely (BENCH_WEIGHT 9 each; the party's
  colours 22 each, Shatter 13, wild 3). They are greyed out with almost no
  glow, charge no hero and never become Relics, but a foe that feeds on
  that colour can use them, so matching them is a way to starve it.
  Extra turns with best play: 72% -> 23%; cascades 2.5 -> 1.6 waves.
- ONE EXTRA TURN IN A ROW, both sides. A 4+ made on a bonus move still
  leaves its Relic, but play passes on ("a bonus move can't earn a
  second one"). Enemies: one extra move at most (was two).
- REBALANCE. Battle sims (3 runs each) on v4.15 won all 27 fights, mostly
  at near-full HP. The new board alone lost every Ch4 fight. Fixes:
  enemy HP x0.8 in Ch2, x0.75 in Ch3, x0.65 in Ch4 (ENEMY_HP_SCALE;
  --hp-scale X overrides it for the harness). Ch1 unchanged. The
  Wayfarer loses its Shadow surge (Shadow falls now) and Waybell is cost
  8 / 10 dmg (was 7 / 11).
  Results: Ch1-3 win with real damage taken (works and toll lost 1 of 3
  each before tuning); gate 5/6, Wayfarer 8/8 at 24-127 party HP left.
  All four song puzzles still open in 9-12 swaps.
- Text: the enemy explainer step 4, HOW IT PLAYS, the bench warnings on
  the party screen, and the tutorial's last card say all this.

## M4 v4.15 — Painted Map (Dec 12, 2026)
Craig picked "3": a painted world map for each chapter.
- FOUR MAP PAINTINGS (SpriteCook, gpt-image-2, styled on the title art):
  art/ui/map_ch1..4.jpg (sources in art-src/spritecook/map_ch1..4.png).
  Each shows that chapter's five places along one winding road:
  Ch1 village, forest road, cave, entrance hall, round door; Ch2 stairway,
  niche gallery, gear workrooms, glyph arch, seed vault; Ch3 side-stair,
  lamp avenue, toll house, chime arch, Terminus; Ch4 Everwood and the
  gate, the wisp road, the Wayfarer junction, the ringed hold, the
  letters hall.
- STOP MEDALLIONS pinned to each landmark (MAP_STOPS): green check when
  cleared, glowing gold with a pulsing halo when it's next (crossed swords
  for a battle, a star for story, a note for the song), grey padlock when
  locked. A name plate sits under each.
- THE ROAD: a dotted trail along the painted road (MAP_ROADS bends,
  smoothed), gold where the party has already travelled.
- PARTY TOKEN: the lead hero's face in a gold ring, pinned above the
  current stop. After a win it walks along the road to the next stop.
- STOP CARD: click any stop for its title, status (cleared / next /
  locked, and what to clear first) and blurb. The next stop's card has
  "Set out →", which starts it exactly as before. The card places itself
  where it covers no stop, plate or token.
- Title and notes now sit on soft dark shading at the top and bottom of
  the painting.
- Checks: new --map-click-check (locked/cleared/next cards, Set out opens
  the cave's dialogue, card covers no stop). New shot flags:
  --map-shot <chapter> <stop> [card] and --map-walk <chapter> <stop>.

## M4 v4.14 — First Steps (Dec 12, 2026)
Craig: "Do 1, 2 and 3": the guided first battle, turn sounds, and music
for each chapter.
- GUIDED FIRST BATTLE (Forest Road, first time only). A spotlight dims
  everything but the thing being explained, puts the gold turn outline
  round it, and shows one card per step:
  1 One board, two sides. 2 Your move (a suggested pair ringed in green;
  it picks a plain 3-in-a-row so the enemy's turn follows) and waits for
  your swap. 3 Stones charge heroes: what your match actually gave
  ("+3 Leaf → Thal"), the starve point, and the extra turn if you got
  one. 4 The enemy's turn is next: READY attacks first, then one swap, and
  only its own matches fill its meters. 5 Your turn again: the red rings
  (hidden until this step). 6 Cast a spell: waits until one is lit on your
  turn, spotlights it, and waits for the click. 7 Shatter, 4+ = extra
  turn + Relic.
  Text adapts to the enemy and to your party. "Skip tutorial" on every
  card (skipping shows the "How enemies fight" card instead). Options →
  "Replay the tutorial" runs it on the current fight, or at the start of
  the next one. Saved in settings as tips/tutorial. Flagged runs never
  show it unless asked.
  Hooks: _tut_hook("matched" / "pre_enemy" / "player_again") hold the
  game flow while a card is up; casts and "a spell is ready" are
  non-blocking events. Releases are deferred so the tutorial is always
  listening before the game moves on (this fixed a deadlock found by the
  test driver).
- TURN SOUNDS: a soft two-note rising chime when your turn starts, a low
  drum and growl when the enemy's does (sfx_turn_player / sfx_turn_enemy).
- MUSIC FOR EACH CHAPTER (new tools/make_music.py, numpy; same no-buzz
  rules as v4.6: integer sample indices, every note eased fully in and out,
  44.1 kHz, almost nothing above 2.5 kHz (≤0.12%), seamless loops by tail
  fold):
  Ch1 Forest: D dorian, harp arpeggios and a wooden-flute tune, 84 bpm,
  46 s. Ch2 The Deep: C minor drone, glass bells, water drips, 60 bpm,
  40 s. Ch3 The Avenue: E minor choir pads and a processional drum,
  72 bpm, 40 s. Ch4 The Road: A minor march, plucked ostinato and a horn
  call, 104 bpm, 37 s.
  Levelled to the theme's loudness (RMS ≈ 0.09) and encoded as Vorbis q6.
  The original loop stays as the Everwood theme on the title and party
  pick; everything inside a chapter plays that chapter's track, with a
  1.4 s crossfade on change.
- New flags: --tut-test (drives all 7 steps, screenshots builds/tut_N.png),
  --tut-skip-check; --title-flow-check now also prints the music on each
  screen and chapter.
- Verification: tutorial driver completes all 7 steps (seen=true, the
  enemy tip is marked seen); the skip path shows the enemy tip; music is
  theme/ch1-4 as expected; board and save tests pass; m4 flow check OK;
  sims road, cave, hall, works, toll, wayfarer WIN, door and hold OPEN;
  plain launch clean.

## M4 v4.13 — Waiting Veil (Dec 11, 2026)
Craig: "dim the waiting side more".
- A dark veil (58% black-violet, rounded) fades over whichever side is
  waiting: over the hero column on the enemy's turn, over the enemy panel
  on yours. 0.3 s fade at each handover (instant with Battle effects off).
- It replaces v4.11's light tint, which only touched the card frames.
  It's a veil rather than a colour tint so hit flashes and heal glows
  (which animate the cards' own colour) still work; damage numbers and
  spell light draw on top of it.
- The enemy's attack meters stay readable through the veil on your turn.
- Verification: board and save tests pass; m4 flow check OK; sims road,
  hall, toll WIN, door OPEN; a rendered cave sim WINs; --turn-shot
  screenshots checked for both sides.

## M4 v4.12 — Golden Turn (Dec 11, 2026)
Craig: "It's still not super clear whose turn it is. Can we add a gold
glowing outline around the side whose turn is active?"
- The side whose turn it is (the hero column, or the enemy panel) wears a
  bright gold outline with a wide soft halo, drawn by one additive shader
  (TURN_GLOW_SHADER) over the card frames. It pulses gently and two
  sparks of light run round the border. Gold for both sides (it was gold
  for you, red for the enemy). The ribbon and the title-bar line keep
  their gold / red wording.
- Battle effects off: a steady gold outline (no pulse, no sparks).
- Verification: board and save tests pass; m4 flow check OK; sims road,
  hall, wayfarer WIN, door OPEN; a rendered cave sim WINs with no shader
  errors; --turn-shot screenshots checked for both sides.

## M4 v4.11 — Whose Turn (Dec 11, 2026)
Craig: "It's not clear which side is going."
- ROOT CAUSE: the title-bar line read "<ENEMY> ACTS…" whenever the board
  was busy, including while YOUR own match and cascades were resolving.
  It now follows the actual turn: "★ YOUR TURN — cast spells, then swap
  stones" (gold; "…your match resolves…" while your match is resolving)
  or "⚔ DIRE WOLVES' TURN — it casts, then swaps" (red).
- TURN RIBBON: a carved banner pops over the board centre at every
  handover: "YOUR TURN" (gold), "DIRE WOLVES' TURN" (red), plus "EXTRA
  TURN!" and "DIRE WOLVES GO AGAIN" for 4-matches. The enemy now waits a
  beat behind its ribbon before acting (0.45 s → 0.75 s).
- ACTIVE SIDE GLOWS: a pulsing gold frame around the hero column on your
  turn (enemy panel dims slightly); a pulsing red frame around the enemy
  panel on its turn (hero cards dim). The board's rune frame warms gold
  or red with the turn.
- ENEMY SWAP TELEGRAPH: the two stones the enemy chose are ringed in red
  for 0.4 s before they move, so you can see what it did.
- Off in sing nodes and once an encounter ends. With Battle effects off
  the ribbon simply shows and hides, and the frames don't pulse.
- New flag: --turn-shot (builds/shot_turn_enemy.png and
  builds/shot_turn_player.png).
- Verification: board and save tests pass; m4 and title flow checks OK;
  sims road, cave, hall, toll, wayfarer WIN, door OPEN; a rendered
  real-time road battle recorded and checked frame by frame.

## M4 v4.10 — Shared Stones (Dec 11, 2026)
Craig: "The wolves get powered by the leaf combos ... but the Druid also
gets powered by the leaf ... Why would the Druid pick the leaf gem if it
is going to power the wolves? She then becomes basically useless."
- THE RULE (unchanged, now said plainly): an enemy charges ONLY from its
  own matches. A Leaf match by the party charges Thal and removes those
  stones, so it's the best move on the wolves' board, not a gift to them.
  The wolves' board leans Leaf on purpose: you and the pack race for the
  same stones.
- STARVE FEEDBACK: after each of your moves, if you matched colours the
  enemy feeds on, the enemy panel floats "Starved −4 Leaf" and the log
  says "Starved: 4 Leaf kept from the Dire Wolves — it charges Thal
  instead."
- Enemy panel line: "Only ITS Leaf / Shadow matches charge it — yours
  starve it:" (was "Charges when IT matches…", which read as "whenever
  Leaf is matched"). The "How enemies fight" card's first point adds:
  "YOUR matches never feed it — they charge your heroes and leave it less
  to take."
- FIX: the battle log overflowed its glass panel, behind the bottom
  buttons. It now shows the newest three lines, clipped to the panel.
- New flag: --log-shot (busy log plus the starve float →
  builds/shot_log.png).
- Verification: board and save tests pass; m4 and title flow checks OK;
  sims hall, works, wayfarer WIN, door OPEN; the road sim with --log-echo
  logs the Starved lines.

## M4 v4.9 — Title Screen (Dec 11, 2026)
Craig: "now do the painted title screen".
- KEY ART (SpriteCook gpt-image-2, medium, styled on the chapter
  backdrops; asset 28cae201…, art-src/spritecook/title_art.png →
  art/ui/title_bg.jpg): Everwood at dusk, the gate carved in the
  mountain, and the party on a ledge before the five singing stones.
- LIFE ON TOP: slow push-in on the painting, each stone's glow breathing
  on its own beat, motes rising off the stones in their colours, stars
  twinkling; the painting fades up, then the logo rises in, then the
  plates one by one. Battle effects off = a still painting.
- LOGO: "Everwood" in Cinzel Decorative with a heavy outline, "SINGING
  STONES" letter-spaced in Cinzel between gold rules.
- MENU: Continue (with a line saying where the save is: chapter, stop,
  party, level) · New Expedition (Begin the Expedition with no save) ·
  Options · Quit (hidden on web and mobile). Continue goes straight to
  the map; Begin fades to the party pick. Esc still opens Options.
- Shown on a plain launch only; flagged runs skip it. New flags:
  --title-shot [seconds] (builds/shot_title.png, with a test save so
  Continue shows) and --title-flow-check (presses Continue and Begin
  and prints where they land).
- Verification: title flow check (Continue → map at the saved stop;
  Begin → party pick); board and save tests pass; m4 flow check OK;
  sims road and toll WIN; plain launch clean.

## M4 v4.8 — Living Stones (Dec 11, 2026)
Craig: "do the glowing gems and animated spell buttons". Presentation only.
- GLOWING GEMS: every stone has a soft halo in its own colour (additive
  shader, scripts/main.gd GEM_GLOW_SHADER) that breathes in a slow wave
  across the board. A band of light rolls diagonally over the whole
  board every ~12 s (GEM_SHEEN_SHADER), catching each stone in turn.
  Transmute / Overgrow recolour the halo with the stone. One shared
  material each, so 64 gems cost two shaders.
- ANIMATED SPELL BUTTONS: a powered plate gets a breathing aura in the
  hero's colour, a gold sheen sweeping across it (each plate on its own
  beat), lifts on hover, punches on press, and throws a shower of sparks
  the moment it powers up.
- FIX (v4.7 bug): powered spell plates had dark text on dark bronze and
  wide side margins that pushed the hero card past the board. Now light
  lettering with an outline, slim margins, and the card keeps its width.
- Options → "Battle effects" off freezes all of it (static halo, no
  sheen, no lift, no sparks).
- New flag: --glow-shot [seconds] (powers Serra's and Thal's spells and
  screenshots to builds/shot_glow.png).
- Verification: board tests and save tests pass; m4 flow check OK; sims
  road, hall, works, wayfarer WIN, hold OPEN; a rendered (GPU) sim of cave
  WINs with no shader errors; plain launch clean; effects-off screenshot
  checked.

## M4 v4.7 — Fantasy Look (Dec 11, 2026)
Craig: "The overall graphics are very bland. It needs to be spiced up and
have a fantasy style and vibe. The character panels are very bland etc."
Presentation only. No rules, numbers or AI changed.
- PAINTED FRAMES (SpriteCook sheet art-src/spritecook/ui_frames.png,
  sliced by tools/slice_ui_art.py into compact 9-slices in art/ui/):
  walnut-and-gold filigree cards (hero cards, enemy panel, Way-Lantern,
  dialogue, options, tips, party pick), a rune-stone border around the
  board, bronze ruby-studded plate buttons (normal / lit / dull), and a
  carved banner for the title bar and map rows.
- CHAPTER BACKDROPS: a painted scene per chapter (art/ui/bg_ch1-4.jpg,
  from art-src/spritecook/backgrounds.png) behind every battle, dimmed and
  vignetted so the board stays the focus.
- HERO CARDS: portrait in a gilt mount with a glow in the hero's stone
  colour, Cinzel name plate, bevelled HP bar in a gold-rimmed trough;
  the card frame warms toward the hero's colour when a spell is ready.
  Spells: unpowered = stone tablet, powered = gilded plate.
- TYPE: Cinzel / Cinzel Decorative for titles, Alegreya for body text
  (all SIL Open Font License; art/fonts/OFL-*.txt). Every plain button is
  a bronze plate through the theme.
- BOARD: translucent chequered sockets inside the rune frame. Log and
  help text sit on dark glass panels. Map rows are one width, with done /
  current / locked tints.
- Verification: board tests pass; save tests pass; m4 flow check OK;
  sims road, hall, works, toll and wayfarer WIN, hold OPEN; plain launch
  clean. Every screen screenshot-checked (battle, sing node, map, party
  pick, dialogue, tip card, finale).

## M4 v4.6 — Readable Foes + Music Fix (Dec 11, 2026)
Craig: "There is a strange buzzing sound in the music. Also, there is no
clear way to understand what gives the monster the ability to attack
and how to avoid it. The whole monster attack scheme is unclear."
- MUSIC BUZZ — root cause in tools/make_audio.py: the loop wrote each
  sample to buf[int(t * SR)] with t a float, so rounding wrote some
  samples twice and skipped others (5,000–16,000 holes per chord), and
  every chord note was cut off at 60% volume (a click every 6 s). The
  shipped track had ~12% of its energy above 2.5 kHz, where the music has
  no notes: that was the buzz. Now: integer sample indices, eased attack
  and full release on every note, 6 ms pluck attack, 44.1 kHz, Vorbis
  q6. Same tune. Energy above 2.5 kHz: 0.000%; loop seam clean. SFX are
  unchanged.
- ATTACK METERS on the enemy panel replace the old one-liner ("Leaf 0 ·
  Dawn 0 — Kindle 9 · Glare 6"). "Charges when IT matches Leaf / Dawn
  stones:", then one row per attack: its colour stone, what it does
  ("Bite — 7 dmg", "Mend — heal 12 when hurt", "⟳+1/turn" if it
  surges), a fill bar in that colour, and n/cost → READY (gold). If the
  colour can't fall with this party, the row says "starved" (or "surge
  only"). Three-attack foes get a slightly shorter painting so it all
  fits.
- THE EYE: on your turn, the match the enemy would take right now (its
  own scoring, minus its dice) is ringed in red on the board, and a line
  under the board reads e.g. "⚠ Red rings = its next match: +4 Leaf →
  readies Bite (7 dmg). Break it up!" Take or break those stones and it
  can't have them. Recomputed whenever the board settles (busy is now a
  property that triggers it). The sim bots don't look at it, so for
  people this makes fights a little easier than the v4.5 sweep says.
- FEEDBACK: "+3 Leaf" floats on the enemy when it banks mana; the log
  says "Dire Wolves banks 3 Leaf from its match — Bite 6/6 READY". When
  surge is what readies an attack, that is logged and floated too.
- "HOW ENEMIES FIGHT" card: shown once at the first real battle (saved
  in settings as tips/enemy_fight), reopened any time with the ? on the
  enemy panel. Six short points: it plays your board · meters · starve
  it (red rings) · missing colours can't feed it · surge · your
  defences (Shield Wall, Shield Bash daze, Vine Snare drain). The HOW IT
  PLAYS enemy bullet is rewritten to match.
- Tools: --log-echo (battle log to stdout), --eye-shot, --tip-shot.
- Verification: board tests ALL PASS; save tests ALL PASSED; Ch4 flow
  OK; sims road, cave, hall, works, toll, gate, wayfarer WIN; door and
  hold OPEN; hall and wayfarer with effects OFF WIN; plain launch
  clean. No script errors.

## M4 v4.5 — Difficulty Pass (Dec 11, 2026)
Craig asked for the difficulty pass. Measured first, with a new harness
(tools/difficulty_sweep.py): every battle stop played many times with a
random trio, by three bots — "expert" (the old greedy sim: a ceiling,
not a target), "player" (random swap 20% of the time: the main
yardstick) and "casual" (40%: a struggling player).
- FINDING: the game wasn't simply too easy — it was swingy. Strong play
  won before the enemy acted at all, while weaker play or a fragile
  trio (no Serra to soak, no Pell to heal) got wiped by burst turns: a
  foe could dump every stockpiled cast in one turn. Baseline casual
  win rates: Toll House 75%, The Wayfarer 33%.
- CAST CAP: an enemy casts at most "casts" abilities per move (default
  1). Mana it can't spend carries over. This alone took casual Wayfarer
  wins from 33% to 58%.
- SURGE: from Chapter 2, foes draw mana from the deep each turn into
  their main attack colour ("surge" in ENEMY_DEFS; shown under the mana
  line as "⟳ Surge: +1 Rune each turn"), so a starved board still has a
  clock on it. Porter +1 Rune, Warden +1 Ember, Hounds +1 Ember +1
  Shadow, Custodian +2 Shadow, Wisps +2 Dawn, Outrider +2 Ember,
  Wayfarer +1 Shadow +1 Leaf. Chapter 1 has none.
- NUMBERS: Wayfarer 320 → 290 HP, Overhaul 22 → 18; Stone Hounds
  150 → 170 HP (the avenue was the shortest fight, so its surge barely
  ticked).
- UI: the enemy status line (surge / poison / daze) is smaller and the
  Way-Lantern panel sits 8px lower — the status line used to be hidden
  under it.
- Sim harness: --sim-bot expert|player|casual, --sim-speed N; each sim
  prints a SIMSTAT line. The sweep switches Battle effects off while it
  runs (same logic, faster) and restores the settings file after.
- RESULT (16 runs per stop per bot; HP left = average over wins):
```
stop       ch bot       n  win%  turns  HP left  lowest  downs
road        1 expert   16  100%    5.7      98%     82%   0.00
road        1 player   16  100%    6.3      98%     78%   0.00
road        1 casual   16   94%    5.3      88%     45%   0.19
cave        1 expert   16  100%    5.9      99%     92%   0.00
cave        1 player   16  100%    6.6      91%     47%   0.00
cave        1 casual   16  100%    7.2      90%     57%   0.06
hall        1 expert   16  100%    6.2      96%     65%   0.00
hall        1 player   16  100%    8.6      91%     52%   0.12
hall        1 casual   16  100%    9.4      91%     73%   0.00
niches      2 expert   16  100%   14.4      95%     68%   0.00
niches      2 player   16  100%   17.5      95%     70%   0.00
niches      2 casual   16  100%   17.8      78%     37%   0.19
works       2 expert   16  100%   13.1      97%     86%   0.00
works       2 player   16  100%   12.9      91%     64%   0.00
works       2 casual   16  100%   16.4      84%     17%   0.19
avenue      3 expert   16  100%    9.9     100%     93%   0.00
avenue      3 player   16  100%   10.1      84%     13%   0.12
avenue      3 casual   16   94%   11.6      80%     39%   0.44
toll        3 expert   16  100%   13.2      91%     55%   0.06
toll        3 player   16   94%   13.6      85%     29%   0.25
toll        3 casual   16  100%   18.6      79%     36%   0.25
gate        4 expert   16  100%   18.4      97%     66%   0.06
gate        4 player   16  100%   17.9      90%     67%   0.06
gate        4 casual   16   94%   20.1      77%      6%   0.38
wayfarer    4 expert   16  100%   15.0      96%     70%   0.00
wayfarer    4 player   16  100%   18.2      91%     23%   0.06
wayfarer    4 casual   16   75%   18.9      79%     32%   0.94
```
  Casual play now gets a real curve (about 90% HP left in Ch1 down to
  about 77–79% in Ch4, with the Wayfarer the wall at 75% wins) without
  the old wipes. Player-bot play still finishes most fights at 85–90%
  HP: pushing that down further would cost casual players wins, so the
  next lever should come from hands-on play (e.g. boss phases), not
  bigger numbers.
- Verification: board tests ALL PASS; save tests ALL PASSED; Ch4 flow
  check OK; sing stops door/ward/choir/hold all OPEN. No script errors.

## M4 v4.4 — Save + Continue (Dec 11, 2026)
Craig picked save/continue as the next job: with four chapters, quitting
meant replaying from Chapter 1.
- AUTOSAVE (_save_progress) at every resting point: the chapter map
  (so after every stop won, every story stop, every retreat), the
  chapter-complete screen, and the town party pick between chapters.
  HP refills at every encounter, so the save holds only chapter, map
  stop, whether the expedition has set out, party level, the three
  companions, and the Way-Lantern toggle. File: user://
  singingstones_save.cfg (separate from settings; versioned).
- CONTINUE: on launch, if a save exists, the party screen shows
  "CONTINUE — Chapter N · <next stop> (party · Level N)" beside the
  Begin button (which then reads "NEW EXPEDITION →"). Continue rebuilds
  max HP from the level (+4 per level, the finale rule) and opens the
  map with the party locked; between chapters it returns to the town
  pick; after a chapter's finale it shows that screen again.
  Quitting mid-fight resumes at the map with that stop still waiting.
- NEW EXPEDITION over a save past Chapter 1's start asks once ("START
  OVER →") before replacing it.
- A damaged or unknown save (bad party, unknown chapter, wrong version)
  is ignored — the game starts fresh instead of crashing.
- Any --flag run (sims, shots, tests) writes only to a separate test
  file, never a player's save.
- Tools: --save-test (14 headless checks), --save-shot
  (builds/shot_continue.png).
- Verification: save tests ALL PASSED; board tests ALL PASS; sims road
  3, toll 8, gate 14, wayfarer 20, hold OPEN 4; Ch4 flow check OK;
  plain launch clean. No script errors.

## M4 v4.3 — The Road Goes On (Chapter 4) (Dec 10, 2026)
Craig: "now do Chapter 4". The Ch3 tease ("THE ROAD GOES ON. THE GATE
IS NOT THE END OF IT." + something enormous coming up the road) pays
off: the road's last carrier has been walking a century of mail from
the families who left back to a closed gate.
- MAP (CH4_NODES, CH_META[4], _nodes): Everwood — The Fourth Charge
  (story) → Beyond the Gate (Lamp Wisps, then the Bronze Outrider) →
  The Wayfarer (boss) → The Sealed Hold (sing; five rings keyed to the
  names the Chime Arch registered) → The Return Manifest (story
  finale). Party plays it at Level 4; the finale raises it to 5.
- ENEMIES: Lamp Wisps 130 HP (Leaf/Dawn; Kindle heals on Leaf, so
  starve Leaf), Bronze Outrider 200 HP (Ember/Dawn; Lance 12, Trample
  14), The Wayfarer 320 HP (Leaf/Rune/Shadow; Overhaul heals 22, Haul
  13, Waybell 11).
- STORY: 8 new scenes (town4, gate, wayfarer, hold, letters). Roster-
  proof as before: the narrator carries the plot and no hero line
  leans on another hero's line, so any three of the five can walk it.
  Pell pays off the Ch3 "what the rites cost" promise.
- FLOW: Ch3's finale button now reads "Begin the Fourth Expedition";
  _on_finale_done advances through chapter 4 (re-pick in town as
  usual); after Ch4 the map note points at Chapter 5 — The Far Side.
- ART: one SpriteCook sheet (scenes_d, gpt-image-2 low, 2 credits):
  wisps / outrider / wayfarer / hold wide paintings, sliced by
  tools/slice_spritecook_art.py. Idle loops for the Outrider and the
  Wayfarer (40 credits; 36 left). The Wisps idle was not generated —
  they use the still painting (the v4.2 code already falls back), and
  none of the three has an attack clip yet.
- Tools: --m4-flow-check (headless: Ch3 finale → Ch4 → Ch4 finale,
  speaker + art checks), --m4-shot-{map,gate,wayfarer,hold,finale}.
- Verification: board tests ALL PASS; sims road 5, hall 6, niches 17,
  toll 10, choir OPEN 7, gate 16, wayfarer 18, hold OPEN 8; with
  effects OFF gate 15, wayfarer 23. No script errors.

## M4 v4.2 — Living Foes (Dec 10, 2026)
Craig: "now do the animated enemies with SpriteCook" (chose idle +
attack for all eight). Each enemy painting was uploaded to SpriteCook
and animated twice (detailed mode, 12 frames, 8 fps, 20 credits per
clip, 16 clips = 320 credits, leaving 78): an idle loop (breathing,
eyes and seals pulsing, torches flickering, camera locked) and an attack
clip (wolf lunges, rat rears and bites, bat dives, Armour raises its
sword overhead, Porter hoists its crate, Warden's seal blazes, hounds
pounce, Custodian rings its bell).
- tools/pack_enemy_anims.py turns each 640x424 spritesheet into a
  495x330 JPEG strip at art/anim/enemy_<img>_<idle|attack>.jpg (8.2 MB
  for all 16). Sources + asset IDs: art-src/spritecook/anim/.
- In game (_enemy_anim_* / _process): the enemy panel steps through the
  idle strip at 8 fps, ping-ponging so no loop ever pops; _damage_party
  (every enemy strike, Shatter included) fires the attack clip once,
  alongside the M4 lunge, then returns to idle. Clip changes dissolve
  over 0.2s (a ghost of the outgoing frame) because some attack clips
  finish a little off the idle pose. The M4 portrait drift still runs on
  top. A missing strip leaves the static painting; Battle effects OFF
  holds the first idle frame. Sing nodes and the between-fights
  artwork stop the animation. Presentation only — nothing is awaited.
- Verification: board tests ALL PASS; sims road 5, cave 5, hall 8,
  niches 12, works 12, avenue 6, toll 12 (party took hits, so attack
  clips fired), door OPEN 5, hall with effects OFF 6. No script
  errors. Staged --anim-shot <img> frames in builds/shot_anim_*.png.

## M4 v4.1 — Art Rebuild + Board Juice (Dec 10, 2026)
The code zip arrived without art/ (the original painted set wasn't on
SpriteCook either), so Craig chose to regenerate it there, then picked
board animation polish as the gameplay-side focus.
- ART: 8 SpriteCook generations (gpt-image-2, low quality, 2 credits
  each, 16 credits total, project "Everwood: Singing Stones"). Each
  image is a sheet on flat magenta: gems ×7, relics ×6 (referenced on
  the gem sheet), hero busts ×5 + tall Armour, wide encounter
  paintings ×11 (+ a spare Terminus), and the Everwood backdrop.
  tools/slice_spritecook_art.py keys and cuts them into the exact
  art/ paths and sizes main.gd loads (gems 256², busts 462×866, wide
  990×660, backdrop 1920×1080) and procedurally draws the 636×222 stone
  tablet. Sources + asset IDs live in art-src/spritecook/
  (spritecook-assets.json). Audio is rebuilt from tools/make_audio.py
  (now with an sfx_relic) and converted to OGG. The Runway
  music/SFX from v0.5 and the original paintings are NOT in this build:
  drop the old art/ folder back in to restore them, since the paths
  are unchanged.
- BOARD JUICE (presentation only, all behind Battle effects):
  ripple pops (each stone swells and snaps away outward from the
  group centre, throwing small shards); light beams along 4/5-matches;
  board shake scaled to the moment (light for Shatter/4s, medium for
  COMBO ×3+ or 4+ Shatter, heavy for 5s); a 0.1s hit-stop before 5s
  and ×3 cascades; falling stones land with a squash-and-settle, a
  slight left-to-right column lag, and fresh stones now fade in exactly
  as they cross the board's top edge (they used to draw over the UI
  above the board); new boards, Smoke Bomb and dead-board reshuffles
  deal in row by row instead of fading; a refused swap shivers red;
  the selected stone pulses; hint stones wiggle; idle stones glint.
- Verification (Godot 4.7, headless + Xvfb/llvmpipe): board tests ALL
  PASS; sims road WIN 4, cave 4, hall 7–10, niches 13, works 10
  (effects OFF via cfg), avenue 11, toll 12; door/ward/choir OPEN.
  No script errors. The "resources still in use at exit" line is
  pre-existing (the unmodified v4.0 code prints it too). Staged
  --juice-shot frames are in builds/shot_juice_*.png.

## M4 v4.0 — Legends Polish (Nov 23, 2026)
Craig's ask, pointing at a Game of Thrones: Legends video: "could our
match 3 game ever look like this?" Presentation only — no gameplay,
balance, or content changes; every system is shared, so all three
chapters dress the same way.
- Attack lunges (_fx_lunge): the hero whose colour matches lunges
  toward the enemy as the match resolves; spell casts and striking
  relics lunge the caster/owner too. The enemy panel lunges at the
  party when it strikes (_damage_party) and leans in on its own
  matches. The old hit flash/shake stays, reworked onto a shared
  position-owner registry (_pos_tweens) so shake and lunge never
  fight; resting positions are captured once (lunge_base) so the
  hero column's container layout can't strand a card mid-lunge.
- Floating combat text, extended: cascades shout COMBO ×2/×3… over
  the board and a first-wave 5-match gets HUGE MATCH! Status words
  where the game already applies them — POISONED! and DAZED! float
  on application (DAZED! again when the enemy's cast is lost), WARD!
  on a full absorb, DOWN! when a hero falls, and enemy heals now
  float their +N like party heals always did. (Damage/heal numbers
  themselves predate M4 — v0.3/v1.6.)
- Match effects: matched colour-light now runs from the group
  centre to the card it feeds (_fx_orb mana flow, board → hero;
  enemy matches flow to the enemy panel), layered over the existing
  bursts, glows and spell streaks.
- Card polish: HP bars already tweened (v0.3). New: a hero holding
  ANY castable spell carries a living border in their own stone
  colour, and the enemy's mana line gilds the moment it can afford
  a cast. Stylebox swaps happen only on state change.
- Idle life: hero portraits breathe (1.025 swell, 1.5–2.4s periods
  phased apart), the enemy portrait drifts (1.045 over 2.6s; the
  gilt frame is now clip_contents so the drift can't bleed over it).
- Options gains a "Battle effects" checkbox (persisted as
  [display] effects in singingstones.cfg, default on): off kills
  lunges, particles, trails, callouts, breathing, hit-shake and bar
  tweens; float text still shows (unrisen) and flashes stay. Board
  swap/fall animation is untouched — resolution awaits on it.
  Probe-verified: the toggle round-trips through the cfg, and an
  effects-off sim wins clean.
- Also: the Ch3 finale note no longer promises Chapter 4 "in M4" —
  it reads "a future milestone" now that M4 is the polish pass.
- Verification: board tests ALL PASS; sims hall WIN 6, door OPEN 5,
  niches WIN 19, toll WIN 9 (same family as M3's — variance is board
  RNG); the staged --m4-shot catches Edwin mid-lunge with COMBO ×3
  up and the Armour flashing (builds/shot_m4.png); a throwaway Linux
  export (preset removed afterwards) reproduces the identical frame
  from the shipped PCK (builds/shot_m4_exported.png); Mac Info.plist
  CFBundleShortVersionString 4.0, bundle com.craigger.singingstones.

## M3 v3.0 — The Lower Avenue (Nov 15, 2026)
Chapter 3, built on the CRPG outline's card: "follow the road the
Vaelith could not carry." Flow generalised: _on_finale_done advances
chapter < 3 to a fresh town party pick; Ch2's finale button now reads
"Begin the Third Expedition". Party plays Ch3 at Level 3, ends at 4.
- Nodes: The Third Charge (story — Maera spends the HALLOWAY marker;
  the keeping was a trust and she wants its terms) → The Avenue of
  Lamps (Stone Hounds, 150 HP, a bronze pair moving as one; feeds
  Ember/Shadow; Pounce/Throat-Bite) → The Toll House (The Custodian,
  230 HP clerk-construct with bell + ledger; feeds Rune/Dawn/Shadow;
  Tithe heal/Reckon/Toll Bell; the toll is a name, and the party won't
  pay Maera's) → The Chime Arch (sing; the road was an instrument, a
  census of names) → The Terminus (finale: the stores were a trust for
  the families who STAYED; HALLOWAY = keepers of the trust who
  remained; fresher carving: "THE ROAD GOES ON. THE GATE IS NOT THE
  END OF IT." — Ch4 tease).
- New painted art: portrait_hounds_wide, portrait_custodian_wide,
  portrait_choir_wide (all 990×660 from art-src generations).
- First sims ran too easy (party untouched) — hounds and custodian
  buffed (HP 120→150 / 190→230, damage up) before shipping. Final
  sims at L3: avenue WIN 8–10 (one bloodied run at 68/140), toll WIN
  11 default (starve comp), 13 no-healer, 14 full-feed; choir OPEN;
  Ch1 door + Ch2 niches regressions pass. Sim variance is wide (board
  RNG) — niches repeats spread 7–18 turns, same as it ever was.
- 8 new dialogue scenes, coverage-checked for all 10 trios: clean.


## M2 v2.1.1 — Shield Warden (Nov 15, 2026)
Craig asked for a distinct Niche Guards graphic and picked option 2 of
four generated candidates: the Bronze Shield Warden — crested helm,
tower shield with a glowing wax-seal flame. Installed as
portrait_warden_wide.png (990×660); the warden def now uses img
"warden" and the ember tint is gone (the art carries its own colours).
The other three candidates (Ember Captain, Mask, War-Plate) remain in
art-src/ if he ever wants a swap.
Also: export presets now exclude art-src/* (it was being packed into
the playables — ~30 MB of dead source weight). Windows zip dropped
85 MB → 55 MB, Mac 108 MB → 77 MB.


## M2 v2.1 — The Warden (Nov 15, 2026)
Two Craig asks. (1) The enemy HP bar now uses the same green/yellow/red
bands as the heroes (shared _band_fill helper; the sing progress bar
bands by progress too, filling toward green). (2) The Niche Guards'
second wave is no longer a repeat Animated Armour: it is the WARDEN
ARMOUR, captain of the niches — 160 HP, ember-tinted portrait (new
"tint" support in _set_enemy), feeding on THREE colours (Ember/Rune/
Shadow) with Slam 11, Mend +14, and a new Seal Brand (Shadow 6→7), so
starving it is a real puzzle and the fight plays differently per trio.
Sims (L2): default trio WIN 20 (attrition), Serra/Edwin/Bram (feeds all
three) WIN 16 ending at 34/136 — a nail-biter; Serra/Thal/Pell (feeds
only Ember) WIN 11 behind Ward 72 — the starve strategy works. Also:
the enemy mana/ability line now shrinks to 11px when long so three-
ability enemies (Warden, Porter) no longer clip an ability off-panel.


## M2 v2.0.1 — Health Bars (Nov 15, 2026)
Craig asked for hero HP bars to read at a glance: green above half,
yellow above quarter, red at a quarter or below. Implemented in
_refresh (fill StyleBoxFlat swapped by HP fraction; dark track behind).
Verified with a staged screenshot showing all three bands at once
(Serra 90% green, Thal 40% yellow, Edwin 15% red); hall sim and board
tests still pass.


## M2 v2.0 — Chapter 2: The Upper Works (Nov 14, 2026)
Second chapter, adapted from the CRPG CHAPTER_02_OUTLINE_DRAFT beats.
Engine generalised: `chapter` var, CH2_NODES + CH_META (map/finale
strings per chapter), _nodes() everywhere, finale nodes flagged
("finale": true) for both battle/sing (door) and story (vault) kinds,
_show_finale levels to chapter+1, and the Ch1 finale button now reads
"Begin the Second Expedition" → resets to a fresh party pick (party
re-pick happens in town between expeditions; still locked mid-run) and
opens the Chapter 2 map. Sing nodes are parameterised (sing_img/name/
sub/bar/log/banner/winlog/header) so the Ward Glyph reuses the song
machinery with its own painting and voice. New enemy: Porter Construct
(115 HP, feeds Rune/Shadow; Re-Knit heal, Hoist 9, Set Down 6) with a
new painted portrait; ward vault portrait also new. Nodes: The Second
Charge (story) → The Niche Guards (the two dormant Armours wake, waves
2×135) → The Keeping Rooms (2× Porter) → The Ward Glyph (sing) → The
Seed Vault (story finale: valley seed stores + a marker bearing the
name HALLOWAY — Maera's mother's family; draft-default from the CRPG
outline, one-line change). Ends at Level 3, teases Chapter 3 "The Lower
Avenue" (M3). All 8 new dialogue scenes written roster-proof (coverage
checker: every scene lands for all 10 trios). Sims (L2 parties): niches
WIN 15 (default + no-Serra trios), works WIN 14/11, ward OPEN 11/4,
door regression OPEN. Screenshots: ch2 map, niches, ward, ch2 finale —
zero script errors.


## M1 v1.6 — Flair (Nov 14, 2026)
Craig asked for more flair/animation on spell, attack and heal effects.
Added a visual-only FX layer (z 55, world-space): _fx_streak (3 glowing
motes in the caster's colour fly to the target, impact burst + expanding
ring land at 0.2s), _fx_impact (16-particle burst + ring, now fired by
_damage_enemy for spells/Shatter/relics/poison in per-source colours),
_fx_heal (rising motes over a wide emitter + soft green glow + ring —
player heals, Blessing, relic heals, even the Armour's Mend in Rune
blue), _fx_cast_pulse (caster card pops with a ring in their colour),
gold rings on every hero for Shield Wall, and an ember streak + impact
when the enemy hits a hero (_damage_party). CRITICAL design point: all
game logic stays synchronous — the sim's tight cast loop would deadlock
on deferred damage, so flair is layered visuals only. Verified: board
tests pass, hall sim WIN 11, staged --fx-shot catches Edwin mid-Nova
(ring on his card, Armour flashing, -14 up), zero script errors.


## M1 v1.5 — Stone, Properly (Nov 12, 2026)
Craig sent a reference sheet of stone UI pieces: the flat grey wasn't
what he meant. Generated a wide stone slab in that exact style
(purple-grey, mottled, cracked, speckled — art-src/media-generation-
stone-tablet-slab-*.png), keyed it off its green screen with
tools/key_slab.py into art/ui/stone_tablet.png, and the unpowered
spell state is now a StyleBoxTexture of real stone; gold stays flat
with the hero-colour trim, so powering up still reads instantly.
Also Craig's call: between encounters the monster box now shows game
artwork (the Everwood vista, "EVERWOOD — A city waits beneath the
mountain", HP bar hidden) instead of the last monster fought —
_enemy_to_artwork() runs on final victory and on defeat; _set_enemy
restores the monster view. Bonus fix found in verification: the
victory banner was drawn UNDER the gems; z_index 60 puts it on top.


## M1 v1.4 — Stone to Gold (Nov 12, 2026)
Craig's calls: portraits a bit bigger, ability buttons a bit smaller,
and buttons that start as stone tablets and turn gold when powered.
Portraits 82x98 → 94x112 (cards 200 → 204 tall, column re-spaced);
spell buttons 110x44 → 106x37 at font 10. _spell_tablet restyled:
unpowered (disabled) is now a warm-grey stone tablet (#7b7568 face,
#4e4a41 rim) with dark engraved lettering (#38352d); powered keeps
the gold face with the hero-colour trim. A short gold flash fires the
moment a button flips stone → gold in _refresh (was_dis meta guard),
so the power-up reads at a glance. Verified with a staged-mana
screenshot: Serra all gold, Thal all stone, Edwin mixed (Nova still
stone at Rune 8). Tests pass, hall sim WIN 9, zero script errors.


## M1 v1.3 — Voices on the Road (Nov 12, 2026)
Craig approved alternate dialogue so no trio walks in silence. Audited
every scene against all 10 possible trios (mechanical check, now at
zero uncovered): added Bram's claw-marks opener to road_pre, Serra's
formation line to road_post, Thal's cave-home line to cave_pre, Bram's
swallowed-building line to cave_post, Pell's start-kind line to
hall_pre, and Thal + Edwin lines to hall_post. Also fixed Serra's
send-off: "the council funded THREE of us" (was four) and dropped the
assumed "Pell's prayers" — she no longer speaks for a possibly-benched
companion. Original lines untouched otherwise; the v1.2 filter still
ensures only the selected three ever speak.


## M1 v1.2 — Faces of the Party (Nov 12, 2026)
Craig's calls: (1) only selected characters make story comments;
(2) bigger portraits with skills/health under them; (3) styled skill
buttons. Done: _show_dialogue filters every scene to the chosen trio
(narrator + Armour always speak; a scene that empties just skips —
verified: road_pre plays Thal→Serra for the default trio and skips
entirely for an Edwin/Pell/Bram party). Hero cards rebuilt: 348x200,
portrait 82x98 centred on top (2x the old area), name + mana centred
under it, full-width HP bar, then the spell row. Spell buttons keep
the gold-tablet/slate language but gain rounder corners (r10), a soft
drop shadow, and a 2px trim in the hero's stone colour while castable
(new CHEX table). Vine Snare desc shortened ("drain 4 mana") so it no
longer clips at the new font size. Tests pass; cave sim WIN 7 turns;
battle/dialogue screenshots clean, zero script errors.


## M1 v1.1 — Three for the Road (Nov 11, 2026)
Craig's calls: (1) party cut 4 → 3 for difficulty and real composition
choices; (2) NO party changes mid-adventure. Done: pick screen takes
exactly 3 of 5 (defaults Serra/Thal/Edwin), both benched companions get
warning lines (rewritten to be accurate under the spawn mechanic —
benching a colour starves enemies that feed on it, too), _apply_party
generalized to zero both benched colours and redistribute across the
trio's colours. Party lock: map's Change party button removed, battle
Party button hides when the expedition starts, _open_pick refuses once
chapter_started. CONSEQUENCE FIX: Sing to the Door's fixed four-colour
song (14/14/14/10) would have soft-locked for most trios — the door now
hums in the party's own three colours, 16 each (48 total); dialogue
updated to match. Sim matrix (autopilot): default trio road WIN 5,
cave WIN 7 (party down to 54/116 — real teeth now), hall WIN 6, door
OPEN 9 swaps; trio Serra/Edwin/Pell road WIN 4 + door OPEN 4; trio
Thal/Edwin/Pell hall WIN 4 + door OPEN 5. Every composition completes
the chapter; fights run faster but the party is far frailer.


## M1 v1.0 — Chapter 1: What the Child Found (Nov 11, 2026)
Craig picked M1 with LIGHT RETREAT stakes. The one-battle prototype is now
a chapter: (1) Battle engine is data-driven — ENEMY_DEFS (feeds, AI
weights, ability lists with verbs) drive the generic enemy turn, mana
label, drain spell; waves supported (Cave = rats then bats on one board).
Enemies: Dire Wolves 80 (Leaf/Shadow: Bite/Hamstring), Giant Rats 40
(Ember/Shadow: Gnaw/Swarm), Giant Bats 48 (Leaf/Rune: Dive/Screech),
Animated Armour 135 (unchanged benchmark). New painted wide portraits
for wolves/rats/bats/door in art/portraits/. (2) Chapter flow: party
pick → node MAP (backdrop vista; ✓/▶/🔒 rows; Change party) → dialogue
cards (portrait + name + text, DIALOGUE const keyed node_pre/_post) →
encounter → Continue/Retreat flow button. Lose = light retreat: party
heals in Everwood, progress stands, node still waits (map note).
(3) Sing to the Door: mode "sing" — no enemy; matched colours feed
sing_got toward SING_NEED {Ember 14, Leaf 14, Rune 14, Dawn 10} (52);
Shatter is noise; relics add +4 of their colour; only board-bending
spells (convert/wildify/shuffle) stay enabled; enemy panel becomes the
Door with a Song progress bar. Finale: city vista + LEVEL 2 (+4 max HP
for all). Verified: board tests pass; --m1-sim road WIN 8, cave WIN 10,
hall WIN 14, door OPEN in 12 autopilot swaps; screenshots of map,
dialogue, door, battle all clean, zero script errors.


## M0 v0.6.1 — Fullscreen, Centred (Nov 7, 2026)
Craig: fullscreen at v0.6 showed the game as a small box in the top-left
— project.godot had NO stretch settings, so the 1280x720 canvas sat at
native size. Fix: window/stretch/mode="canvas_items",
aspect="expand"; main._finish_layout() gathers all UI into a `world`
wrapper kept centred via _layout_center() on root size_changed, and a
CanvasLayer backdrop (art/backdrop.jpg — new painting: Everwood at dusk
before the rune arch into the Vaelith city, dimmed to 0.62) fills any
margin. Verified: 1920x1080 (16:9) scales 1.5x and fills perfectly;
1920x1200 (16:10) centres the stage with art bands top/bottom; 1280x720
windowed unchanged. Tests + sim clean.


## M0 v0.6 — Options (Nov 7, 2026)
Craig asked for Chalice-style options. Esc (ui_cancel) toggles a
gold-framed options overlay (also an Options button in the bottom row):
Fullscreen checkbox, Music volume slider 0-10, Sound effects slider
0-10, Back to battle, Quit to desktop. Music/SFX run on their own
AudioServer buses (created at runtime in _ensure_audio_buses); level
maps to (level-10)*3 dB, 0 = mute. Defaults music 5 / sfx 8, matching
the previous fixed mix. Everything persists to user://singingstones.cfg
(fullscreen under [display], levels under [audio]) and is applied at
startup. Verified by probe: buses at -15/-6 dB, slider drag retunes
live and writes the cfg, close works; tests + sim clean.


## M0 v0.5.4 — The Armour, Full Frame (Nov 7, 2026)
Craig's follow-up to v0.5.3: the monster picture should FILL its box —
"even if you just need to extend the background to do it." Done exactly
that way: the full-res portrait was outpainted sideways (parchment
extended left/right, figure untouched) into a 3:2 landscape piece,
installed as art/portraits/portrait_armour_wide.png (990x660); the gilt
frame is now 330x220 (exact 3:2) with KEEP_ASPECT_COVERED, so the art
fills the frame edge-to-edge and the Armour stays whole. The tall
portrait (portrait_armour.png) remains for future dialogue scenes.
Tests pass; sim win in 10; screenshot verified.


## M0 v0.5.3 — The Armour, Whole (Nov 6, 2026)
Craig, running v0.5.2: "The animated armor is cut off." Right — the wide
COVER crop clipped the helm's sides. Fix: no crop at all. The enemy panel
now holds a gilt-framed Panel (330x228) with the full portrait
aspect-fit/centred (KEEP_ASPECT_CENTERED); the whole figure is visible.
Enemy panel 356 -> 374, Way-Lantern to y=452. Bonus fix in the same pass:
the HOW IT PLAYS text outgrew its fixed label two versions ago and its
tail (incl. the relic bullet) was silently clipped — it now lives in a
ScrollContainer at 12px with tightened wording, so all five bullets are
reachable. Tests pass; sim win in 18; screenshot verified.


## M0 v0.5.2 — The Armour, Painted (Nov 6, 2026)
Craig asked for a picture of the Animated Armour, approved it, and said
"Put it in the game." Full portrait generated in the companions' painted
style (weathered steel/bronze, Vaelith sigils, amber eye-slit; original
1168x2176 in art-src/, installed resized 462x861 as
art/portraits/portrait_armour.png). The code-drawn GolemIcon is deleted;
the enemy panel now shows a wide top-anchored crop of the portrait
(helm + eye-slit, dramatic banner). Enemy panel grew 300 -> 356 tall;
Way-Lantern panel moved to y=434, help to y=530. Tests pass, sim clean.


## M0 v0.5.1 — Relic Forms (Nov 6, 2026)
Craig: "When a relic is created it should morph into something similar
with the same color and theme but more impressive." Generated one sheet
of six evolved forms keyed off the approved gem sheet (style reference):
flame-crown Ember, world-tree Leaf, rune monolith, halo-sun Dawn,
eclipse Shadow, spiked Doomshard core (art-src/...relics-sheet-v1...,
split by tools/split_key_relics.py — note the wide-cluster threshold is
640 there; the sun medallion split in two at 520). In game: relics now
render as their evolved art (relic_tex in _make_gem) with a slow
breathing pulse instead of the plain gold ring; blazing relics keep the
orange ring as the power marker. Birth is a morph: the gem twists down
to a point and bursts back as its relic form (_morph_to_relic). Probe
verified the full chain incl. a cascade firing a newborn relic for 24.


## M0 v0.5 — Relics & Runway Sound (Nov 6, 2026)
Two Craig-directed systems. (1) RELICS: board.gd encodes relics as
base+10 (base+20 = blazing, from a 5-match); find_matches treats them as
their base colour (3 new tests; 34 total pass). In main._resolve, each
group of 4+ leaves one stone behind as a gold-ringed, gently pulsing
Relic instead of popping it. A player match that catches a relic fires
its companion's signature, free: Ember Colossal Blow 16, Leaf Verdant
Renewal heal-all 8, Rune Detonation 12, Dawn Miracle heal-weakest 18 +
Ward 8, Shadow Assassinate 12 + poison, Shatter Doomshard doubles the
wave's Shatter damage; blazing multiplies effects x1.5. If the Armour
matches a relic it fizzles (Craig's pick over symmetric use). Verified by
scripted probe: 5-match -> blazing Ember relic -> trigger dealt 24.
(2) RUNWAY SOUND: the synthesized set is retired. New: Lyria-3-Pro
storybook battle theme (162s, folded into a seamless 157.5s OGG loop)
+ 11 Mirelo/default-model SFX (click, nomatch, match, shatter, spell,
heal, slam, hurt, victory, defeat, and a dedicated relic unleash).
Total Runway spend 29 credits (2,165 -> 2,136, inside the guardrail).
Raw MP3s in art-src/runway/. Sim: win in 13 turns, party untouched.


## M0 v0.4.1 — Armour 135 (Nov 5, 2026)
Craig's call on the v0.4 balance note: Animated Armour HP 115 -> 135
(new boss benchmark). Two sim samples at 135: wins in 10 and 14 turns
(run-to-run board variance is wide; the autopilot plays optimally, so
human pace will run longer). Zero script errors.


## M0 v0.4 — Party Pick (Nov 5, 2026)
Craig's two notes on v0.3.2: only 4 characters, and portrait heads were
cut off. Portraits: hero cards now show a top-anchored AtlasTexture region
(head and shoulders) in a 58x70 frame; cards grew to 124px. Party: Craig
chose a party-pick screen over a fixed bench. The game opens on CHOOSE
YOUR PARTY — five portrait cards (gold border = in, dimmed slate = stays),
click to swap, a bench-consequence warning line ("Without Edwin, nothing
contests the Armour's Mend..."), gold TO BATTLE tablet (disabled unless
exactly 4 picked). Default party Serra/Thal/Edwin/Pell, Bram benched.
The benched companion's colour leaves the spawn table: Board.active_weights
zeroes it and redistributes its share across the other four colours
(verified: Pell benched -> weights [22,21,21,0,20,13,3], zero Dawn gems).
All battle logic runs on the active party (damage targeting, heals,
weakest, wipe check, pools label, sim). A Party button beside Restart
reopens the screen (starting resets the fight). Sim with the default 4
wins in 14 turns — the 4-party board is denser in useful mana than the
old 5-hero test party, so the Armour may want an HP bump; Craig's call.


## M0 v0.3.2 — Tablet Skills (Nov 5, 2026)
Craig's direction: spell buttons should read as ancient tablets — light
gold while a spell is available, grayish slate once used/unavailable.
Implemented via the Button's own states: normal/hover/pressed styleboxes
are light gold (#dcba68 family, dark umber text), the disabled stylebox
is slate (#596069, pale text). Since _refresh already disables a spell
the moment it's unaffordable, hero-down, or not the player's moment, the
tablet flips gold/slate with no extra state. Verified with a charged-mana
screenshot: four heroes gold, Edwin (Rune 0) slate.


## M0 v0.3.1 — Softer Glow (Nov 5, 2026)
Craig's tuning note on v0.3: the match flash was overwhelming. The swell's
modulate peak dropped 1.9x -> 1.26x with a slight alpha dip (0.88), scale
1.22 -> 1.14, and each matched gem now gets a soft translucent halo bloom
(_glow: dot texture tinted by gem colour, alpha peaks 0.42, expands and
fades) behind it. Particle bursts softened too (9 motes, 70% alpha, slower,
longer-lived). Verified: 30/30 tests, sim wins in 17 turns, zero errors.


## M0 v0.3 — Animation Pass (Nov 5, 2026)
Craig asked how to get Puzzle Quest-style board animation; chose to design
the gem art first, then approved the set as-is. Seven painted gems in the
locked storybook style (sheet in art-src/, keyed splits in art/gems/):
Ember flame teardrop, Leaf emerald, Rune sapphire, Dawn sun disc, Shadow
crescent, Shatter cracked orb, Singing star (wild). Board view rewritten:
the Button grid is gone — each cell is a TextureRect gem node over a static
cell back. Swaps tween (0.17s); matches swell+glow, burst CPUParticles in
the gem's colour with floating "+N Colour" text, then pop; gravity is
computed per-gem (_compute_gravity) and animated with distance-scaled
falls, fresh gems dropping in from above the board; conversions morph in
place; Smoke Bomb/reshuffles fade out/in; HP bars tween; damage floats
over the Armour and hero cards. board.gd logic untouched — 30/30 tests
pass, animated sim wins in 20 turns with zero script errors.
Gotcha fixed during the build: TextureRect size must be set AFTER
expand_mode, or the size setter clamps to the texture's native size.

## M0 v0.2 (Nov 5, 2026) — DEPTH PACK — Craig's verdict on v0.1: "Was fun"; he picked depth over the Chapter 1 map
- **Third spell per hero, all board-benders:** Serra — Shield Bash (4 dmg + Daze: the Armour
  casts nothing next turn); Thal — Overgrow (4 Ember stones become Leaf, board resolves);
  Edwin — Transmute (3 stones become ★ wild); Pell — Blessing (heal weakest 6 + 5 Ward);
  Bram — Smoke Bomb (full board reshuffle, the escape hatch).
- **Way-Lantern item:** equippable toggle — +1 Dawn mana per Dawn match, +3 Dawn at battle
  start. First piece of loot, straight from Chapter 1's strongroom.
- **Sound, all synthesized in-house** (tools/make_audio.py, no external assets): a 24-second
  seamless ambient loop (Am–F–C–G pads + plucked melody) and 10 SFX — match (pitch rises with
  cascades), shatter, spell, heal, slam, hurt, victory/defeat stingers, UI click, no-match thud.
  Sound on/off button included.
- **Juice:** the Armour's panel flashes and shakes when it takes damage; hero cards flash
  when their hero is hit.
- Hero cards reworked for 3 spell buttons (smaller portraits).
- Verification: 30/30 board-logic tests pass; screenshot-verified; auto-sim re-run for balance.

## M0 v0.1 (Nov 5, 2026) — FIRST PLAYABLE
One battle, per the concept doc's Slice M0 spec: the party vs the Animated
Armour in the Entrance Hall.

- Shared 8x8 board, turn-based vs the enemy on the SAME board (Puzzle Quest rules).
- Test party = all 5 companions so every colour is in play (campaign will be leader + 3):
  Serra/Ember, Thal/Leaf, Edwin/Rune, Pell/Dawn, Bram/Shadow. 2 spells each,
  mana pooled by colour, casting is a free action.
- Stones: 5 mana colours + Shatter (direct damage) + Singing Stone (wild, ~3%).
  Match 4+ = extra turn. Dead boards reshuffle themselves.
- Enemy AI: scores every legal swap (values its Ember/Rune + Shatter, grabs
  extra turns), casts Slam (7 Ember, 8 dmg) and Mend (10 Rune, +12 HP) between moves.
  Serra draws 55% of Shatter hits; Pell/Thal heals and Serra's Ward keep the party up.
- Portraits reused from Ruins of Everwood Slice v1.0. Armour is a code-drawn icon for now.
- No sound, no map, no story scenes — M0 exists to answer one question: is the battle fun?

Verification:
- 30/30 headless board-logic tests pass (tests/test_board.gd), incl. a 200-turn soak.
- Automated full-battle sim (hint brain plays, `--m0-sim`): enemy HP 115 → 81 (turn 5)
  → 57 (turn 10) → 30 (turn 15), zero script errors; on pace for a win around turn 20.
  A human setting up Poison Shiv → Sneak Attack and saving for Arcane Nova should be faster.
- Screenshot-verified in-engine (builds/shot_m0.png during development).

Known tuning question for Craig: ~20 turns with brain-dead play — does a real
battle feel snappy or long? Enemy HP and Slam damage are one-line changes.
