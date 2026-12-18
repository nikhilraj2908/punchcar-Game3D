# Punch Car Royale 3D — Web-inspired Godot update

## Open and run
1. Extract the **complete project** ZIP to a new folder. Do not overwrite your original backup.
2. Open Godot and choose Import, selecting this folder's project.godot.
3. Let Godot finish importing the GLB files. Press F5.
4. Choose a complete vehicle preset in the 3D garage or customize chassis, paint, wheels, glove and nitro.
5. Choose a mode, number of bots and camera. Select Enter 12-Gate Arena.

The project retains the desktop/mobile landscape layout. It uses the Mobile renderer by default. Godot 4.8 was the version available for automated verification; 4.3/4.7 compatibility and physical Android FPS should be tested on your devices.

## Controls
- W / Up: accelerate
- S / Down: reverse
- A / D or Left / Right: steer relative to the car
- Space (hold): rapid spring punch
- E: activate held power
- C: cycle Smash, Action and elevated ISO camera
- M: mute/unmute
- T: cycle powers for testing
- Touch: steer with left joystick, reverse, punch and power with right-side/bottom controls.
- Auto-drive may be disabled in the garage.

## Reference game alignment
- 12 numbered gate spawns, 5 plasma pits, a diagonal overpass with corrected ramp orientations, boost pads, tire stacks, breakable crates, and 12 mystery/power gift boxes.
- Three modes: Blitz (180s), 10-Kill Race (420s cap), and Last Car Standing (240s, no respawns). Final 30s of Blitz accelerates box respawns.
- Web-style ring-out scoring, rapid repeatable directional punches, 360-degree shockwaves, real spring extension and wheel steering/spin.
- Independently timed powers: Trap Circle, Tyre Jam, Pit Hover, Punch Lock, Giant Glove, 360 Punch, Iron Shield, Bulldozer, Drone Punch. Effects last 10 seconds. The power boxes have individual colors and labels.
- Local user spawns at the south-center gate and has an exclusive cyan ring, fixed-size screen-space YOU marker, and prominent radar point. The marker remains upright as the car or camera rotates.
- Spawn protection, 2.5s respawns, knockout credit, leaderboard, results, replay and game reset. Survival mode spectates remaining competitors when eliminated.
- Six selectable complete car presets plus separate chassis/paint/wheel/glove customization. Models are original stylized arcade designs inspired by the earlier 2D fleet and selected icon, not photogrammetric replicas.

## Files
- assets/models/: four modular chassis GLBs, off-road/slick wheel GLBs, normal/spiked boxing-glove GLBs. The game loads these from Kart3D.gd with independent wheel pivots, material overrides and extendable spring/glove.
- assets/models/fleet/: six standalone assembled GLBs with materials and separate named chassis, four wheel nodes, spring and glove. They are also supplied in the separate model ZIP.
- scenes/: original Godot scene structure, cleaned and updated.
- scripts/: game configuration, garage, arena, kart, HUD, match, sound.
- tools/build_cars.py: original Blender geometry generator. To recreate assets, run Blender 4.x in background with the project and standalone output paths:
  blender -b -t 4 -P tools/build_cars.py -- . assets/models/fleet
- tests/SmokeTest.tscn and tests/smoke_test.gd: automated test suite.
- TEST_RESULTS.txt: latest automated test output.

## Model conventions
Godot/glTF: Y-up, forward -Z, right +X, ground at local Y=0. Body length about 4.4–5.0 units; wheel centers Y=0.72, wheelbase ~3.04 units. PBR material colors are embedded; no external texture dependencies. Standalone GLBs have a static glove/spring, not skeletal animation. Godot assembles and animates modular components at runtime.

## Verification / scope
The Godot project was imported and run headlessly in Godot 4.8. Automated checks include model loading/recoloring, wheel/glove assembly, 12 gates/5 pits/12 boxes, countdown, local player ring, directional and rear rejection, 360 punch, shield response, all nine power activations and independent timers, trap, debuffs, hover, owner immunity, ring-out score, respawn and results/reset. A 12-car headless match was also run. The standalone fleet preview uses actual exported GLBs rendered in Blender.
Headless testing cannot establish visual frame rate, mobile GPU compatibility, actual audio playback, or multi-touch on physical hardware. The game remains local player versus bots, as in the supplied web version; this update does not introduce LAN networking, online accounts, or additional arena themes. Full web feature/visual parity is not claimed.
