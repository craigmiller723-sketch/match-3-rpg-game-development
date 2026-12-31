# Everwood: Singing Stones

A match-3 fantasy RPG made in **Godot 4.7**. You match singing stones to charge your heroes' spells, travel a chapter map with skirmishes and road events, and beat bosses that each have their own trick. Current version: **v4.23**.

## Layout

| Path | What it is |
|---|---|
| `project.godot`, `scenes/`, `scripts/` | The game. Open the folder in Godot 4.7. |
| `art/` | In-game art, audio and fonts. |
| `art-src/` | Source sheets and audio (SpriteCook / ElevenLabs) that the `tools/` scripts slice into `art/`. |
| `tests/` | Headless tests, run with `godot --headless --path . --script tests/test_board.gd`. |
| `tools/` | Python helpers for art slicing, audio and the difficulty sweep. |
| `export_presets.cfg` | Web, Windows and macOS export presets. Output goes to `builds/`, which is not tracked. |
| `BUILD_NOTES.md` | Version-by-version design and build notes. |
| `marketing/` | itch.io page kit, YouTube thumbnail and description, and the TikTok video and caption. |

Built-in self-checks: `godot --headless --path . -- --sound-check` (also `--save-test`, `--event-check`, `--map-click-check`, `--m5-flow-check`).

The full YouTube gameplay video (130 MB) is larger than GitHub's 100 MB file limit, so it is not in the repository.
