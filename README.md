# Motorcycle Commuter

An arcade motorcycle commute from Collingwood Park, Ipswich, to Newstead,
Brisbane, and back.

## Status

This is an early, single-player prototype. It has a start menu, a
3D motorcycle, rider, traffic and houses, with crashes, a daytime trip to
work and a nighttime trip home.
The route follows the real roads, compressed from 34.6 km to 7.5 km per leg;
riding near the posted limits should take roughly 5-10 minutes each way. It runs
from Eagle Street near O'Connell Family Park along Collingwood Drive to the
Ipswich Motorway, Centenary Motorway, Western Freeway, Legacy Way tunnel and
Inner City Bypass, then through Bowen Hills to Newstead Park. Corners, compass
directions, road names and speed limits come from OpenStreetMap. Motorway
straights are shortened the most, interchanges are simplified, the ground is
flat, and the buildings are invented. The return leg uses the same roads.
Local streets have 20 stylised house designs, including raised homes,
verandas and several roof types. Houses beyond 350 m are hidden to reduce
rendering work, and the bottom-mounted rear-view mirrors use a lower
render resolution and update at up to 30 frames per second.
The motorways have gentle bends, four exits and a seeded selection of 20
industrial building designs. The selection stays the same on each ride.
Roads, grass, walls and roofs use procedural shader materials, and the sky,
sun, shadows, haze and distant ranges turn with the route. Eucalypts, fences,
power lines, parked cars and signs line the roads; these are visual only and
cannot be hit. At night the bike uses its headlight, and street lights, house
windows and vehicle lights glow. The game uses the Compatibility renderer so it
can also run on Android, where tree density, anti-aliasing and shadows are reduced.

Speeding past a patrol starts a police chase, a crash-free round trip earns a wage,
and two faster motorcycles can be bought; see [Money, police and motorcycles](#money-police-and-motorcycles).
It does **not** yet have settings or fatal crashes.
The traffic and roadside scenery are placeholders.

## Screenshots

| Start menu | Highway riding |
| --- | --- |
| ![Motorcycle Commuter start menu](assets/screenshots/menu.png) | ![Motorcycle Commuter highway ride](assets/screenshots/highway.png) |

The start menu and an outbound ride on the Western Freeway.

## Run

1. Install the standard (non-.NET) edition of Godot 4.8.
2. Open this folder as a project in Godot.
3. Run the project with F6 or F5.

Select **New game** to ride, **Load game** to restore the saved commute, or
**Help** to see the controls. The prototype saves progress every 10 seconds,
after crashes and leg completion, and when opening the menu. Traffic is reset
when loading. Starting a new game replaces the save after confirmation.
Progress, money and owned motorcycles are stored in `commute.sqlite` in Godot's user-data directory. An
existing prototype `commute-save.json` is imported when loaded and retained
as a backup. Once imported, the SQLite save takes precedence. Saving errors
are shown in the game. Settings do not exist yet; a settings table is reserved
in the database for future use.

The project uses godot-sqlite v4.9 from `addons/godot-sqlite`. Its bundled
native libraries cover Windows and Linux x86-64, macOS, and Android arm64 and
x86-64; other architectures require compatible builds of the extension.
Open the project in Godot to import the addon before running from the command
line.

The original motorcycle, riders, car, police vehicles, ambulance and tree models were generated with Blender;
their source is `tools/generate_models.py`. To regenerate them, run
`blender --background --python tools/generate_models.py` and reimport the
project in Godot. Houses, trucks, trees,
poles, fences and signs are generated procedurally at runtime, using the shaders
in `src/shaders` and the materials in `src/surfaces.gd`. The Blender tree model
is currently unused.
The splash screen shown while the game loads is drawn in
`tools/splash/splash.svg`. After editing it, regenerate
`assets/splash/splash.png` with
`godot --headless --path . --script res://tools/splash/generate_splash.gd`.
Engine, braking and crash effects are synthesised by the game. The engine
revs change as gears shift automatically when accelerating or slowing down.
Use W/Up to accelerate, S/Down to brake, and A/D or Left/Right to steer.
On Android, use the on-screen controls. R restarts the commute; Escape or
the on-screen Menu button opens the menu, where you can resume the ride.
Cheat codes (keyboard only, typed while riding): `highway` skips to just before
the highway on-ramp on the current leg. `invincible` lets you ride through
traffic without crashing until you type it again or close the game.
The outbound trip starts in the house driveway: steer right onto the street.
The bike accelerates quickly and can reach 130 km/h; riding above the limits
will shorten the trip.
The residential route includes several right-angle changes of direction.
The bike follows the fixed route through corners automatically; follow the
turn guidance while steering within the carriageway. The signed on-ramp
automatically follows the route into the highway's left lane in either direction.
Steer left onto a
signposted highway exit to take its frontage road and rejoin the highway.
You can cross into oncoming lanes, including across the highway median.
Cars, motorcycles and trucks share the road. The highway is busier than
local streets, and on some trips part of it slows to a crawl; you can ride
through the gap between the two right-hand lanes. Traffic stops for red lights,
while cross traffic travels through the junction;
colliding with either can cause a crash. Running a red light is not fined.
At work and at home, the bike is parked and the rider walks into the building.
Press Space or Enter, or tap on Android, to skip this scene.
After a crash, the wrecked bike and fallen rider remain visible for eight
seconds while an ambulance arrives with its siren on, collects the rider and
drives off, before the current leg restarts.

### Money, police and motorcycles

- **Wage:** getting home after a round trip with no crashes pays $300, once. Each
  crash costs $100 in repairs. Money never goes below $0.
- **Police:** a leg has no patrol about half the time, one 35% of the time
  and two 15% of the time, each in a car or on a motorcycle. They wait on the
  verge or the motorway shoulder, where you can see them from a distance. Passing one more than 10 km/h over the limit
  starts a chase, and the fine depends on your speed at that moment: $50 (up to
  20 km/h over), $100 (up to 40) or $200. The siren sounds and the patrol
  comes after you. A car reaches 140 km/h. A motorcycle accelerates harder and
  reaches 175 km/h: a 250 cc cannot outrun it, a 600 cc only just can when
  ridden flat out, and a 1 L can leave it behind.
  - Stop (below 5 km/h) once it is within 12 m to pay the fine. The ride then
    pauses for three seconds.
  - Keep going with the police within 12 m for four seconds, reach work or
    home mid-chase, or restart the commute mid-chase, and the fine doubles.
  - Lose them to escape: get 250 m ahead, or stay out of their reach for
    30 seconds.
    A crash ends the chase and costs only the repairs.
- **Motorcycles:** from the menu, open **Motorcycles** to buy the 600 cc ($900,
  170 km/h) and then the 1 L ($1,800, 210 km/h), and to switch between the bikes
  you own. The starting 250 cc reaches 130 km/h. Faster bikes accelerate harder
  and have a larger speedometer. Bikes cannot be changed during a chase.
- **Days:** R, or **Restart commute** in the menu (**Next day** once you are
  home), starts a new commute and keeps your money and bikes. **New game** erases
  both after confirmation, then shows the motorcycle in each paint to choose from (red,
  blue, yellow, green, orange, white, black or purple), which every bike you buy
  keeps.

The save format is now version 3. Older saves are upgraded when they are first
loaded and start with the red paint (and, from version 1, no money and the 250 cc).
Older builds of the game cannot open the upgraded save, so keep a copy of
`commute.sqlite` if you want to go back.

### Debug in VS Code

Install the [Godot Tools extension](https://marketplace.visualstudio.com/items?itemName=geequlim.godot-tools)
and set `godotTools.editorPath.godot4` to your Godot executable. Open this
project folder in VS Code, select **Launch Motorcycle Commuter** in Run and
Debug, and press F5.

Run the prototype checks from a terminal with:

```text
godot --headless --path . --script res://tests/prototype_test.gd
```

## Builds

GitHub Actions runs the prototype checks and exports the game for every push to
`main` and every pull request; see [build.yml](.github/workflows/build.yml).
Download a released build from the
[Releases page](https://github.com/cdonges/MotorcycleCommuter/releases), or the
latest development build from a run on the Actions tab:

- **Windows** (x86-64): run `MotorcycleCommuter-windows-installer.exe`, or
  extract the zip and run `MotorcycleCommuter.exe`.
- **Linux** (x86-64): extract the archive and run `MotorcycleCommuter.x86_64`.
- **macOS** (Intel and Apple silicon): open `MotorcycleCommuter-macos.dmg`, or
  extract the zip and open the app. It is not
  notarised, so macOS blocks it until you allow it in Privacy & Security.
- **Android** (arm64 and x86-64): install the APK. It is a debug build signed with
  a temporary key, so uninstall the previous build first; this deletes its save.

The Windows build is not signed either, so Windows may show a warning.
The same presets in `export_presets.cfg` can be used from Project > Export in
Godot once its export templates are installed.

## Install with Flatpak (Linux)

1. [Install Flatpak](https://flatpak.org/setup/) if your distribution does not
   include it.
2. Add Flathub, which provides the shared runtime, and the game's repository:

   ```bash
   flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
   flatpak remote-add --user --if-not-exists motorcycle-commuter https://cdonges.github.io/MotorcycleCommuter/motorcycle-commuter.flatpakrepo
   ```

3. Install and start the game:

   ```bash
   flatpak install --user motorcycle-commuter io.github.cdonges.MotorcycleCommuter
   flatpak run io.github.cdonges.MotorcycleCommuter
   ```

To update or remove it:

```bash
flatpak update --user io.github.cdonges.MotorcycleCommuter
flatpak uninstall --user io.github.cdonges.MotorcycleCommuter
```

The Flatpak keeps its own save, separate from other Linux builds. Uninstalling
keeps the save unless you add `--delete-data`.

### Publish a release

Pushing a version tag runs [release.yml](.github/workflows/release.yml), which
tests and builds the game, attaches the builds to a GitHub release, signs the
Flatpak and publishes it to GitHub Pages:

```bash
git tag v0.1.1
git push origin v0.1.1
```

Use a higher version each time. The repository keeps the newest version and the
four before it. Before the first release, in the GitHub repository settings:

1. Under **Pages**, set the source to **GitHub Actions**.
2. Under **Environments > github-pages**, allow deployments from `v*` tags and
   add a secret named `FLATPAK_GPG_PRIVATE_KEY` holding the ASCII-armoured private
   signing key, which must have no passphrase. Keep a backup: without this key,
   players must add the repository again to receive updates.

## Planned features

- Fatal crashes, which restart the day at home after a larger penalty.
- SQLite persistence for future game settings.
- Signed builds for Windows, macOS and Android.
- Linux AppImage.

See the [full game plan](PLAN.md) for gameplay, tooling and release details.

## Licence

Original project content is dedicated under [CC0 1.0](LICENSE).
The route in `src/route_map.gd` is derived from map data
© [OpenStreetMap contributors](https://www.openstreetmap.org/copyright) and is
available under the [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/).
Keep that credit, which is also shown in the game's Help.
The [godot-sqlite addon](addons/godot-sqlite/LICENSE.md) is MIT-licensed and
retains its own licence.
