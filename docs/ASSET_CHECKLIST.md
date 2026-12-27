# Starforger remaining assets

Checked against the local game, including the latest uncommitted artwork. Start with Orion’s fire axe, the [roadmap](ROADMAP.md) priority. See the [asset guide](ASSET_GUIDE.md) for export and alignment instructions.

## New artwork

- [ ] Orion portrait — `assets/art/customers/orion.png`
- [ ] Scorpio portrait — `assets/art/customers/scorpio.png`
- [ ] Flail ball — `assets/art/parts/flail_ball.png`
- [ ] Mechanical crossbow frame — `assets/art/parts/crossbow_frame.png`
- [ ] Furnace fire for Heat. This is separate from the flame power picture.

Export portraits as transparent 840 × 1120 PNGs. Leave the bottom 125 pixels clear of important details. For each weapon part, make the handle attachment point easy to identify. Coder B can reuse the same art for the shelf, assembly, handbook and unlock preview.

## Existing files that need preparation

All three source portraits below are 1754 × 2480 with fully opaque backgrounds. Check the drawings with the artist before exporting transparent portraits.

- [ ] Aquarius — prepare `aquarius.png` and assign the portrait.
- [ ] Taurus — prepare `taurus.png` and assign the portrait.
- [ ] Pisces — prepare `Pisces.png` and replace the current `pisces_test.png` reference.

## Placeholder replacements

These screens already work with SVGs. Replace each placeholder when final art is available.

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

- [ ] Axe
- [ ] Dagger
- [ ] Hammer
- [ ] Trident
- [ ] Bow
- [ ] Whip
- [ ] Flail
- [ ] Mechanical crossbow

## Sound effects · short WAV files

All 11 active slots are empty in `data/audio/audio_library.tres`. Put files in `assets/audio/sfx/`. Keep repeated sounds short. The unused `star_fizzled` slot can wait.

- [ ] `forge_struck` — Hammer strikes and Pour star fills
- [ ] `fake_spark_touched` — Hammer decoy
- [ ] `part_placed` — assembly placement
- [ ] `star_moved` — move a power star
- [ ] `picture_revealed` — solve a power constellation
- [ ] `star_linked` — earn a customer constellation line
- [ ] `constellation_finished` — unlock a blueprint
- [ ] `customer_arrived` — customer entrance
- [ ] `item_bought` — purchase
- [ ] `weapon_sold` — payment
- [ ] `shop_lost` — game over

## Integration only

- [ ] Assign `shop_bg.png` in the shop scene. Set the star window to 217 × 224 at (1156, 150) and check it against the counter.
- [ ] Assign `forge_bg.png` in the forge scene. Check both shelf positions.
- [ ] Connect the remaining weapon and portrait resources as the final files arrive.

## Handover, polish and release

- [ ] Decide whether to render the assembled weapon at handover or use finished illustrations. If illustrated, start with the axe and use transparent images around 800 × 800. The other seven weapon types would also need pictures.
- [ ] Custom font and final button styling
- [ ] Game icon to replace the default Godot icon
- [ ] itch.io cover and gameplay screenshots
- [ ] Credits and licenses for art, fonts and audio

Dedicated trait icons and custom spark or glow textures are optional. The game already draws effects and uses text for traits.

## Already covered

The counter, navigation icons, cream dialogue bubble, NPC nameplate, four material icons, four fittings, both handles, dagger grip, axe, dagger, hammer, trident, bow and whip part art are present locally. `HOPE.mp3` covers the title, shop and crafting music slots.
