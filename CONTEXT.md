# Happy Wheels — Build Context

> **Read this file to see what the agent is doing.** It is updated after every milestone.
> Last updated: final build — all milestones complete, smoke/flow tests passing.

## What this is
A from-scratch, gameplay-faithful recreation of **Happy Wheels** in **Godot 4.7 (2D)**.
All code and art are original. No assets are ripped from the original game.

- **Engine:** Godot 4.7.2 (installed at `~/Applications/Godot.app`)
- **Renderer:** GL Compatibility, 1280×720, 120 Hz physics
- **Art style:** gritty vector cartoon (SVG, imported natively by Godot)
- **Levels:** 5, data-driven from `levels/*.json`

## How to run
```bash
./run.sh
```
Or open the folder in Godot: `~/Applications/Godot.app/Contents/MacOS/Godot --path .`

**Download (macOS):** the standalone universal app is attached to the
[latest GitHub release](https://github.com/HockeyBoy123789/happywheels/releases/latest)
as `HappyWheels-PainEdition-macOS.zip`. Unzip, right-click the app → Open (the
build is ad-hoc signed, not notarized).

## Controls
| Action | Key |
|---|---|
| Throttle | → / D |
| Brake / reverse | ← / A |
| Lean forward | ↓ / S |
| Lean back | ↑ / W |
| Eject rider | Space |
| Restart | R |
| Pause | Esc |
| Toggle gore | G |

## Status board
| # | Milestone | Status |
|---|---|---|
| 0 | Project scaffold, context file, Godot install | ✅ done |
| 1 | Core loop: physics sandbox, camera, terrain builder | ✅ done |
| 2 | Bike rig + rider ragdoll + controls | ✅ done |
| 3 | Dismemberment, blood, death/win, HUD | ✅ done |
| 4 | Art pass (characters, hazards, backgrounds, UI) | ✅ done |
| 5 | Level 1 — Welcome to Pain | ✅ done |
| 6 | Levels 2–5 + level select + save | ✅ done |
| 7 | Audio, polish, smoke tests, README | ✅ done |
| 8 | Standalone macOS app + GitHub release | ✅ done |

## File map
```
project.godot          Godot project config
export_presets.cfg     macOS export preset (universal, ad-hoc signed)
run.sh                 one-command launcher (auto-imports on first run)
CONTEXT.md             this file
README.md              player-facing readme
docs/                  README screenshots
build/                 generated .app staging + release zip (gitignored)
art/                   hand-authored SVG art (rider, vehicles, hazards, terrain,
                       backgrounds, UI) + Bangers/Oswald fonts + OFL licences
audio/                 synthesized WAVs (engine, splat, crash, cannon, explosion,
                       win, click, music)
levels/                level_01.json … level_05.json
scenes/                main.tscn, game.tscn
src/
  global.gd            autoload: input map, save data, palette, level list, SFX
  main.gd              menu flow / scene switching / music
  game.gd              one level session (builder, player, camera, HUD)
  hud.gd               HUD, death/win/pause overlays
  blood.gd             pooled particles + persistent splats
  game_camera.gd       follow camera with trauma shake
  player/              vehicle.gd, rider.gd, limb.gd
  level/               level_builder.gd, background.gd, terrain.gdshader
  hazards/             saw, crusher, cannon, mine, crate, barrel, platform,
                       spikes, cannonball, finish, killzone
  ui/                  ui_kit.gd
tools/                 gen_art.py, gen_audio.py, build_macos.sh, make_icon.gd
tests/                 smoke.tscn, flow.tscn, shots.tscn, shot_one.tscn, scenario.tscn
```

## Architecture notes
- **Data-driven levels:** JSON holds ground strips, platforms, hazards, spawn and
  finish. `level_builder.gd` turns them into collision + visuals so the two never
  drift apart. Ground strips are filled to the bottom of the world; rising end
  segments act as launch ramps, which is how gaps are crossed (no jump button).
- **Ragdoll:** the rider is 10 separate `RigidBody2D` parts (torso, head, upper
  arms, forearms, thighs, shins) joined by breakable `PinJoint2D`s. Contact
  impulses above per-part thresholds snap joints and spray blood; the head is the
  lethal weak point.
- **Gore:** pooled GPU particles + persistent blood splat sprites (capped at 140
  for performance). Fully togglable at runtime.
- **Terrain:** every ground/platform polygon uses `terrain.gdshader`, which samples
  the SVG texture in world space (`MODEL_MATRIX`) so the aggregate/brick/plate
  pattern tiles instead of stretching. Upward-facing edges get a lit cap.
- **Audio:** all WAVs are synthesized by `tools/gen_audio.py` with the Python
  standard library. The 16-second music loop is built from partials that complete
  whole cycles, so it loops cleanly.
- **Save:** `user://happywheels.cfg` stores unlocks, best times, death counts and
  settings. Reset from Settings.

## Level design notes
- Gaps are 180–220 px with a 200 px / 60 px launch ramp before them and a lower
  landing on the far side, so both vehicles can clear them at speed.
- Level 1 teaches throttle + ramps. Level 2 adds saws, a crusher, cannons and
  moving platforms. Level 3 is the wheelchair in the sewers with acid pits.
  Level 4 is rooftop-to-rooftop with bottomless alleys. Level 5 chains every
  hazard type into a descending gauntlet.
- Pit floors under gaps carry spikes; some are covered by acid/lava volumes.
  A full-width killzone at y≈1750 catches anything that falls out of the world.

## Verification
- `tests/smoke.tscn` — builds all 5 levels, checks the rider has 10 parts, holds
  throttle for 2 s and confirms the vehicle actually moves. **Passing.**
- `tests/flow.tscn` — menu → level → pause → resume → restart → level select →
  settings → menu. **Passing.**
- `tests/shots.tscn` — rendered the menu and all five levels to `tests/out/`
  and visually reviewed them (terrain, parallax, vehicles, HUD, hazards).
- Death scenario rendered to `tests/out/scenario_death.png`: head pops off, blood
  particles/splats fire, overlay and restart buttons work.
- Final pass: removed dev-only debug scenes, reset save data to a fresh install,
  and re-ran smoke + flow after cleanup — both pass.
- **Packaging:** built a universal macOS `.app` with Godot 4.7.2 export templates,
  ad-hoc signed it, and verified the signature survives a zip round-trip. Ran the
  packaged app headlessly with a temporary smoke hook: it built level 1, spawned
  10 rider parts and drove from x=180 to x=1338. Published the source to GitHub and
  attached `HappyWheels-PainEdition-macOS.zip` to the v1.0.0 release.

## Build log
- **Start:** folder was empty. Verified macOS 27 / Apple M2 / 207 GB free.
  Downloaded Godot 4.7.2 macOS universal to `~/Applications`. Scaffolded project.
- **Art:** hand-authored rider/vehicle/hazard/UI SVGs; generated 6 tileable terrain
  textures, 15 parallax layers, menu background, vignette and logo emblem.
  Downloaded Bangers + Oswald (OFL) with licence files.
- **Code:** level builder, terrain shader, parallax background, BMX + wheelchair
  rigs, 10-body ragdoll with breakable joints, blood system, camera, HUD, menus,
  game session, 9 hazard types, save/settings/audio autoload.
- **Levels:** authored 5 JSON levels and tuned gaps/ramps after headless drive
  tests; fixed the terrain shader to sample world space (textures were flat),
  boosted texture contrast, and lightened surface caps.
- **Audio:** synthesized 9 WAVs, including a seamless 16 s ambient loop.
- **Polish:** gore/shake/sound/music toggles, UI click SFX, best times, unlocks,
  reset progress, README.
- **Final tests:** smoke ✅, flow ✅, screenshots reviewed ✅. Removed dev-only
  debug scenes. Save data reset so a fresh install starts at level 1.
