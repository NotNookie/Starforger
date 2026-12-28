# Game design

## The idea

You run a forge among the stars. Your customers are constellations: characters who walk in, tell you what they need, and pay for what you make. Each one has their own personality and their own requests.

References: **Roughly Crafted** by Possum Riot for building weapons to suit a customer, and the research screen in the **Relics** Minecraft mod for connecting dots to uncover a picture.

The jam's theme is **constellation**, and every game must include **connecting the dots**. So the customers are constellations, and connecting stars is the main action: it gives a weapon its power, it is how you hammer, and each happy customer adds a line to their own constellation.

## The loop

| Step | What the player does | What it decides |
|---|---|---|
| 1. Customer | Listens to the request | What the weapon should be and do |
| 2. Weapon | Presses **Start forging**, then picks a weapon in the sidebar, and so its mold | The weapon type |
| 3. Forge | Picks a material in the sidebar, times the bellows, tilts the mold, then **links sparks** to hammer | The material sets which powers are possible. Skill sets the quality |
| 4. Power | Chooses one of the material's powers, then **rearranges its constellation** | The power |
| 5. Assembly | Buys fittings in the sidebar, then arranges the parts on a freeform bench, connects them, and holds to bind them | Shape and fittings customize the weapon. Fittings add extra traits |
| 6. Handover | Watches the reaction and gets paid | Money. A happy customer's constellation also gets a new line, and the last line comes with a new blueprint |

One customer comes at a time. There is no clock: a day is 5 filled orders, and then the **rent** is due (see Rules).

## The shop and the sidebar

- **The shop** fills the whole screen. Customers pop up from behind the counter, and duck down again once they have paid. **Start forging** leads to a darker forge room, where the weapon is made.
- **Shop and Forge tabs** at the top left go back and forth between the two rooms. The weapon waits exactly as it was left, even a half-solved star puzzle. The tabs are gone while heating, pouring and hammering.
- **The sidebar** is only there in the forge, on the right. It is both the supply shop and the inventory. It shows the coins and only what the current step needs: weapons, then materials, then fittings.
- **One click buys and uses** a weapon or material. The price is on the button, and it is greyed out if the player cannot afford it. A bought fitting goes into the parts list of the assembly.
- During the minigames the sidebar stays, but dimmed.
- The stars on a material show how rare it is.

## Making the power

- Each material offers 2 powers. The player sees both shapes and picks the one the customer needs. Picking the wrong one gives the wrong power.
- The stars of that constellation are already joined by lines, but some are in the wrong place. Dragging a star stretches its lines along with it.
- A small picture beside the board shows the shape to copy. Both have the same faint grid.
- **A line glows gold when it is right:** the game lays the whole shape over the stars where it fits best, and both ends of the line are close to their spots. Lines that cross where they should not never glow. When every line glows and the star is let go, the shape settles into place and the picture appears in colour. Stars never lock.
- It is meant to be forgiving. The shape may be built anywhere on the board, bigger, smaller or a bit wobbly.
- It gets harder: a common material has about 4 stars out of place, and a rare one up to 12 (see Rarity). The shape to copy always stays visible.
- **Shuffle** scrambles the stars again, with the same number out of place. It is free.
- **Hint** moves one wrong star to its right spot and turns it gold. The first hint of each order is free, and every one after that costs 5 coins. Hints follow the shape the player is already building, even away from the middle.

The older version, drawing the shape in fog, is in the [vault](../vault/README.md).

## Heating and pouring

The forge connects stars through heat and flowing metal. Each stage continues after mistakes.

- **Heat.** Click or press Space to start. Tap once when each pair of lights meets at the ore. At the easiest there are four steady beats. Harder ones are uneven, so counting along does not work, and they speed up. The hardest has eight. A missed pair leaves a gap. The ore melts after the last pair.
- **Pour.** Hold A/D, the arrow keys or either side of the mold to tilt toward the corresponding end. Hold Space or the center of the mold to brake quickly. Release to coast. One star glows at a time, and only that one can be filled, so the metal goes back and forth. Gold ticks mark the capture interval along the groove. The first pass sets the grade. The slower the metal arrives, the better the score. The first tilt starts the pour. There is no countdown, so take the time needed to line up each star. Fill every star to finish. Slower arrivals earn better scores, with a wider slow-speed range for strong results. The easiest has four stars on a short route. The hardest has six stars on a longer route. Each weapon has its stars in different places.
- **A rarer material makes both harder** (see Rarity).

## Put it together

- The dotted workbench has no cell occupancy. Drag the head, handle segments and fittings to any clear-looking position, then move installed pieces again whenever needed. Press R to rotate a selected piece. Nearby handle ends and fitting anchors magnetically snap together.
- Build a handle from as many short or long segments as desired. Adding length does not charge gold.
- Two distinct fittings can sit anywhere on the head or along a handle. The feather wrap and the balance ring only fit on a handle, or on the bow and the crossbow, which have their own grip. Every piece must connect into one weapon before binding. A piece moved away can be snapped back into the build. Right-click an installed part to remove it. Changes to the weapon clear any binding progress.
- Holding the bind button draws a constellation through the installed fittings and handle joints. Releasing, losing focus or moving away pauses the trail. A fresh hold resumes it. When the final star connects, the full weapon stays visible on the workbench before the existing handover.
- The assembly summary shows the weapon, power, traits and segment count. It gives no customer-match hints.

## One weapon, all the way

The steps should feel like making one thing, not like separate games:

1. **Heat:** a raw lump in the colour of the chosen material starts to glow.
2. **Pour:** it fills a mold in the shape of the chosen weapon.
3. **Hammer:** that same weapon lies faintly behind the sparks and cools down to the colour of its material.
4. **Power:** the last sparks stay behind, fly off, and become the stars of the two powers. The stars of the chosen power then fly to the board, ready to be rearranged.

## Hammering

- The player holds the mouse button and drags from spark to spark, 20 in all. Each one pops up in a random spot.
- The first spark lasts 1.4 seconds and the last 0.8.
- **Forks:** every 4 sparks with an easy material and every 2 with the hardest, from the 5th on, two sparks appear at once in different directions. Faint lines run to both, like a branching constellation. One is fake.
- The real one is a **gold star** and the fake is a **round blue dot**, so shape and colour both tell them apart. Forks last 0.3 seconds longer, so there is time to choose.
- Touching the fake cancels one good link. The real one still counts if the player gets there in time.
- A missed spark lowers the quality, and the next one appears. Nobody gets stuck.
- Nothing fades until the player touches the first spark. Letting go of the mouse button is fine.

## The customers' constellations

- Each customer has a constellation with 5 lines. **Every happy order adds one line, and it draws itself.**
- The shop window shows the constellation of whoever is at the counter. After they pay, the new line shoots from star to star there. Missing lines are faint and dashed.
- With the last line, the customer says something special and hands over a blueprint that cannot be bought. They then have a new order for it.
- The **sky map** shows all the constellations. It is only for looking, and opens from the shop. Selecting one shows its customer and the weapon it teaches on a card.

## Rules

**Requests.** Some customers name the weapon and hint at the rest. Others only describe a need, and more than one weapon may do. They never name the power, material or fitting.

**Assembly.** A weapon needs a forged head and at least one handle segment. The bow and the crossbow have their own grip, so they need no handle. Beyond that there is no limit to heads, handles or fittings. Two fittings of the same kind give their trait once. Every part must be connected to the same assembly. Material and fitting stock is consumed only after binding completes.

**Extra heads.** "Forge another head" in the sidebar goes back through heating, pouring and hammering for one more head, from the same material. Any weapon the player owns can be mixed in. The new head lies beside the weapon until it is joined to a handle. Each end of a handle takes one head. Only a second axe fits on the same end, mirrored, which makes a double axe. It gets the power the weapon already has. The first head decides what kind of weapon it is.

**Rarity.** The material decides how hard its minigames are and how much its customers want.

| | Common | Uncommon | Rare |
|---|---|---|---|
| Materials | Iron | Emberstone, Adderglass | Moonsilver |
| Heat, pour, hammering and stars | Easy | Medium | Hard |
| Customers ask from | The start | 2 filled orders | 5 filled orders |
| They want | One trait | One trait, or one and an extra head | At least two traits or extra heads |
| Quality that makes them happy | 60% | 70% | 80% |
| Full price | 50 to 75 | 80 to 115 | 120 to 145 |

Filled orders also make every material a little harder, up to 8 orders. The sidebar shows the rarity, and the request never does. The quality above is with every wish met. A rare customer is never happy when one is missing.

**Orders for extra heads.** A few customers hint at them and pay more. Each missing extra head counts like a missing trait. Everyone else ignores extras. These orders start after 3 filled orders.

**Quality.** With more than one head, it is their average. Hammering is half. Heat and pour are a quarter each. Heat averages the timing grades of all pairs. Pour averages the speed grades at all stars. Slower arrivals score higher. Missed pairs earn zero. Pour waits for every star. For the hammer, it is the share of sparks linked in time, and each fake spark touched cancels one.

**Pay.** Half the score is the right power and traits, and half is quality. The customer pays that share of their full price. The wrong weapon earns a quarter of what it would have. While putting the weapon together, the bench always shows what the customer would pay for it now, the most they pay, and the price of the supplies in it.

**Days and rent.** After the fifth order of the day the shop closes and the rent is due. It is 100 coins on day 1, then 30 more each day, and never more than 220. The day, the rent and the orders left are always on screen. Closing the game does not skip it.

**Game over.** A player who cannot pay loses the shop. Coins, supplies and the day count start over, and customers begin with easy requests again. Constellations and every weapon they can make stay.

**Money.** The player starts with 60 coins. Blueprints are kept forever. Materials and fittings are used up when the weapon is handed over. Iron and handles are free and never run out.

Customers only ask for something the player has every blueprint for.

## Demo content

| Customer | Asks for | Best answer | Full price |
|---|---|---|---|
| Orion, a serious hunter | An axe for a beast that heals and hates fire | Axe, Burning, Jagged edge | 80 |
| | An axe that thick hide cannot chip | Axe, Sturdy, Jagged edge | 55 |
| | Something for a quick quarry in the dark, that leaves a trail | Axe or dagger, Moonlit, Feather wrap and Jagged edge | 120 |
| | An axe that heals and swings true | Axe, Reborn, Balance ring | 80 |
| | An axe that bites both ways | Double axe, Burning, Jagged edge | 115 |
| | *After the constellation:* a bow the herd can't see | Bow, Unseen, Balance ring | 95 |
| Taurus, loud but kind | A hammer that won't snap and leaves things sitting down | Hammer, Sturdy, Lead core | 65 |
| | Something to chop fence posts, for shaky hands | Axe, Sturdy, Balance ring | 50 |
| | Something to cool a rival right off, in a strong current | Hammer or axe, Frozen, Lead core and Balance ring | 120 |
| | A hammer for the wall in front and the wall behind | Double hammer, Burning, Balance ring | 115 |
| | A hammer with more things on it than the other fellow's | Hammer, Frozen, Balance ring, Jagged edge and Lead core | 145 |
| | *After the constellation:* a flail that comes back | Flail, Magnetic, Lead core | 75 |
| Scorpio, charming and dangerous | Something for a sleeve that works after they leave | Dagger, Venomous, Feather wrap | 80 |
| | A dagger whose cut never closes | Dagger, Venomous, Jagged edge | 85 |
| | A dagger that follows them home | Dagger, Magnetic, Feather wrap | 60 |
| | A blade on both ends | Double dagger, Venomous, Feather wrap | 110 |
| | *After the constellation:* a light whip that stops people cold | Whip, Frozen, Jagged edge and Feather wrap | 135 |
| Pisces, dreamy, weepy and never of one mind | A dagger that shows the way in deep, dark water, for tired arms | Dagger, Moonlit, Balance ring and Feather wrap | 120 |
| | A dagger that swims back, only for bonking crabs | Dagger, Magnetic, Lead core | 55 |
| | Something nobody notices, in case they swim away | Dagger or axe, Unseen, Feather wrap | 80 |
| | A hammer that forgives them and makes others sleepy | Hammer, Reborn, Lead core | 85 |
| | Something that chops and stabs | Axe and dagger, Frozen, Lead core | 140 |
| | *After the constellation:* the trident from their dream | Trident, Burning, Feather wrap | 100 |
| Aquarius, eccentric inventor | Automatic lumberjack against a meteorite | Axe, Sturdy, Balance ring | 60 |
| | Cutlery in orbit | Dagger, Magnetic, Feather wrap | 65 |
| | Repair a tabletop earthquake | Hammer, Reborn, Lead core | 100 |
| | Restart a pocket volcano | Axe, Burning, Balance ring | 90 |
| | Spinning escape tunnel | Dagger, Moonlit, Feather wrap and Balance ring | 125 |
| | Deliver the night post | Mechanical Crossbow, Moonlit, Feather wrap and Balance ring | 140 |

Aquarius can visit after the opening customer. Each experiment stands alone. The shop draws from eligible orders and avoids consecutive visits by the same customer when possible. Two experiments use starter gear, two need uncommon materials after two deliveries, and two need rare materials after five. The hammer and crossbow also require ownership.

Pisces is two figures who speak as one "we", with the personality of the real star sign: sensitive, dreamy and pulled in two directions.

| Blueprint | How to get it |
|---|---|
| Axe, Dagger | Owned from the start |
| Hammer | 60 coins |
| Bow | Finish Orion's constellation |
| Flail | Finish Taurus's constellation |
| Whip | Finish Scorpio's constellation |
| Trident | Finish Pisces' constellation |
| Mechanical Crossbow | Five happy deliveries to Aquarius |

| Material | Powers and their shapes | Price |
|---|---|---|
| Iron | Sturdy (shield) or Magnetic (magnet) | Free |
| Emberstone | Burning (flame) or Reborn (phoenix) | 16 |
| Adderglass | Venomous (serpent) or Unseen (eye) | 16 |
| Moonsilver | Moonlit (moon) or Frozen (snowflake) | 20 |

| Fitting | Trait | Price |
|---|---|---|
| Balance ring | Steady | 12 |
| Jagged edge | Bleed | 14 |
| Lead core | Stun | 14 |
| Feather wrap | Swift | 12 |

**The names, personalities, lines and prices are first drafts.** Change them freely.

## Not in the demo

Combat, a clock, and drawing molds by hand.

## Questions for the team

- Is hammering hard but fair? Do players finish with a steady hand or give up?
- Should the assembly screen show how well the parts fit the request, or stay a guess until the handover?
- Is the rent exciting, or just stressful? Coins above the rent still have no use once the hammer is bought. Forge upgrades are one idea.
- Does rearranging feel enough like connecting the dots for the jam theme?
- Is 5 happy orders the right amount for a new blueprint?

## Settings

A wheel for the music and a wheel for the sounds, and fullscreen. The stars around a wheel connect as it gets louder. Drag around it, scroll over it or use the arrow keys. All the way down is off. The game remembers the settings.

They open from the title screen, the shop and the handbook, which is how to reach them from the forge. The game waits while they are open.

## Handbook and discovery

Press H or use Handbook in the shop or forge. H and Esc close the book. The current activity pauses, including recap transitions. Tap to resume Heat, tilt to resume Pour, or click to resume Hammer. Extra shelf tips shorten after the first order and retire after three deliveries.

A material enters the journal when selected, a power when confirmed and a fitting when placed. Taking a fitting off or losing the shop keeps the discovery. Blueprint entries follow ownership. The handbook gives clues without solving a customer request or spending puzzle hints.
