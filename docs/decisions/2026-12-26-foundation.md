# Foundation: decisions

## Agreed

| Decision | Choice | Why |
|---|---|---|
| Scope | Small itch.io demo, 3 constellations | Realistic for 5 people |
| Look | 2D hand-drawn, 1920 x 1080 | Suits the characters and matches the reference |
| Constellations | Customers who walk into the shop. The player knows who they are | They differ by personality and requests, not special rules |
| Fog puzzle | In the [vault](../../vault/README.md) for now | It may come back |
| Jam theme | Constellation, and the game must include connecting the dots | The lines must decide things, not only reveal them |
| Power | The player picks one of the material's 2 powers, sees its shape, and drags single stars until it matches | No fog, and the choice still comes from reading the customer |
| Finishing a shape | Lines glow when right, and all of them must glow. Stars never lock | Checking exact star positions refused shapes that were clearly right |
| Heat and pour | Two different games: hold to keep the metal in a drifting zone, then fill a mold up to 3 lines | They were the same timing bar with one key press each |
| One weapon | The chosen weapon is the mold, then lies behind the sparks, and the last sparks become the stars | The minigames should blend, not feel random |
| Quality | Hammering is half, heat and pour share the other half | Hammering is the longest part, and connects the dots |
| Ending | None. Customers keep coming | Agreed |
| Hammering | About 20 sparks in random spots, speeding up. Some jumps fork into a gold star and a fake blue dot. A miss lowers quality | Following the weapon's outline was less fun, red sparks in the way broke the flow, and a broken ring was too hard to spot |
| Sky map | A happy order earns a line. A finished constellation teaches a blueprint | Ties the theme to the customers and gives a goal |
| Difficulty | More stars out of place each order, then the shape has to be remembered | Easy to learn, then harder |
| Requests | Some name the weapon, others describe a need. Both only hint at traits | Working it out is part of the fun |
| Grid | Used for assembly, after the power puzzle | Tried and liked, so it stays |
| Reward | Money, spent on materials, blueprints and fittings | - |
| Pace | One customer at a time, no rush | - |
| Platform | Browser and Windows | More people will try it |

## Technical

| Decision | Choice | Why |
|---|---|---|
| Language | GDScript | C# cannot export to the browser in Godot 4 |
| Folders | `assets/` apart, one folder per screen | Fewer conflicts with 2 coders than separate `scenes/` and `scripts/` trees |
| Content | `.tres` files | Editable in the Inspector, unlike JSON |
| Saves | JSON | Loading a `.tres` can run code, so it is unsafe for player files |
| Supplies | A simple count per item | An inventory with slots would add work and no fun |
| Tests | Our own small runner | Nothing to install. Consider GUT if we need many more tests |

## Filled in to make it playable, not yet agreed

Check these as a team.

- The player draws each sky map line by hand. Each constellation has 5 lines.
- Four new powers, so each material has two: Magnetic, Reborn, Unseen and Frozen.
- Three weapons to unlock: bow, flail and whip, each with one order.
- Heat: 6 seconds, and 90% of the time in the zone is already perfect.
- Pour: 3 lines, from a quarter to half of the mold each second.
- Hammering: from 1.4 down to 0.8 seconds. A fork about every 3 sparks, from the 5th on, with 0.3 seconds extra. Touching the fake cancels one good link.
- Constellations: 4 stars out of place at first, one more each order. After 6 orders the shape shows for 6 seconds, and "Look again" is free.
- Materials and fittings are used up with each weapon. Blueprints are kept.
- Iron and handles are free, so nobody gets stuck. Axe and dagger are owned from the start.
- At most 2 fittings per weapon.
- The wrong weapon still earns a quarter of its price.
- Customers only ask for weapons the player has a blueprint for.
- All prices, character lines, and the names of materials, fittings and powers.
- Mouse and keyboard only, English only, one save.
- No Git LFS. Add it if the art files grow large.
