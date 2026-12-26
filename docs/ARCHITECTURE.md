# Architecture

For the two coders. Everything is typed GDScript. C# is not an option because it cannot export to the browser in Godot 4.

## The layers

| Layer | Folder | Job | May use |
|---|---|---|---|
| Data | `core/data`, `data/` | Describes content. Never changed while playing | Nothing |
| Rules | `core/rules` | Decides what happens. No nodes, drawing or input | Data |
| Systems | `autoloads/` | Current order, saving, audio | Data, rules |
| Components | `components/` | Pieces shared by several screens | Everything above |
| Screens | `screens/` | Shows things and handles input | Everything above |

Put a decision in rules, not in a screen, so it can be tested without playing.

## How a game runs

`GameSession` holds the current order and the stage. `Main` listens for `stage_changed` and swaps the screen.

```
Screen ── finish_power() ──> GameSession ── stage_changed ──> Main ──> next screen
```

A screen reads what it needs from `GameSession` in `_ready()`, then calls one method when it is done:

| Screen | Reads | Calls when done |
|---|---|---|
| Title | saved progress | `open_shop()` |
| Shop | `customer`, `order` | `enter_forge()`, `visit_sky_map()` or `go_to_title()` |
| Sidebar | `library`, saved progress, `stage` | `choose_blueprint(chosen)`, `choose_material(chosen)` or `buy_fitting(fitting)` |
| Forge | `blueprint`, `material`, `library.forge_steps` | `finish_forging(quality, sparks)` |
| Power | `material.sky` | `finish_power(power)` |
| Assembly | `assembly`, `blueprint.head`, `library` | `finish_assembly()` |
| Handover | `weapon`, `verdict` | `call_next_customer()` or `go_to_title()` |
| Sky map | `library.customers`, saved progress | `open_shop()` |

The sidebar is not a screen. It sits beside the current one in `Main`, shows itself only while a weapon is being made, and decides by the stage what to offer. It never talks to a screen, only to `GameSession`: the forge screen waits for `pick_made`.

Screens never open other screens. You can rebuild one completely, as long as it reads and calls the same things.

### Fittings in the assembly

When a fitting is bought, `GameSession` emits `fitting_bought`, and `Main` opens the assembly screen again so its parts list includes it. The weapon on the bench is kept, but the view goes back to the start. If the assembly screen listens to `fitting_bought` itself one day, for example to put the new fitting straight in the player's hand, remove that line from `Main`.

### Going back to the shop

`RoomTabs` calls `visit_shop()` and `enter_forge()`. `can_leave_forge()` decides when leaving is allowed, and so when the tabs show. `Main` does not close a forge screen that is left halfway. It hides and freezes it, and shows the same one again later, so a screen does not have to save anything itself. A new customer clears it.

### The rooms

`ShopRoom` draws the shop and moves the customer. The shop and handover screens each have one. `ForgeRoom` is the backdrop in `Main` for forge, power and assembly. Both draw plain shapes until their pictures are set.

`ConstellationView` draws one customer's constellation, in the shop window and on the sky map. The line is already earned and saved when the handover opens. `draw_newest_line()` only shows it.

## Rules classes

| Class | Answers |
|---|---|
| `PowerShape` | Which stars and lines make up this one power? |
| `ShapePuzzle` | Which stars start in the wrong place? Which lines are right? |
| `WeaponAssembly` | Does this part fit, and is the weapon finished? |
| `HeatBalance` | When do pulses meet, and how close was each tap? |
| `MoldPour` | Where is the pool along the groove, how fast did it reach each star, and how much cooling time remains? |
| `ForgeScoring` | How good was this, and how much does each step count? |
| `SparkTrail` | Was the spark linked in time? Was a fake one touched? Where is the next one? |
| `ForgedWeapon` | Which power, traits and quality does the finished weapon have? |
| `WeaponJudge` | How does the customer feel, and what do they pay? |
| `Progress` | What does the player own, can they afford this, and how many lines does each constellation have? |

## One weapon through every step

- `BlueprintData.mold_shape` is one plain white picture. `PourBoard` fills it and `SparkBoard` cools it down, both by colouring it, so a new picture shows up in both.
- `ForgeScreen` hands the spots of the last sparks to `GameSession.last_sparks`. `PowerScreen` reads them, and `StarFlight` (`components/star_flight`) flies them to the stars. Until they land, `ShapeView.show_stars` is false and the board ignores the mouse.
- If no spark was linked, the stars are simply there.

## The constellation puzzle

`ShapeView` (`components/shape_view`) draws a constellation. `ArrangeBoard` (`screens/power`) adds dragging and asks `ShapePuzzle` whether the shape is right each time a star is let go.

Every position is in **board units**, 1200 x 800, whatever size the board has on screen. `to_board()` and `to_pixels()` convert.

`ShapePuzzle` looks at each line on its own: does it point the right way, and is it roughly the right length? `right_lines()` drives the gold glow, and the shape is finished when all of them are right, so the glow and the result always agree. Stars that look the same may trade places. `MAX_ANGLE`, `SLACK`, `SHORTEST` and `LONGEST` set how exact the player must be.

`place_one_star()` is the hint. It works out where on the board the player is building, then puts one star in its spot there, the one that makes the most lines right. Using it again and again always finishes the shape. `GameSession.use_hint()` counts and charges for it.

## Stellar Binding

`GameSession.finish_power()` creates one `WeaponAssembly` from the chosen blueprint. The model stores the forged head, ordered handle segments and fittings. It has no handle-length economy. It does not own shop stock. `GameSession.can_finish_assembly()` checks material and fitting stock, and `finish_assembly()` validates and completes the sale exactly once.

`AssemblyBoard` draws the blueprint head and an open dotted workbench. It supports free placement, moving and rotating installed pieces, magnetic endpoint joins, fitting attachment anywhere on the weapon, removal, panning and zoom. There is no cell occupancy or fixed fitting socket. The `WeaponAssembly` model checks that every piece connects to one structure. `AssemblyScreen` creates the tray buttons, shows weapon information and owns the held binding timer. Both click-to-place and drag-from-tray placement are supported. Editing while a bind is held is locked. Releasing or leaving the button pauses the same trail. An accepted edit clears progress. Handover remains the existing screen.

The head's handle connector is normalized to the mold artwork. Handle segment lengths live in `PartData`. Other pieces use freeform positions and quarter-turn orientations stored per order in `WeaponAssembly`.

## The vault

`vault/` holds ideas we set aside, still working and still tested. Its [README](../vault/README.md) says how to bring each one back. Game code must not use anything in there.

## Signals

- **Child to parent:** the child emits its own signal. `ArrangeBoard.solved` goes to the power screen.
- **Parent to child:** call a method.
- **Unrelated parts:** `EventBus`. It is only for announcements such as "a star was linked", which sound and effects react to.

If the sender and listener share a scene, do not use `EventBus`.

## Saving

Progress is saved as JSON in `user://save.json`, after each purchase and each sale. To change its shape, raise `Progress.VERSION` and convert old saves in `Progress.from_dict`. An order in progress is not saved, but nothing is used up until the handover.

Version 2 saves are from when players drew the lines by hand. Their lines are kept. Saves from the first prototype (version 1) are ignored, because that game had no money or supplies.

## Style

- `snake_case` for files, functions and variables, `PascalCase` for classes, `UPPER_CASE` for constants.
- Give every variable, parameter and return value a type.
- Order: signals, enums, constants, `@export`, variables, `@onready`, built-in functions, public functions, private functions with a leading `_`.
- Reach nodes with unique names, such as `%ArrangeBoard`, not long paths.
- Use input actions such as `rotate_piece`, not key codes.
- Player text is written for the player. Say what to do, not what went wrong inside.

### Godot 4.4 traps we already hit

- **Do not `preload` a resource that contains typed lists into a `const`.** Godot mistypes its items and scripts stop compiling. Use a typed `var`, as `GameSession.library` does.
- **Do not default an exported packed array to `[]`.** Write `PackedVector2Array()`. With `[]`, the contents vanish in exported games, although the game looks fine in the editor. A test checks this.
- **Do not run two exports at once on the same computer.** They share a temporary file and damage each other.

## Forge controls

HeatBoard draws from the same clock that HeatBalance uses for timing. PourBoard maps normalized distance to a Curve2D built from the blueprint groove. MoldPour steps at 120 Hz, scoring crossings in either direction. Both boards send one finished score. HoldBoard clears input on focus loss. Resume with a fresh press.

## Tests

In Godot, open `tests/test_runner.tscn` and press F6. From a terminal:

```powershell
./tests/run_tests.ps1 -Godot "C:\path\to\Godot_v4.4-stable_win64_console.exe"
```

The terminal version also fails on script errors, so use it before merging.

To add tests, add a `test_something()` function to a file in `tests/suites/`. A new file must also be listed in `tests/test_runner.gd`. `test_weapon_assembly.gd` covers freeform positions, connection validation, long handles and fitting placement. `test_full_loop.gd` fills every order through the real screens, so it will need updating if you rename a button.

## Exporting

Always play the exported build before sharing it. Some problems only appear there.

`Web` and `Windows` presets are ready in Project > Export. Install the 4.4 export templates first.

- **Web:** export, then zip the **contents** of `build/web` so `index.html` is at the top. Upload to itch.io as an HTML project. SharedArrayBuffer is not needed.
- **Windows:** the exe uses Godot's icon for now. To use ours, set up rcedit in Editor Settings and turn on Modify Resources in the preset.
