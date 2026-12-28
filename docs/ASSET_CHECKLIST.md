# StarForger remaining assets

Checked against the local game, including the latest uncommitted artwork. Start with Orion’s fire axe, the [roadmap](ROADMAP.md) priority. See the [asset guide](ASSET_GUIDE.md) for export and alignment instructions.

## New artwork

- [x] Main menu background, 1920 × 1080 — `assets/art/backgrounds/main_menu.png`. The title and buttons are drawn by the game
- [x] Sky map background — `assets/art/backgrounds/sky_map_bg.png`, which was the main menu picture before
- [x] Orion portrait — `assets/art/customers/orion.png`
- [x] Scorpio portrait — `assets/art/customers/scorpio.png`
- [x] Flail ball — `assets/art/parts/flail_ball.png`
- [x] Mechanical crossbow frame — `assets/art/parts/crossbow_frame.png`
- [ ] Furnace fire for Heat. This is separate from the flame power picture.

Export portraits as transparent 840 × 1120 PNGs. Leave the bottom 125 pixels clear of important details. For each weapon part, make the handle attachment point easy to identify. Coder B can reuse the same art for the shelf, assembly, handbook and unlock preview.

## Customer portraits in use

The source drawings retain their white paper. Disable the portrait_on_white shader option when switching to transparent exports.

- [x] Aquarius
- [x] Taurus
- [x] Pisces replaces the test portrait

## Code art we might redraw

A script or the game itself draws these, not one of our artists. Tick one when an artist's version is in the game. Constellations, stars, connecting lines, and the marks and glows of the minigames are not listed, because they have to be code.

### On almost every screen · PNG

- [ ] Paper button, 220 × 90 — `assets/art/ui/paper_button_normal.png`. Hover, pressed and greyed out can be recolored from it
- [ ] Wood button on the shelf, 220 × 90 — `assets/art/ui/wood_button_normal.png` is redrawn. Hover, pressed and greyed out are still the old ones
- [ ] Paper panel behind the handbook and the end of the day, 480 × 360 — `assets/art/ui/paper_panel.png`

The game stretches the middle of these three, so keep details near the corners.

### In the forge · PNG

- [x] Order note with its pin — `assets/art/ui/order_note.png`. The numbers at the top of `components/order_note/order_note.gd` put the writing on its lines, so change them if the lines move
- [x] Wooden shelf behind the weapons and materials — `assets/art/backgrounds/wooden_shelf.png`
- [x] Wooden bar at the top — `assets/art/backgrounds/top_bar.png`

### Small ones

- [ ] Speech bubble with its tail on the left, 799 × 285 — `assets/art/ui/speech_bubble_left.png`. This is our own bubble, only the tail was moved
- [x] Rarity stars on the materials — `assets/art/ui/lit_star.png` and `unlit_star.png`. `components/star_row/star_row.gd` hides their white background
- [x] Game icon — `icon.png`, cut to a square from `art_source/game_icon.png`

### Power pictures · transparent 1200 × 800 PNGs

Keep the existing star positions. The game draws the connecting lines.

- [ ] Emberstone — flame
- [ ] Emberstone — phoenix
- [ ] Iron — shield
- [ ] Iron — magnet
- [ ] Adderglass — serpent
- [ ] Adderglass — eye
- [ ] Moonsilver — moon
- [ ] Moonsilver — snowflake

### Pour and Hammer molds · transparent 512 × 512 PNGs

Use solid white silhouettes touching the top and bottom edges. Check the groove, stars and mouse grab area after each swap.

- [x] Axe
- [x] Dagger
- [x] Hammer
- [x] Trident
- [x] Bow
- [x] Whip
- [x] Flail
- [x] Mechanical crossbow

## Sound effects

- [x] All slots have a sound. The files are not on GitHub, so [get them first](ASSET_GUIDE.md#get-the-sound-effects-first).

## Integration only

- [x] Shop background and right-side star window at (1156, 150), size 217 × 224
- [x] Forge background fills the room with the shelf open or closed
- [ ] Connect the remaining weapon and portrait resources as the final files arrive.

## Handover, polish and release

- [ ] Decide whether to render the assembled weapon at handover or use finished illustrations. If illustrated, start with the axe and use transparent images around 800 × 800. The other seven weapon types would also need pictures.
- [x] Custom font and button styling. Artists can redraw the buttons, see [the code art](#code-art-we-might-redraw)
- [ ] itch.io cover and gameplay screenshots
- [ ] Credits and licenses for art and fonts. Sounds are in [CREDITS.md](CREDITS.md)

Dedicated trait icons and custom spark or glow textures are optional. The game already draws effects and uses text for traits.

## Already covered

The counter, navigation icons, cream dialogue bubble, NPC nameplate, four material icons, four fittings, both handles, dagger grip, axe, dagger, hammer, trident, bow and whip part art are present locally. `HOPE.mp3` and `TheLastChicken.mp3` take turns in the whole game.
