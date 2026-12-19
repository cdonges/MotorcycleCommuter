# Agent guidance

## Project

Motorcycle Commuter is an arcade-style Godot 4.8 Standard game written in
GDScript. The fixed route runs from Ipswich to Brisbane and back, with
left-hand traffic, Queensland-style signage and speeds in km/h. See
[README.md](README.md) for the current prototype and [PLAN.md](PLAN.md) for
planned features; do not assume planned features already exist.

## Code and assets

- `src/game.gd` handles gameplay, traffic, menus and the HUD.
- `src/police.gd` holds the patrol cars and motorcycles and the chase; `game.gd` owns the money,
  fines, wages and the bike table.
- `src/route.gd` builds the route, intersections, ramps and scenery;
  `src/models.gd` and `src/sounds.gd` generate procedural assets.
- `src/surfaces.gd` and `src/shaders/` provide the shared textures and materials.
  The world moves past a fixed camera, so ground shaders map textures in route space.
- `src/save_game.gd` persists progress with godot-sqlite. Preserve existing
  saves and the legacy JSON migration when changing persistence; surface
  save and load failures to the player.
- Keep the route consistent between rides and check changes in both travel
  directions. Preserve mobile controls and consider rendering performance.
- Original project content is CC0. Preserve the MIT licence and notices for
  `addons/godot-sqlite` and respect the licences of any additional assets.
  Blender-generated models can be regenerated with `tools/generate_models.py`.

## Validation

Open the project in Godot first to import assets and the SQLite extension.
Run the prototype regression checks from the project root:

```text
godot --headless --path . --script res://tests/prototype_test.gd
```

The suite should exit with code 0 and print `Prototype checks passed.` Its
save-error tests deliberately log SQLite errors. Add focused regression cases
for behavioural changes using `MethodUnderTest_Scenario_ExpectedResult` names.
Headless tests do not verify visual appearance, sound quality or frame rate;
check those interactively when practical.
