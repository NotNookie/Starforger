# Adding content

No code is needed. Everything here happens in Godot's FileSystem and Inspector panels.

The quickest way is to right-click a similar file in `data/`, choose Duplicate, and edit the copy. **Every item needs its own `id`.** Players' saves use it, so do not change an `id` after release.

**New items do not appear in the game until you add them to `data/content_library.tres`.** Orders are the exception: they go on their customer.

## A new order

1. Create it in `data/orders/`.
2. Write the `message`. Hint at the power and traits, and do not name them. Keep it to 2 or 3 short sentences, because it stays on screen while the player works.
3. Fill in `accepted_blueprints`: one if they name the weapon, more if they only describe a need.
4. Choose `wanted_power` (a power from some sky), any number of `wanted_traits` (traits some fitting gives), and `full_pay`.
   - The power decides the material, and so the rarity. Common requests want one trait. Rare ones want at least two traits or extra heads.
   - Pay 50 to 75 for common, 80 to 115 for uncommon and 120 or more for rare. A test checks that the three never overlap.
5. For a weapon with more than one head, list all of them in `wanted_heads`, the first one included. Two axes make a double axe. Leave it empty otherwise.
6. Open the customer in `data/customers/` and add it to their `orders`.

## A new customer

1. Create them in `data/customers/`, with a `portrait` or just a `color`.
2. Write their four reactions: happy, okay, unhappy and wrong weapon. This is where their personality shows.
3. Give them at least one order.
4. Fill in their constellation: `constellation_stars`, `constellation_links`, and a `constellation_reward` blueprint with `is_reward` turned on. Each link is one happy order, drawn in the order of the list, so keep it to about 5. `reward_line` is what they say when they hand over the blueprint.
5. Add them to `customers` in the content library.

The first order with a common material, going down the list of customers, is always the first one a new player sees.

## A new sky

A sky is the stars of one material, and the shapes they can make. Each shape is a power.

1. Create the powers in `data/traits/`, unless they exist.
2. Create the sky in `data/skies/`. `stars` are positions from (0, 0) top left to (1, 1) bottom right. Keep them at least 0.08 apart so they are easy to click.
3. Add at least 2 entries to `pictures`. Each one has a `power`, a `picture` and its `links`.
4. `links` are pairs of star numbers. The first star is number 0. Every star needs at least one link, and a sky can have 48 links at most.

Aim for 13 to 17 stars per shape. Avoid long smooth curves where every star has just two lines: one star on the wrong side of a corner still looks right, but the game refuses it. A line that cuts off the corner as a small triangle fixes that, because then only one star can be the corner. The game draws the lines and scrambles the stars by itself.

## A new material

Create it in `data/materials/`, set its `sky` and `price`, and add it to `materials` in the content library. Hint at its powers in the `description`.

## A new weapon

1. Create its head in `data/parts/`. Set `kind` to Head.
2. Create the blueprint in `data/blueprints/`, then set `head`, `mold_shape`, `price` and the normalized `handle_socket` anchor on the head art. A price of 0 means the player owns it from the start. For a weapon that a constellation teaches, turn on `is_reward`.
3. Set `groove` to a continuous list of points inside the white mask, using coordinates from 0 to 1. Order the points from the left control to the right. Set `cavities` to increasing distances along the path, each between 0 and 1. Give at least 6, at least 0.05 apart. Keep the inlet between stars, at least 0.09 from the nearest. Test braking from both ends.
4. Add the blueprint to `blueprints` in the content library. The head does not go in any list.

## A new fitting

1. Create its trait in `data/traits/`, unless it exists.
2. Create the fitting in `data/parts/`. Set `kind` to Fitting, then set `granted_trait` and shop `price`. Fittings attach anywhere on the head or handle. With `only_on_handle` they do not fit on a head.
3. Add it to `fittings` in the content library.

## Changing the difficulty

| What | Where |
|---|---|
| Heat | `data/forge_steps/heat.tres`. `pairs` and `beat_seconds` are for the easiest, `most_pairs` and `fastest_beat_seconds` for the hardest. `unevenness` is how irregular the beats get. `tap_windows` has the perfect, good and rough timing (seconds) |
| Pour | Tune acceleration, top speed, coast friction and active braking in groove lengths and seconds. Stars and most stars are how many to fill. Pour has no countdown |
| What each rarity does | The numbers at the top of `core/rules/rarity_rules.gd`: difficulty, when requests start, and how picky customers are |
| How rare a material is | `rarity` on the material in `data/materials/` |
| How much each step counts | `quality_share` in `data/forge_steps/`. Hammer has 2, heat and pour have 1 each, so hammering is half |
| Hammering | `data/forge_steps/hammer.tres`. `hits` is the number of sparks, `spark_seconds` and `spark_seconds_at_end` are how long the first and last one stay, and `fork_every` is how often a fake one shows up too. Each has a `hardest_` version |
| Stars out of place | `FEWEST_SCRAMBLED_STARS` and `MOST_SCRAMBLED_STARS` in `autoloads/game_session.gd` |
| What a hint costs | `HINT_PRICE` in `autoloads/game_session.gd` |
| How exact the shape must be | The numbers at the top of `core/rules/shape_puzzle.gd` |
| How pay is worked out | The numbers at the top of `core/rules/weapon_judge.gd` |
| When orders for extra heads start | `EXTRA_HEADS_AFTER_ORDERS` in `autoloads/game_session.gd` |
| Rent and the length of a day | The numbers at the top of `core/rules/rent_rules.gd` |
| Starting money | `STARTING_MONEY` in `core/rules/progress.gd` |

## Check your work

Open `tests/test_runner.tscn` and press **F6**. The tests catch missing pictures, links to stars that do not exist, repeated ids, disconnected assembly pieces and orders nobody can fill.

## Handbook and rewards

Write a material or fitting description that works as an anonymous clue. The handbook uses it before discovery. Confirming a power reveals its own description. Keep power IDs unique across skies. Set is_reward on a reward blueprint and reference it from the customer. One link equals one happy delivery.

For a complete example, follow data/customers/aquarius.tres through the six orders, data/blueprints/mechanical_crossbow.tres, the matching frame and the white SVG mold. Keep the entire groove inside the silhouette and leave room around the inlet for both capture marks.
