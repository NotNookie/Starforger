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

One customer comes at a time, and there is no time limit.

## The shop and the sidebar

- **The shop** fills the whole screen. Customers walk in from the left, stand at the counter, and walk out the same way once they have paid. **Start forging** leads to a darker forge room, where the weapon is made.
- **Shop and Forge tabs** at the top left go back and forth between the two rooms. The weapon waits exactly as it was left, even a half-solved star puzzle. The tabs are gone while heating, pouring and hammering.
- **The sidebar** is only there in the forge, on the right. It is both the supply shop and the inventory. It shows the coins and only what the current step needs: weapons, then materials, then fittings.
- **One click buys and uses** a weapon or material. The price is on the button, and it is greyed out if the player cannot afford it. A bought fitting goes into the parts list of the assembly.
- During the minigames the sidebar stays, but dimmed.

## Making the power

- Each material offers 2 powers. The player sees both shapes and picks the one the customer needs. Picking the wrong one gives the wrong power.
- The stars of that constellation are already joined by lines, but some are in the wrong place. Dragging a star stretches its lines along with it.
- A small picture beside the board shows the shape to copy. Both have the same faint grid.
- **A line glows gold when it is right:** it points the right way and is roughly the right length. When every line glows and the star is let go, the shape settles into place and the picture appears in colour. Stars never lock.
- It is meant to be forgiving. The shape may be built anywhere on the board, bigger, smaller or a bit wobbly.
- It gets harder: the first order has 4 stars out of place, and each order after it adds one more. **After 6 orders, the shape to copy disappears after 6 seconds.** The "Look again" button shows it for another 6 seconds, as often as the player likes.
- **Shuffle** scrambles the stars again, with the same number out of place. It is free.
- **Hint** moves one wrong star to its right spot and turns it gold. The first hint of each order is free, and every one after that costs 5 coins. Hints follow the shape the player is already building, even away from the middle.

The older version, drawing the shape in fog, is in the [vault](../vault/README.md).

## Heating and pouring

The forge connects stars through heat and flowing metal. Each stage continues after mistakes.

- **Celestial Bellows.** Click or press Space to start. Tap once when each pair of lights meets at the ore. Four pairs cross in six seconds. A missed pair leaves a gap. The ore melts after the last pair.
- **Gravity Casting.** Hold A/D, the arrow keys or either side of the mold to tilt toward the corresponding end. Release to coast and reverse to brake. The first tilt starts eight seconds of cooling. Each star scores on first contact. Fill every star or let the timer expire to move on.

## Stellar Binding

- The dotted workbench has no cell occupancy. Drag the head, handle segments and fittings to any clear-looking position, then move installed pieces again whenever needed. Press R to rotate a selected piece. Nearby handle ends and fitting anchors magnetically snap together.
- Build a handle from as many short or long segments as desired. Adding length does not charge gold.
- Two distinct fittings can sit anywhere on the head or along a handle. Every piece must connect into one weapon before binding. A piece moved away can be snapped back into the build. Right-click an installed part to remove it. Changes to the weapon clear any binding progress.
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
- **Forks:** about every 3 sparks, from the 5th on, two sparks appear at once in different directions. Faint lines run to both, like a branching constellation. One is fake.
- The real one is a **gold star** and the fake is a **round blue dot**, so shape and colour both tell them apart. Forks last 0.3 seconds longer, so there is time to choose.
- Touching the fake cancels one good link. The real one still counts if the player gets there in time.
- A missed spark lowers the quality, and the next one appears. Nobody gets stuck.
- Nothing fades until the player touches the first spark. Letting go of the mouse button is fine.

## The customers' constellations

- Each customer has a constellation with 5 lines. **Every happy order adds one line, and it draws itself.**
- The shop window shows the constellation of whoever is at the counter. After they pay, the new line shoots from star to star there. Missing lines are faint and dashed.
- With the last line, the customer says something special and hands over a blueprint that cannot be bought. They then have a new order for it.
- The **sky map** shows all the constellations. It is only for looking, and opens from the shop.

## Rules

**Requests.** Some customers name the weapon and hint at the rest. Others only describe a need, and more than one weapon may do. They never name the power, material or fitting.

**Assembly.** A weapon needs its forged head and at least one handle segment. It can hold 2 distinct fittings. Every part must be connected to the same assembly. Material and fitting stock is consumed only after binding completes.

**Quality.** Hammering is half. Heat and pour are a quarter each. Heat averages the timing grades of all pairs. Pour averages the speed grades at all stars. Slower arrivals score higher. Untouched stars and missed pairs earn zero. For the hammer, it is the share of sparks linked in time, and each fake spark touched cancels one.

**Pay.** Half the score is the right power and traits, and half is quality. The customer pays that share of their full price. The wrong weapon earns a quarter of what it would have.

**Money.** The player starts with 60 coins. Blueprints are kept forever. Materials and fittings are used up when the weapon is handed over. Iron and handles are free and never run out.

Customers only ask for something the player has a blueprint for.

## Demo content

| Customer | Asks for | Best answer | Full price |
|---|---|---|---|
| Orion, a serious hunter | An axe for a beast that heals and hates fire | Axe, Burning, Jagged edge | 70 |
| | Something for a quick quarry in the dark | Axe or dagger, Moonlit, Feather wrap | 70 |
| | An axe that heals and swings true | Axe, Reborn, Balance ring | 70 |
| | *After the constellation:* a bow the herd can't see | Bow, Unseen, Balance ring | 85 |
| Taurus, loud but kind | A hammer that won't snap and leaves things sitting down | Hammer, Sturdy, Lead core | 65 |
| | Something to chop fence posts, for shaky hands | Axe, Sturdy, Balance ring | 50 |
| | Something to cool a rival right off | Hammer or axe, Frozen, Lead core | 70 |
| | *After the constellation:* a flail that comes back | Flail, Magnetic, Lead core | 85 |
| Scorpio, charming and dangerous | Something for a sleeve that works after they leave | Dagger, Venomous, Feather wrap | 70 |
| | A dagger whose cut never closes | Dagger, Venomous, Jagged edge | 75 |
| | A dagger that follows them home | Dagger, Magnetic, Feather wrap | 60 |
| | *After the constellation:* a whip that stops people cold | Whip, Frozen, Jagged edge | 90 |
| Pisces, dreamy, weepy and never of one mind | A dagger that shows the way in deep, dark water | Dagger, Moonlit, Balance ring | 65 |
| | Something nobody notices, in case they swim away | Dagger or axe, Unseen, Feather wrap | 70 |
| | A hammer that forgives them and makes others sleepy | Hammer, Reborn, Lead core | 75 |
| | *After the constellation:* the trident from their dream | Trident, Burning, Feather wrap | 90 |

Pisces is two figures who speak as one "we", with the personality of the real star sign: sensitive, dreamy and pulled in two directions.

| Blueprint | How to get it |
|---|---|
| Axe, Dagger | Owned from the start |
| Hammer | 60 coins |
| Bow | Finish Orion's constellation |
| Flail | Finish Taurus's constellation |
| Whip | Finish Scorpio's constellation |
| Trident | Finish Pisces' constellation |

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

Combat, a time limit, and drawing molds by hand.

## Questions for the team

- Is 6 orders the right moment to start hiding the shape? Is 6 seconds long enough to remember it?
- Is hammering hard but fair? Do players finish with a steady hand or give up?
- Should the assembly screen show how well the parts fit the request, or stay a guess until the handover?
- What is the player saving up for once they own every blueprint?
- Does rearranging feel enough like connecting the dots for the jam theme?
- Is 5 happy orders the right amount for a new blueprint?
