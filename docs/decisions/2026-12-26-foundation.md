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
| Order note | The whole order is always in the forge, on a paper note pinned to the shelf. The text gets smaller so the note does not have to grow. A click enlarges the note itself, and does not open the handbook | - |
| Turned heads | A head joins the way the player turned it. Only a head they never turned points itself away from the handle | It did not keep the given direction |
| Weapon list | Only pictures. The name shows on hover, and a weapon for sale shows its price | - |
| Where the sidebar shows | Only in the forge. The shop has a Start forging button instead | - |
| Going between shop and forge | Two tabs at the top. Not there during the heating, pouring and hammering | - |
| Buying | One click buys and uses. Everything just costs coins, with no extra unlocking | - |
| Sidebar during minigames | It stays, but dimmed | - |
| Rooms | The shop, where customers come in, and a separate forge room while making the weapon | - |
| Shop layout | A counter across the front, with the customer behind it and a chat bubble, like in Good Coffee, Great Coffee. The door and window stay. The bubble sits beside the customer, with its tail pointing at them. The shop, forge and handbook buttons are only icons, with no text or border | The character artist can draw almost half bodies |
| Look | Cream paper and brown wood with thick dark outlines, instead of dark blue boxes | The blue boxes looked like they were made with AI |
| Fonts | Fondamento for titles and names, Patrick Hand for everything else | - |
| Art | No generative AI art | Our strict rule |
| Arriving | Customers pop up from below, behind the counter. The door is only scenery | Goes with the counter |
| Heat and pour | Two different games: tap when two lights meet, then tilt the metal from star to star, in order (jush-ua's rework, see [FORGE_REWORK.md](../FORGE_REWORK.md)) | They were the same timing bar with one key press each |
| Harder bellows and pour | Uneven beats that speed up. Stars filled one at a time, in different places per weapon. A rarer material makes both harder | The first two minigames were too easy |
| Hammering | About 20 sparks in random spots, speeding up. Some jumps fork into a gold star and a fake blue dot. A miss lowers quality | Dragging from spark to spark is the most fun part, so it is longer and harder than the rest |
| Quality | Hammering is half, heat and pour share the other half | Hammering is the longest part, and connects the dots |
| Power | The player picks one of the material's 2 powers, sees its shape, and drags single stars until it matches | No fog, and the choice still comes from reading the customer |
| Finishing a shape | Lines glow when right, and all of them must glow. Stars never lock | Checking exact star positions refused shapes that were clearly right. Checking each line alone let bent shapes pass and made tangles glow by luck, so now the whole shape is compared |
| Moonlit shape | Two extra lines that make a small triangle at each tip | One star on the wrong side of a tip looked like a perfect moon, but was refused |
| Shuffle and hint | Shuffle gives a new scramble. A hint moves one star into place, free once, then for coins | - |
| One weapon | The chosen weapon is the mold, then lies behind the sparks, and the last sparks become the stars | The minigames should blend, not feel random |
| Assembly | A freeform bench instead of the grid (jush-ua's rework, see [ASSEMBLY_REWORK.md](../ASSEMBLY_REWORK.md)) | - |
| Parts per weapon | No limit to heads, handles or fittings. The same fitting twice gives its trait once | Building a double axe is fun, and orders can be more flexible |
| Feather wrap and balance ring | They only fit on a handle. The bow and the crossbow count as one | - |
| Heads per end | One on each end of a handle, except a double axe | Several heads could pile up on one end |
| Bow and crossbow | Finished without a handle. One can still be added | - |
| Extra heads | Each one is forged with all three minigames. Any weapon the player owns can be mixed in, and the first head decides what weapon it is | - |
| Orders for extras | Only some orders ask for them and pay more. The others ignore extras | - |
| Constellation lines | A happy order adds a line. It draws itself in the shop window | Ties the theme to the customers and gives a goal |
| New blueprints | The customer hands theirs over with the last line, with their own words | - |
| Sky map | Shows every constellation, only for looking | - |
| Difficulty | The rarity of the material decides how hard all four minigames are | - |
| Rare requests | They want more traits or heads and better quality, and only show up bit by bit | - |
| The shape to copy | Always stays visible | Remembering it as well was too hard |
| Rent | Due after every 5 orders. It grows each day and then stops growing | Coins piled up with nothing to use them for |
| Game over | When the rent cannot be paid. Constellations and weapons stay, the rest starts over | - |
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
| Checking exact star positions in the power puzzle | It refused shapes that were clearly right. The shape may now move, resize and wobble |
| Hammering along the weapon's outline | Less fun than random spots |
| Red sparks in the way of the next one | They broke the flow. Forks with a fake spark replaced them |
| A broken ring to mark the fake spark | Too hard to spot. A gold star and a blue dot replaced it |
| Losing the spark when letting go of the mouse | Not chosen. Letting go is free |
| Separate screens for supplies and for picking a weapon | Replaced by the sidebar |
| Customers walking in from the left | Replaced by popping up from behind the counter |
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
- Heat: 4 beats of 1.5 seconds at first. At the hardest, 8 beats that speed up towards 0.9 seconds, each up to 35% shorter or longer.
- Pour: 4 stars in 8 seconds at first, 6 in 10 seconds at the hardest. The trident gets about 1 second more, because its mold is the widest.
- Hammering: from 1.6 down to 1 second at the easiest, and from 1.2 down to 0.7 at the hardest. A fork every 4 or every 2 sparks, from the 5th on, with 0.3 seconds extra. Touching the fake cancels one good link.
- Constellations: 4 stars out of place at the easiest, 12 at the hardest.
- Rarity: Iron is common, Emberstone and Adderglass uncommon, Moonsilver rare. Uncommon requests start after 2 orders and rare ones after 5. Customers are happy from 60%, 70% and 80% quality. Every filled order still makes things a little harder, up to 8.
- Two new Iron requests, so that every customer has an easy one. New lines, wishes and prices for some of the others, so that rare ones want more and pay more.
- A hint costs 5 coins after the first one in each order.
- Materials and fittings are used up with each weapon. Blueprints are kept.
- Iron and handles are free, so nobody gets stuck. Axe and dagger are owned from the start.
- Extra heads use the same material and power as the first, and quality is the average of all heads. Orders for them start after 3 filled orders. The five new orders, their words and what they pay.
- The wrong weapon still earns a quarter of its price.
- Customers only ask for weapons the player has a blueprint for.
- All prices, character lines, and the names of materials, fittings and powers.
- The rent is 100 coins on day 1, 30 more each day, and at most 220. After a game over, customers start with easy requests again, and the hammer stays even though it was bought.
- Mouse and keyboard only, English only, one save.
- No Git LFS. Add it if the art files grow large.
