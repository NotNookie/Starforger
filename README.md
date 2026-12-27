# Star Forger

Constellations walk into your shop and ask for weapons. Forge the weapon, connect the stars to give it its power, and get paid.

A 2D game made in **Godot 4.4**, for the browser and Windows.

## Open the project

1. Get **Godot 4.4 stable, standard version** (not .NET). Everyone must use the same version, because newer ones rewrite project files.
2. Open Godot, choose Import, and pick `project.godot` in this folder.
3. Press **F5** to play.
4. Hear only music? The sound effects may not be on GitHub. [Get them here](docs/ASSET_GUIDE.md#get-the-sound-effects-first).

The full loop is playable now with placeholder shapes instead of art.

## Where to look

| I want to... | Read |
|---|---|
| Know what the game is | [Game design](docs/GAME_DESIGN.md) |
| Know my part and how we share work | [Team guide](docs/TEAM_GUIDE.md) |
| Add art, music or sounds | [Asset guide](docs/ASSET_GUIDE.md) |
| Add a customer, order, material or weapon | [Adding content](docs/ADDING_CONTENT.md) |
| Write code | [Architecture](docs/ARCHITECTURE.md) |
| Test the game | [Playtesting](docs/PLAYTESTING.md) |
| See what comes next | [Roadmap](docs/ROADMAP.md) |
| Know why we chose something | [Decisions](docs/decisions/2026-12-26-foundation.md) |

## Folders

| Folder | What is in it | Who mostly works here |
|---|---|---|
| `assets/` | Finished art, music, sounds and fonts | Artists, music |
| `art_source/` | Krita and other working files. Godot ignores it | Artists |
| `data/` | Game content: customers, orders, materials, skies, blueprints, parts | Anyone |
| `screens/` | One folder per screen, with its scene and script | Coders |
| `components/` | Pieces used by several screens, such as the constellation drawing | Coders |
| `core/` | Data types and game rules, with no visuals | Coders |
| `autoloads/` | Always-running systems: session, save, audio, events | Coders |
| `vault/` | Ideas set aside for now, still working | Coders |
| `ui/` | The shared theme: fonts, colours, buttons | Artists, coders |
| `tests/` | Automatic tests | Coders |
| `docs/` | These documents | Everyone |
| `build/` | Exported games. Not shared through git | Coders |
