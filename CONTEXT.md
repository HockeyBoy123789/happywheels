# Happy Wheels — Build Context

> **Read this file to see what the agent is doing.** It is updated after every milestone.
> Last updated: playability pass — 8 levels, working lean controls, muscle pose
> physics, forgiving ramp/crate/platform tuning, performance headroom.

## What this is
A from-scratch, gameplay-faithful recreation of **Happy Wheels** in **Godot 4.7 (2D)**.
All code and art are original. No assets are ripped from the original game.

- **Engine:** Godot 4.7.2 (installed at `~/Applications/Godot.app`)
- **Renderer:** GL Compatibility, 1280×720, 120 Hz physics
- **Art style:** gritty vector cartoon (SVG, imported natively by Godot)
- **Levels:** 8, data-driven from `levels/*.json`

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
| 9 | Bug-fix pass: eject, high-jump sky, compact death UI | ✅ done |
| 10 | Playability: lean controls, muscles, forgiving levels, 8 levels, perf | ✅ done |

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
levels/                level_01.json … level_08.json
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
tests/                 smoke.tscn, flow.tscn, autorun.tscn, lean.tscn,
                       scenario.tscn, menu_shot.tscn, shots.tscn, shot_one.tscn
```

## Architecture notes
- **Data-driven levels:** JSON holds ground strips, platforms, hazards, spawn and
  finish. `level_builder.gd` turns them into collision + visuals so the two never
  drift apart. Ground strips are filled to the bottom of the world; rising end
  segments act as launch ramps, which is how gaps are crossed (no jump button).
- **Ragdoll + muscles:** the rider is 10 separate `RigidBody2D` parts (torso,
  head, upper arms, forearms, thighs, shins) joined by breakable `PinJoint2D`s.
  Contact impulses above per-part thresholds snap joints and spray blood; the head
  is the lethal weak point. Angular PD springs per bone hold the riding pose while
  alive, briefly go slack after a hard impact, and switch off completely on death or
  eject. **Space/eject only removes the joints that tie the rider to the bike** —
  the rider's own skeleton stays intact and is launched as one articulated body,
  so it no longer explodes into loose limbs the instant you press Space.
- **Lean control:** ↓/S and ↑/W drive the chassis toward a target angular velocity
  (not a constant torque). Forward lean gets a small feed-forward shove so it can
  lift the rear wheel; releasing both keys applies a strong righting spring that
  keeps the bike flat on ramps. This makes both directions responsive without
  instantly flipping the bike.
- **Camera / backdrop:** the follow camera eases toward the ground when the rider
  flies high and zooms out (down to ~0.58×) so the level stays in frame. A
  screen-space clamp keeps the rider from leaving the top of the view while the
  zoom is still easing out. The sky layer is screen-fixed vertically
  (`motion_scale.y = 0`), so high jumps can never reveal empty space above the
  scenery; the treeline layers keep normal parallax.
- **Performance:** MSAA 2D is off, physics is capped at 4 steps/frame, the HUD timer
  refreshes at 20 Hz, engine audio at 12.5 Hz, blood pools are small, splats are
  capped at 96 and reused, particles run at a fixed 30 fps, and post-death impact
  sprays are disabled. Pause freezes the world (`PROCESS_MODE_PAUSABLE`) instead of
  only dimming the screen.
- **Death UI:** death does **not** open a full-screen modal. A compact banner at
  the bottom centre shows the cause and `PRESS R TO RESTART`, leaving the ragdoll
  and gore fully visible. `R` restarts immediately; there is no auto-restart.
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
- Eight levels: Welcome to Pain, Construction Site, Sewer Slide, Rooftop Rush,
  The Meat Grinder, Junkyard Jaunt, Canal Crawl and Sunset Spiral.
- Level 1 is now a true tutorial: no crates or barrels, slightly shorter gaps, and
  only the spike pits as hazards. It can be finished by a throttle-only test bot.
- The builder adds a 64×30 px landing ramp before each main ground strip and a
  70 px flat launch lip after every upward-sloping take-off. Together these prevent
  the rear wheel snagging on the far lip and the frame balancing on the near lip,
  which were the two main sources of "stuck" frustration.
- Moving platforms are placed flush with the approach ground (top within a few
  pixels of the ramp top) so they act as ferries instead of head-height clotheslines.
- Crate contacts are no longer instant death: only a genuinely falling crate
  (downward speed > 240 px/s) crushes a limb. Bumping a resting crate just shoves
  the rider and plays a thud.
- First saws sit 250–350 px beyond each landing and are slightly smaller, giving
  players reaction room. Pit floors under gaps carry spikes; some are covered by
  acid/lava volumes. A full-width killzone at y≈1750 catches anything that falls out.

## Verification
- `tests/smoke.tscn` — builds all 8 levels, checks the rider has 10 parts, holds
  throttle for 2 s and confirms the vehicle actually moves. **Passing.**
- `tests/flow.tscn` — menu → level → pause → resume → restart → level select →
  settings → menu, plus a pause-freeze assertion. **Passing.**
- `tests/autorun.tscn` — drives every level with a simple throttle/counter-steer
  bot. With hazards removed it finishes all 8 levels; with hazards enabled it
  finishes level 1 and dies only at the first saw in later levels (expected).
  **Passing.**
- `tests/lean.tscn` — confirms forward lean pitches the chassis to ~+0.62 rad and
  backward lean to ~-0.32 rad from rest. **Passing.**
- `tests/menu_shot.tscn` — rendered `tests/out/level_select.png`: all 8 cards fit
  in a 4×2 grid at 1280×720.
- Death scenario rendered to `tests/out/scenario_death_1.png`: head pops off, blood
  particles/splats fire, compact banner shows cause + `PRESS R TO RESTART` while
  the gore stays visible.
- High-jump scenario rendered to `tests/out/scenario_high_1.png`: the screen stays
  covered by sky/terrain, the camera zooms out and clamps the rider into view.
- Eject scenario rendered to `tests/out/scenario_eject_1.png` and asserted in the
  smoke test: all 10 rider parts remain present and unbroken immediately after
  Space.
- Death benchmark: p50 1.9 ms, p99 6.7 ms (≈150 fps), worst 20.5 ms on Apple M2.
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
- **Playability pass:** added per-bone muscle springs, rewrote lean as an angular
  velocity servo with feed-forward, made crates non-lethal on contact, added
  landing ramps/flat lips in the level builder, lowered and aligned moving
  platforms, removed level-1 crates/barrel, pushed first saws back, added levels
  6–8, replaced the level-select row with a 4×2 grid, and clamped the high-jump
  camera so the rider stays visible. Added `tests/autorun.tscn` (geometry-bot run)
  and `tests/lean.tscn`. Smoke ✅ (8 levels), flow ✅, autorun clean ✅ (8/8),
  menu/death/high/eject screenshots reviewed ✅.
