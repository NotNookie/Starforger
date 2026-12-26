# Starforger constellation forge

Give players two distinct ways to connect stars as they heat metal and pour it into a weapon mold. Each connection should feel like part of forging.

## In scope

- Rework heating and pouring, the stages owned by Coder B.
- **Connect stars indirectly.** The player controls the forge. Heat and flowing metal draw the connections.
- Keep both actions distinct from linking sparks, arranging power shapes and drawing on the sky map.

## Heating decisions

**Celestial Bellows.** Two opposing stars send visible pulses toward the ore. The player taps once to squeeze the bellows when the pulses meet. A well-timed squeeze connects the pair through the ore and makes the metal glow hotter. Each new pair adds a line to the constellation.

**Imperfect heating.** Each pair gets one attempt. A missed pulse reduces heat quality. The metal melts after the last pulse even if every pulse was missed, and the player advances to the mold.

## Pouring decisions

**Gravity Casting.** The player tilts the weapon mold to guide molten metal into star-shaped cavities. The metal carries momentum and leaves glowing connections as it fills them.

**Guided grooves.** Each mold has a fixed path. The player tips toward either end and reverses the tilt to brake before a star. The challenge is controlling speed along the path. Curved weapons such as the [bow](../assets/art/molds/bow.svg) and [whip](../assets/art/molds/whip.svg) need grooves that follow their silhouettes.

**Directional tilting.** Hold A or Left Arrow to tip left, D or Right Arrow to tip right, or press the corresponding side of the mold with the mouse. Release to level the mold. The metal coasts until friction slows it or the player counter-tilts to brake.

**Imperfect casting.** Each star scores once. A slow pass fills it brightly for full credit. A fast pass splashes and leaves a dim connection for reduced credit. The player continues immediately. Passing back over that star leaves its quality unchanged.

**Cooling timer.** Start a visible countdown on the first deliberate tilt. The player can inspect the mold beforehand. Cooling dims the metal while its handling stays consistent. Finish as soon as every star fills or time runs out, whichever comes first. Untouched stars earn zero. Keep the scores of filled stars and advance to hammering.

## Proposed gameplay

### Bellows timing and feedback

Try four pairs over the [existing six seconds](../core/data/forge_step_data.gd). Show the pulses meeting in a ring around the ore so players can time the squeeze with sound off. The [audio library](../data/audio/audio_library.tres) currently has no assigned clips.

Try four accuracy grades. A perfect tap earns 100% with a bright gold line, a good tap 75% with an orange line, a poor tap 40% with a broken line and a miss zero with a gap. Keep heat at 25% of forge quality.

### Gravity Casting controls

**Tilt the mold.** Pour once into the center of Orion’s axe head. Rock the mold so the pool rolls into star-shaped recesses at the heel and tip. Each recess catches some metal and leaves a glowing seam back to the center. Reverse the tilt early to slow the pool before it spills over the lip. The challenge is judging momentum.

**Proposed scoring weight.** Keep pouring at its [current 25% share of forge quality](GAME_DESIGN.md).

**Handoff.** Preserve the [held-key safeguard](../tests/suites/test_forge_steps.gd#L104). Wait for a fresh press at the mold so holding the last bellows tap cannot start the pour. The [current controls](../screens/forge/hold_board.gd) treat losing window focus as a release. Pause on focus loss to avoid an unintended reversal.

## Implementation and verification guide

Coder B owns the forge work. Start with Orion’s fire axe and existing placeholder art. Coordinate shared changes in `core/` with Coder A and claim the forge scene before editing it. Follow the [team guide](TEAM_GUIDE.md) for direct updates to main. Keep all blueprints playable before sharing a change. The settings below are starting values for playtesting.

### 1. Prove the casting controls on Orion’s axe

**Data.** Add a typed casting layout to [BlueprintData](../core/data/blueprint_data.gd) beside `mold_shape`. Store a polyline in normalized texture coordinates, ordered star positions as fractions of path length, a starting position and cooling seconds. Assign the first layout to [axe.tres](../data/blueprints/axe.tres). Keep the existing silhouette for hammering.

**First trial.** Orient the axe blade horizontally for casting. Place four stars and start the pool between the middle two. Try eight seconds from the first tilt.

```text
Left end    10%      30%       50%       70%      90%    Right end
             ☆────────☆─────────●─────────☆────────☆
             ← brake on approach           reverse to return →
```

**Movement.** Replace fill height in [MoldPour](../core/rules/mold_pour.gd) with distance and signed velocity. Advance in small fixed steps. Apply acceleration toward the chosen end, friction at neutral and a speed cap. Stop at the ends. Use cumulative segment lengths to draw the pool at a consistent speed around bends.

**Scoring.** Check the entire distance traveled each step for first crossings, in either direction. Grade arrival speed before stopping at an endpoint. Try full credit below one third of top speed, 75% through two thirds and 40% above that. Average over all cavities, including untouched zeros. Process crossings through the deadline, then finish exactly once.

**Check.** In [PourBoard](../screens/forge/pour_board.gd), try both starting directions. Reach all four stars at full credit using braking. Holding one direction should leave the far side empty. Waiting before the first tilt must cost no time. If an easy full score only requires holding one direction then reversing once, retune speed and spacing.

### 2. Build Celestial Bellows

Replace the drifting zone in [HeatBalance](../core/rules/heat_balance.gd) with an elapsed clock, active pair and recorded grades. Put pulse count and timing tolerances in [ForgeStepData](../core/data/forge_step_data.gd). Keep the step IDs, kinds and quality shares stable. Remove obsolete tuning fields from the [step resources](../data/forge_steps/) after migrating their callers. Keep spark settings intact.

Use a fresh click or Space press to start a visible lead-in. It scores nothing. Try pulse meetings at 1.2, 2.7, 4.2 and 5.7 seconds so the last tap has a late window. Grade the first fresh press per pair by absolute timing error. Try perfect within 100 ms, good within 200 ms and poor within 300 ms. An earlier attempt in that pair or an expired window scores zero. Ignore repeats and held input. Average all four grades.

In [HeatBoard](../screens/forge/heat_board.gd), draw two pulses from opposite sides using the same clock as scoring. Change the axis on each beat. Leave scored lines behind the pulses and collapse the pattern into the ore after the last window.

**Check.** Perfect play and four misses both advance. Holding Space cannot score several pairs. Verify hits at both timing boundaries and a late hit on the last pair. Check that a player can anticipate the meeting point with sound off.

### 3. Connect the boards and protect input

Keep [HoldBoard](../screens/forge/hold_board.gd) responsible for shared completion and focus handling. Give each board its own input logic. Clear input on hide or focus loss. Pause the clock and motion while unfocused, then require fresh input to resume. Treat opposing keys as neutral and handle a mouse release outside the board.

Update [ForgeScreen](../screens/forge/forge_screen.gd) to pass the layout, silhouette and material color to PourBoard. Replace `line_poured` with a first-fill signal. Forward one `forge_struck` event per filled star. Keep `finished(score)` in the range 0–1 and the existing [weighted scoring](../core/rules/forge_scoring.gd). Leave hammering, power, saves and customer rewards unchanged.

Replace gold-zone and fill-line prompts in the screen and heat/pour resources. Show “Tap when the lights meet” and “Tilt with A/D, arrows or either side of the mold. Reverse to slow down.” Keep the clock visible outside the tilting mold.

**Check.** Play Orion’s axe from material selection into hammering. Holding the final tap must leave the new mold idle. Test keyboard, mouse, focus changes and resizing. Verify one result per stage and no old prompts.

### 4. Fit the remaining molds and coordinate art

Author layouts in [all seven blueprints](../data/blueprints/). Rotate the casting view so the two ends read left to right. Keep the controls tied to the marked ends even where the path bends. Highlight the active direction along the groove. Test the whip early because its curve doubles back.

| Mold | Suggested groove | Check |
|---|---|---|
| Axe | Follow the cutting edge | Both ends stay inside the blade |
| Whip | Follow the curved centerline | Direction remains clear through bends |
| Bow | Trace the arc between tips | No shortcut across empty space |
| Dagger | Run from base toward tip | Leave room near the narrow point |
| Hammer | Cross the striking faces | Stars avoid the cutouts |
| Flail | Cross the solid center | Avoid narrow spike tips |
| Trident | Follow the U between the outer prongs | Keep the path continuous across the central shaft |

**Artist handoff.** Artist 1 supplies the forge background. Artist 2 supplies the axe head and later weapon silhouettes. Follow the [asset guide](ASSET_GUIDE.md) for plain white 512 × 512 transparent masks. Keep grooves, stars, glow and splashes in the board drawing so they move together and stay out of hammering. Recheck layout alignment whenever a mask changes. Optional bellows and splash sounds can follow the visual pass.

**Check.** Validate nonzero path lengths, sorted distinct stars, a clear starting point and positive timers. Inspect all paths over their masks at normal and small window sizes. Tune each deadline until full credit is attainable from either end without frame-perfect input.

### 5. Verify and hand off

- Update [forge tests](../tests/suites/test_forge_steps.gd) alongside each rule change. Replace gold-zone and fill-height assertions. Cover timing, duplicate input, braking, skipped frames, repeat crossings, idle start, early finish, timeout and focus changes.
- Update [the full order test](../tests/suites/test_full_loop.gd) to send actual taps and directional presses. Brake based on speed and distance to the next star. Keep full-pay checks for all valid orders. Confirm that perfect hammering and zero scores in both new stages still yield 50% forge quality.
- Import in Godot 4.4 Standard and run [the test script](../tests/run_tests.ps1) with the console executable. Check for script errors. Play one order per mold on Windows and again in the browser, including Pisces’s trident. Cover both control methods. Ask a new player to show how they brake and identify a poor connection.
- Update [game design](GAME_DESIGN.md), [architecture](ARCHITECTURE.md), [asset guidance](ASSET_GUIDE.md) and [playtesting](PLAYTESTING.md) to match the finished controls and rules. Include new resource IDs and imports in the review. Exclude generated builds and unrelated edits.

**Ready for review when** every mold can earn full credit, misses always advance after the active stage ends, and players can distinguish timing, braking and spark linking without audio. The automated checks complement hands-on playtesting.
