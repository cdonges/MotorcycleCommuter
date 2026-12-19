# Motorcycle Commuter plan

## Goal

Create a single-player, arcade-style motorcycle game for Windows, Linux,
macOS and Android. The player commutes from Ipswich, Queensland, to Brisbane
and back along the same fixed, compressed route each day. The route follows
the real roads from Collingwood Park to Newstead Park.

## Gameplay

### Daily commute

- Ride towards the morning sun on the way to work, and ride home at night.
- The outbound route starts on local streets with houses, continues onto a
  highway, and finishes in a commercial area. The return trip reverses it.
- Each leg should normally take 5-10 minutes. Compress the real route rather
  than reproducing its real-world travel time.
- Keep the road layout fixed, while varying traffic and police encounters.
- Use Queensland-style signs and road markings, and drive on the left.

### Riding

- Favour responsive, forgiving arcade handling over simulation.
- Start the player on a 250 cc motorcycle. Allow upgrades to 600 cc and
  then 1,000 cc (1 L) as the player earns money.
- Post limits in km/h: 40-60 on local roads and 80-100 on highways.
- Allow speeding. Passing a patrol well over the limit starts a police
  chase: stopping pays the fine, outrunning the police avoids it, and being
  caught evading doubles it. Police motorcycles are faster than police cars.
- Allow the player to ride between lanes of cars.
- Support keyboard and controller on desktop, and touch controls on Android.

### Money and crashes

- Pay one wage on getting home from a round trip without a crash.
- Deduct money for crashes and police fines.
- On death, return to the start.
- Initial balancing proposal: a non-fatal crash restarts the current leg and
  cancels that day's clean-trip wage. A fatal crash restarts the day at home;
  previously earned money and upgrades remain, after the crash penalty.
  Money cannot go below zero. Tune wages, costs and detection through testing.

## Persistence

Store settings and game progress in a local SQLite database in Godot's
writable user-data directory, including money, owned and unlocked bikes,
commute state, and audio, display and control settings. Use transactions for
financial changes and purchases, version the schema, and report save errors.
Check persistence on every target, including inside the Flatpak sandbox.

## Tools

| Purpose | Recommendation |
| --- | --- |
| Engine | Godot 4 Standard and GDScript |
| SQLite | godot-sqlite GDExtension, with compatible binaries for each target |
| Models | Blender; use stylised, low-poly assets |
| Audio | Audacity |
| Source control and builds | Git and GitHub Actions |
| Packaging | NSIS, AppImage tooling, Flatpak Builder, macOS DMG tools and Android SDK tools |

Pin engine, export templates, extension and build-tool versions. Keep
third-party licence notices alongside their dependencies. Test extension
loading on each supported architecture.

## Build and release

Use [cdonges/MotorcycleCommuter](https://github.com/cdonges/MotorcycleCommuter)
for source and release automation. GitHub Actions should test and build on
pull requests and publish versioned artifacts on release tags.

| Platform | Planned distribution |
| --- | --- |
| Windows | NSIS `.exe` installer |
| Linux | AppImage and a signed, updateable Flatpak repository |
| macOS | `.dmg` containing the application |
| Android | Signed `.apk` |

Store signing credentials in GitHub Secrets, inaccessible to untrusted pull
request builds. Plan for Android release signing and macOS code signing and
notarisation; unsigned builds may produce operating-system warnings.
Install, launch, save and reload on each platform as a release check.

### GitHub-hosted Flatpak repository

Publish the repository using GitHub Pages from this same GitHub repository.
The planned repository descriptor is
`https://cdonges.github.io/MotorcycleCommuter/motorcycle-commuter.flatpakrepo`
and the proposed application ID is `io.github.cdonges.MotorcycleCommuter`.

On release, restore the previous repository state, build and add the new
version, sign it with a GPG key held in GitHub Secrets, generate update
metadata and static deltas, and publish it. Include the public key in the
descriptor. Test installation and updates using the published repository.
Provide the runtime through a configured Flatpak remote and keep sandbox
permissions minimal. Monitor GitHub Pages storage and bandwidth limits.

## Licence

Dedicate original code and assets under CC0 1.0. Contributors must have the
rights to make that dedication. Third-party dependencies and assets retain
their own licences and required notices; check asset provenance before use.
CC0 does not grant patent or trademark rights.

## Milestones

1. **Prototype:** controls, traffic and a simplified playable round trip.
2. **Route:** fixed environment, Queensland-style signage, day and night,
   Android input and 5-10-minute legs.
3. **Progression:** crashes, death, police fines, wages, upgrades and SQLite.
4. **Distribution:** automated platform builds, installers and Flatpak updates.
5. **Polish:** audio, accessibility, balancing and performance.

## Acceptance checks

- Each direction follows the same route and normally takes 5-10 minutes.
- A crash-free round trip earns money; crashes and fines deduct money.
- Death returns the player to the start, and all three bikes can be unlocked.
- Settings and progress survive restarting the game on all four platforms.
- GitHub Actions produces the listed installers and publishes an updateable
  Flatpak repository; installation and updates work on representative devices.

The current implementation is an early prototype; see the README for its
actual features and limitations.
