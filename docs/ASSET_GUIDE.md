# Asset guide

**Artists and music:** make the file with the right size, format and name, then send it to a coder. **Coders:** the steps that mention Godot are for you.

## Art

We draw for a **1920 x 1080** screen. Export at the size it appears, or up to twice that if it zooms.

| What | Size in pixels | Folder in `assets/art/` | In the game now? |
|---|---|---|---|
| Customers | 840 x 1120, transparent | `customers/` | Yes |
| Power pictures | 1200 x 800 | `puzzles/` | Yes |
| Shop background | 1920 x 1080 | `backgrounds/` | Yes |
| Shop counter | 1920 x 1080, transparent | `backgrounds/` | Yes |
| Forge background | 1360 x 1080 | `backgrounds/` | Yes |
| Mold shapes | 512 x 512, transparent | `molds/` | Yes |
| Weapon parts | Transparent pieces aligned to a shared connector pivot | `parts/` | Assembly, parts tray, shelf and handbook |
| Finished weapons | about 800 x 800, transparent | `weapons/` | Not yet |
| Icons for materials, fittings, traits, blueprints | Transparent PNG | `icons/` | Materials appear in Heat, the shelf and the handbook |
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

The counter hides the bottom 125 pixels of an 840 x 1120 picture, so customers can be almost half bodies. Still draw them down to the bottom edge, because they bounce a little when they pop up.

**To see a character in the game right away:** open `tests/customer_preview.tscn`, pick the customer in the Inspector, and press **F6**. It does not touch your real save.

### Backgrounds

The shop fills the whole screen, so it is **1920 x 1080**. In the forge, the sidebar covers the right side, so that one is **1360 x 1080**.

| Picture | Where to drag it in Godot | Notes |
|---|---|---|
| Shop | `background` in `components/shop_room/shop_room.tscn` | Paint the door and window into it. The game draws stars inside the window, so keep its glass **empty and dark**: 580 wide and 300 tall, with its top left corner at (1130, 124). The door stays shut. The counter hides everything below 785 from the top. Customers stand at the left, and what they say covers the bottom right. Buttons sit in both top corners |
| Counter | `texture` on `Counter` in `components/shop_room/shop_room.tscn` | 1920 x 1080, **transparent** above the counter. It is drawn in front of the customer. Its top edge is 785 from the top. If that moves, a coder has to change `COUNTER_Y` in `shop_room.gd` |
| Forge | `background` in `components/forge_room/forge_room.tscn` | Keep the middle dark and calm, so the stars stand out |

**About `shop_bg.png`:** the bottom of the picture is rough **on purpose**. The counter is drawn on top of it and hides everything below 785, so it does not need fixing.

**Ready, but not in the game yet:** `shop_bg.png` and `forge_bg.png`. Both are 1920 x 1080. The forge one gets squeezed to fit, and that is fine. The right window in `shop_bg.png` is smaller than the placeholder, so `WINDOW` in `shop_room.gd` has to change with it: the glass is 217 wide and 224 tall, with its top left corner at (1156, 150).

`forge_guide.png` in `art_source/` shows what covers the forge background. Put it on a layer above your drawing, and hide it before you export.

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

The source PNGs retain their transparent margins. Set the AtlasTexture region in the part or material resource to the visible pixels. When replacing art, check this region against the new PNG.

For a head, art_socket is the point in the cropped image that connects to the blueprint's handle_socket. Coordinates run from zero to one. Set art_turns in quarter turns to orient horizontal blades and grips. Set art_length for the longest side of a head or fitting. Handle length follows segment_length. The dagger blueprint supplies a separate free grip alongside the two common handles.

Check the assembly preview, attached weapon, rotation and flipping. Keep the white mold SVG separate for Pour and Hammer. Heads with no finished art still display the mold.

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
| `shop_music` | Shop, handover, sky map, end of the day |
| `crafting_music` | From Start forging to assembly |
| `customer_arrived` | A customer walks in |
| `item_bought` | Something is bought |
| `weapon_sold` | The customer pays |
| `star_moved` | A star is dropped in the constellation puzzle |
| `star_linked` | A new line lands in the customer's constellation |
| `star_fizzled` | Nothing uses it now. No need to make this one |
| `picture_revealed` | A constellation is right and its picture appears |
| `forge_struck` | Each linked spark, and each newly filled casting star. Up to 20 in a row, so keep it short |
| `fake_spark_touched` | The player goes for a fake spark |
| `constellation_finished` | A customer hands over their blueprint, after the last line |
| `shop_lost` | Game over, the rent could not be paid |
| `part_placed` | A part lands on the bench |

Do not rely on Godot's reverb or other bus effects. They do not work in the browser, so put them in the file itself.

**Keep a credits list.** If a font, sound or picture is not made by us, write down where it came from and its licence.
