# Decisions

What we chose and why. Add a row when we decide something new, and move old ideas to "Tried and dropped" so nobody builds them again.

## The game

| Decision | Choice | Why |
|---|---|---|
| Jam theme | Constellation, and the game must include connecting the dots | The lines must decide things, not only reveal them |
| Constellations | Customers who walk into the shop. The player knows who they are | They differ by personality and requests, not special rules |
| Pisces | The 4th customer, with the personality of the real star sign and 4 orders. Their constellation teaches the trident | - |
| Requests | Some name the weapon, others describe a need. Both only hint at traits | Working it out is part of the fun |
| Pace | One customer at a time, no rush | - |
| Reward | Money, spent on materials, blueprints and fittings | - |
| Shop and inventory | One sidebar for both. It shows weapons, then materials, then fittings, as each step needs them | - |
| Where the sidebar shows | Only in the forge. The shop has a Start forging button instead | - |
| Going between shop and forge | Two tabs at the top. Not there during the heating, pouring and hammering | - |
| Buying | One click buys and uses. Everything just costs coins, with no extra unlocking | - |
| Sidebar during minigames | It stays, but dimmed | - |
| Rooms | The shop, where customers walk in, and a separate forge room while making the weapon | - |
| Arriving | Customers walk in from the left edge. The door is only scenery | Compared side by side with walking through the door |
| Heat and pour | Two different games: hold to keep the metal in a drifting zone, then fill a mold up to 3 lines | They were the same timing bar with one key press each |
| Hammering | About 20 sparks in random spots, speeding up. Some jumps fork into a gold star and a fake blue dot. A miss lowers quality | Dragging from spark to spark is the most fun part, so it is longer and harder than the rest |
| Quality | Hammering is half, heat and pour share the other half | Hammering is the longest part, and connects the dots |
| Power | The player picks one of the material's 2 powers, sees its shape, and drags single stars until it matches | No fog, and the choice still comes from reading the customer |
| Finishing a shape | Lines glow when right, and all of them must glow. Stars never lock | Checking exact star positions refused shapes that were clearly right |
| Shuffle and hint | Shuffle gives a new scramble. A hint moves one star into place, free once, then for coins | - |
| One weapon | The chosen weapon is the mold, then lies behind the sparks, and the last sparks become the stars | The minigames should blend, not feel random |
| Assembly | A freeform bench instead of the grid (jush-ua's rework, see [ASSEMBLY_REWORK.md](../ASSEMBLY_REWORK.md)) | - |
| Constellation lines | A happy order adds a line. It draws itself in the shop window | Ties the theme to the customers and gives a goal |
| New blueprints | The customer hands theirs over with the last line, with their own words | - |
| Sky map | Shows every constellation, only for looking | - |
| Difficulty | More stars out of place each order, then the shape has to be remembered | Easy to learn, then harder |
| Ending | None. Customers keep coming, even after every constellation are finished | We looked at a "you completed the sky" screen and chose to leave it out |

## The project

| Decision | Choice | Why |
|---|---|---|
| Deadline | 28 December 2026, 9:00 in the morning, our time | Set by the jam |
| Scope | Small itch.io demo, 4 constellations | Realistic for 5 people. It was 3 until Pisces was added |
| Look | 2D hand-drawn, 1920 x 1080 | Suits the characters and matches the reference |
| Platform | Browser and Windows | More people will try it |
| Order of work | Mechanics first, with placeholder art | The art and music are still being made |
| GitHub | Mainly for the coders. Artists and music send their files to a coder | Less to learn for everyone else |
| Pull requests | Not used. Coders push straight to `main` | - |
| Who can see it | The GitHub project is public | Chosen when we uploaded it |

## Tried and dropped

| Idea | What happened |
|---|---|
| Connecting dots to draw the weapon's mold | Scrapped. The player just picks a blueprint |
| Uncovering the power by linking stars in fog | Set aside for now in the [vault](../../vault/README.md). It still works and may come back |
| Checking exact star positions in the power puzzle | It refused shapes that were clearly right. Lines are judged instead |
| Hammering along the weapon's outline | Less fun than random spots |
| Red sparks in the way of the next one | They broke the flow. Forks with a fake spark replaced them |
| A broken ring to mark the fake spark | Too hard to spot. A gold star and a blue dot replaced it |
| Losing the spark when letting go of the mouse | Not chosen. Letting go is free |
| Separate screens for supplies and for picking a weapon | Replaced by the sidebar |
| Customers coming in through the door | It worked, but walking in from the left was picked |
| Drawing each earned line by hand on the sky map | Replaced by lines that draw themselves |
| The same timing bar for heat and pour | One key press each, so both felt under-used |

## Technical

| Decision | Choice | Why |
|---|---|---|
| Language | GDScript | C# cannot export to the browser in Godot 4 |
| Folders | `assets/` apart, one folder per screen | Fewer conflicts with 2 coders than separate `scenes/` and `scripts/` trees |
| Content | `.tres` files | Editable in the Inspector, unlike JSON |
| Saves | JSON | Loading a `.tres` can run code, so it is unsafe for player files |
| Supplies | A simple count per item | An inventory with slots would add work and no fun |
| Tests | Our own small runner | Nothing to install. Consider GUT if we need many more tests |

## Not decided yet

These were filled in to make the game playable. Nobody has agreed to them, so check them as a team. Move a line up once it is agreed.

- Each constellation has 5 lines. What each customer says when they hand over their blueprint.
- Four new powers, so each material has two: Magnetic, Reborn, Unseen and Frozen.
- Bow, flail and whip as the first three rewards. Each reward weapon has one order.
- Pisces' lines, what they ask for, and what they pay.
- Heat: 6 seconds, and 90% of the time in the zone is already perfect.
- Pour: 3 lines, from a quarter to half of the mold each second.
- Hammering: from 1.4 down to 0.8 seconds. A fork about every 3 sparks, from the 5th on, with 0.3 seconds extra. Touching the fake cancels one good link.
- Constellations: 4 stars out of place at first, one more each order. After 6 orders the shape shows for 6 seconds, and "Look again" is free. A hint costs 5 coins after the first one in each order.
- Materials and fittings are used up with each weapon. Blueprints are kept.
- Iron and handles are free, so nobody gets stuck. Axe and dagger are owned from the start.
- At most 2 fittings per weapon.
- The wrong weapon still earns a quarter of its price.
- Customers only ask for weapons the player has a blueprint for.
- All prices, character lines, and the names of materials, fittings and powers.
- Mouse and keyboard only, English only, one save.
- No Git LFS. Add it if the art files grow large.
