# Asset guide

**Artists and music:** make the file with the right size, format and name, then send it to a coder. **Coders:** the steps that mention Godot are for you.

## Art

We draw for a **1920 x 1080** screen. Export at the size it appears, or up to twice that if it zooms.

| What | Size in pixels | Folder in `assets/art/` | In the game now? |
|---|---|---|---|
| Customers | 840 x 1120, transparent | `customers/` | Yes |
| Power pictures | 1200 x 800 | `puzzles/` | Yes |
| Backgrounds | 1920 x 1080 | `backgrounds/` | Not yet |
| Mold shapes | 512 x 512, transparent | `molds/` | Yes |
| Weapon parts | 128 per grid cell, transparent | `parts/` | Not yet |
| Finished weapons | about 800 x 800, transparent | `weapons/` | Not yet |
| Icons for materials, fittings, traits, blueprints | 128 x 128, transparent | `icons/` | Not yet |
| Buttons, panels | as needed | `ui/` | Through the theme |
| Sparks, glows | up to 512 x 512 | `vfx/` | Not yet |

"Not yet" means the coders still have to make the screen draw it. See the [roadmap](ROADMAP.md).

- Save as **PNG**. Keep your Krita and other working files. Coders can store a copy in `art_source/`.
- Name files in lowercase with underscores: `orion.png`, `axe_head.png`.
- Keep files small. The browser version downloads everything before it starts.

### Customers

1. Put the picture in `assets/art/customers/`.
2. In Godot, open the customer in `data/customers/`.
3. Drag the picture onto `portrait`, save, and press F5.

A coloured panel is shown until then.

**To see a character in the game right away:** open `tests/customer_preview.tscn`, pick the customer in the Inspector, and press **F6**. It does not touch your real save.

### Power pictures

Each one shows a **power**. There are two for each material: shield and magnet, flame and phoenix, serpent and eye, moon and snowflake. The player sees both when choosing a power, and again when the constellation is finished.

- Keep the canvas exactly 3 wide by 2 tall, with **nothing behind the drawing** (transparent).
- Put the drawing where the placeholder is on the canvas, not in the middle. It has to line up with the stars.
- The stars sit on corners, both on the outline and inside the shape.
- Leave out the lines between stars. The game draws them.

The placeholder pictures are in `assets/art/puzzles/`. Draw over them. If you need a different outline, the stars in `data/skies/` must move to match. Then drag your picture onto `picture` in that sky.

### Mold shapes

One for each weapon: the outline of its **forged part** (the axe head, not the handle). The mold in Pour and the weapon behind the sparks in Hammer both use it.

- **Plain white, with no shading or outline.** The game colours it: glowing hot, then the colour of the material.
- Square, and the shape must touch the **top and bottom edges**, because the metal fills it from edge to edge.
- Leave room for the glowing groove. Stars and trails are drawn by the game. Check the blueprint groove against the new silhouette after each swap.
- Make it match the drawing of the weapon part, so it looks like the same thing.

Placeholders are in `assets/art/molds/`. Put yours beside them, open the weapon in `data/blueprints/`, and drag it onto `mold_shape`.

### Weapon parts

The drawing must fill the same cells as the part:

| Part | Cells wide x tall | Image size |
|---|---|---|
| Axe head | 2 x 3, bottom right cell empty | 256 x 384 |
| Hammer head | 3 x 2 | 384 x 256 |
| Dagger blade | 1 x 3 | 128 x 384 |
| Short handle | 1 x 2 | 128 x 256 |
| Long handle | 1 x 3 | 128 x 384 |
| Balance ring, Feather wrap | 1 x 1 | 128 x 128 |
| Jagged edge | 1 x 2 | 128 x 256 |
| Lead core | 2 x 1 | 256 x 128 |
| Bow limbs | 2 x 3, middle right cell empty | 256 x 384 |
| Flail ball | 3 x 2, bottom middle cell empty | 384 x 256 |
| Whip lash | 4 x 1 | 512 x 128 |
| Trident head | 5 x 2, with 3 prongs: the 2nd and 4th cells on top are empty | 640 x 256 |

## Music and sound

Sound works now, with no code needed:

1. Put the file in `assets/audio/music/` or `assets/audio/sfx/`.
2. In Godot, open `data/audio/audio_library.tres`.
3. Drag the file onto its slot in the Inspector, save, and press F5.

| | Format | Notes |
|---|---|---|
| Music | OGG | Must loop cleanly. Select it, open the Import tab, turn on Loop, and press Reimport |
| Sounds | WAV | Short, with no silence at the start |

| Slot | When it plays |
|---|---|
| `title_music` | Title screen |
| `shop_music` | Shop, supplies, handover, sky map |
| `crafting_music` | From choosing a blueprint to assembly |
| `customer_arrived` | A customer walks in |
| `item_bought` | Something is bought |
| `weapon_sold` | The customer pays |
| `star_moved` | A star is dropped in the constellation puzzle |
| `star_linked` | A line is drawn on the sky map |
| `star_fizzled` | A wrong link |
| `picture_revealed` | A constellation is right and its picture appears |
| `forge_struck` | Each linked spark, and each newly filled casting star. Up to 20 in a row, so keep it short |
| `fake_spark_touched` | The player goes for a fake spark |
| `constellation_finished` | A constellation on the sky map is complete |
| `part_placed` | A part lands on the grid |

Do not rely on Godot's reverb or other bus effects. They do not work in the browser, so put them in the file itself.

**Keep a credits list.** If a font, sound or picture is not made by us, write down where it came from and its licence.
