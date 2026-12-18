# Punch Car Royale 3D | Gameplay arena and HUD asset manifest

This is the gameplay presentation update for the **Reference Garage + Match Setup** edition. The updated scene is real-time 3D Godot geometry, not a flat screenshot or a menu-only image.

## Required changed/new scripts
| File | Responsibility |
| --- | --- |
| scripts/arena_3d.gd | Original game arena, collision shapes, 12 gates, diagonal bridge, spawns, pickups, pits, traps; connects new visual geometry and materials. |
| scripts/arena_visuals.gd | New visual-only procedural 3D environment: segmented wall armor, lights, cyber terraces and display, rooftop skyline, glacier crystals, volcano crags, floodlight banks, pit shafts, bridge details. |
| scripts/hud_3d.gd | Updated functional combat HUD: radar, timer/score, leaderboard/toasts, speed/HP, keyboard and touch, actual tactical powers, upright YOU indicator and results. |
| scripts/gameplay_hud_skin.gd | New shared cyan/amber HUD styling, control rims, typography, combat icon drawing; reuses existing match-setup button treatment. |

## Newly generated art (separate files, not a baked UI)
| File | Responsibility |
| --- | --- |
| assets/gameplay/arena/floor_cyber.png | Weathered dark-blue metal plates with bolts. |
| assets/gameplay/arena/floor_rooftop.png | Weathered rooftop asphalt/concrete pavers. |
| assets/gameplay/arena/floor_glacier.png | Blue glacial ice surface. |
| assets/gameplay/arena/floor_volcano.png | Cracked volcanic basalt surface. |
| assets/gameplay/arena/arena_floor.gdshader | World-space PBR surface mapping and visually recessed static pit openings. |
| assets/gameplay/arena/plasma_core.gdshader | Animated emissive plasma core at bottom of permanent pit shafts. |
| assets/gameplay/hud/icon_punch.png | Transparent red spring boxing glove. |
| assets/gameplay/hud/icon_power.png | Transparent cyan lightning bolt. |
| assets/gameplay/hud/icon_reverse.png | Transparent amber reverse arrow. |

Each PNG and shader is a separately named editable asset. Godot regenerates .import outputs on project import; .uid and .import descriptors are provided. The arenas' individual 3D geometry is constructed by GDScript from BoxMesh, CylinderMesh, TorusMesh and MultiMesh resources, rather than new standalone GLBs.

## Existing dependencies retained in full project
- scenes/Arena3D.tscn, scenes/HUD3D.tscn, scenes/Match3D.tscn: existing scene entry points, unchanged.
- scripts/match_3d.gd, scripts/kart_3d.gd, scripts/game_config.gd: existing rules, camera, car animation/punching, settings, AI and localization names, unchanged.
- scripts/match_skin.gd, scripts/menu_style.gd, scripts/garage_skin.gd: shared UI skin and existing menu styling.
- assets/ui/garage/GarageBold.ttf, assets/ui/MenuRegular.ttf: typefaces used by HUD.
- assets/models/: all previous modular car models and six assembled fleet GLBs.
- scenes/Loading3D.tscn, scenes/Lobby3D.tscn, scripts/loading_3d.gd, scripts/lobby_3d.gd and assets/ui/: previous loading screen, live garage, match setup and art.

## Visual theme differences
- Cyber Colosseum: metal floor, stepped stadium terraces, cyan rail strips, amber hazard lights and jumbotron.
- Rooftop: concrete surface, skyscrapers with cyan and magenta windows and matching perimeter trim.
- Ice Glacier: blue ice surface and faceted glacier formations, cool trim.
- Volcano: basalt surface, jagged surrounding rock, glowing lava fissures and distant volcano, warm perimeter trim.

All four retain the existing rectangular playable bounds, pit locations, hazard behavior, 12 gates, diagonal overpass, speed pads and pickups. Recessed static pits are a shader/mesh presentation effect; hazard logic and original floor collision remain as before. Temporary trap circles remain surface effects. No network or physics changes are introduced.

## Tests
- tests/GameplayVisualTest.tscn and tests/gameplay_visual_test.gd: four distinct environment setups, runtime materials, collision/game object preservation, trap presentation, native HUD, HP, touch press/release and power use.
- tests/SmokeTest.tscn and tests/UISmokeTest.tscn: retained tests for combat and menu integration.
- TEST_RESULTS.txt: actual headless verification output.

## Installation
Complete project: extract into a new folder, import project.godot in Godot and press F5.
Gameplay-only patch: for the preceding Reference Garage + Match Setup build only; back up your project and merge the scripts/, assets/gameplay/, tests/, and documentation in this ZIP into the existing project root. Do not delete existing assets, scenes, or UI scripts. Let Godot reimport resources. The complete archive is the recommended installation when the existing code version is uncertain.
