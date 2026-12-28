# Playtesting

## Every build

Play one order per mold in the browser and again on Windows. Include the trident and whip.

- [ ] The game starts, and sound plays after the first click
- [ ] Buttons, purchases and the forge steps all make a sound. If not, the export was made without the sound files
- [ ] Dragging a star takes its lines along, and it stays where it is dropped
- [ ] Both powers of a material can be finished, and they give the right power
- [ ] Lines glow when they are right, and the shape finishes as soon as all of them glow
- [ ] A shape that looks right is never refused, and one that looks wrong never finishes. If either happens, take a screenshot before moving anything
- [ ] Shuffle gives a new tangle. Hint moves one star to its right spot: free once per order, then 5 coins
- [ ] Hammering: dragging links sparks, and missing one does not stop the game
- [ ] Hammering: at a fork, the real spark is a gold star, and the blue fake is never in its way
- [ ] A happy customer's new line draws itself in the shop window, and nobody else gets one
- [ ] With the 5th line, they hand over their blueprint, and the weapon is in the sidebar
- [ ] Finishing a constellation teaches its blueprint
- [ ] The shape to copy stays visible until the puzzle is finished
- [ ] Buying takes the right amount of money, and items show up when crafting
- [ ] The dotted bench has no cell restrictions. Head, handles and fittings can be dragged to different positions
- [ ] Handle ends snap together when close, and fittings attach anywhere on the head or handle. The feather wrap and the balance ring only fit on a handle
- [ ] A bow and a crossbow can be bound without a handle, and the line follows the weapon
- [ ] Forge a second axe head and drop it on the first one. It should flip by itself and look like a double axe
- [ ] A second hammer head only fits on the other end of the handle, and points away from it
- [ ] A head that you turned with R or F joins without turning back
- [ ] The note with the order is there in every step, also after Hide shelf
- [ ] A click on the note enlarges it, and another click or key puts it back
- [ ] The note can be dragged anywhere in the forge, stays there, and goes back up when dropped on its spot
- [ ] Right-click an extra head: it goes to the parts list and can be put back
- [ ] Buy the same fitting twice and use both. Try a silly amount of heads, handles and fittings
- [ ] An order that hints at two heads is clear enough, and worth the extra work
- [ ] R rotates loose and installed parts, and right-click removes installed handles and fittings
- [ ] All parts must connect into one weapon before binding
- [ ] Short and long segments extend the weapon without charging gold
- [ ] Moving a connected part away makes the build incomplete until it is moved back or reconnected
- [ ] Releasing, losing focus or leaving the bind button pauses the constellation trail; a fresh hold resumes it
- [ ] A successful edit resets binding progress, while a missed snap leaves it unchanged
- [ ] The completed weapon remains on the assembly screen for its reveal, then opens handover once
- [ ] Assembly shows weapon information without predicting the customer’s verdict
- [ ] Click and Space both start the bellows. Tap on each meeting with sound off. Check early, late and missed taps.
- [ ] Try A/D, arrows and mouse steering. Release to coast, reverse to brake and release the mouse outside the board.
- [ ] Iron feels easy, Emberstone and Adderglass medium, and Moonsilver hard, in all four minigames
- [ ] Moonsilver is hard but fair: can you reach 80% quality after some practice?
- [ ] Rare requests feel worth the extra work, and do not come too early (after 5 orders)
- [ ] The bellows: steady with Iron at first, uneven with the others. Is it still fair with Moonsilver?
- [ ] The pour: only the glowing star fills, and it is clear which one is next. Is there enough time with Moonsilver?
- [ ] Check that losing focus pauses the forge until fresh input.
- [ ] Wait during Pour. There is no timeout. Pass between the gold marks and revisit a star. Its first grade must stay fixed. Fill every star to reach Hammer.
- [ ] Still holding Space when heat ends does not start the pour
- [ ] The mold has the shape of the weapon that was picked, for every weapon
- [ ] The last sparks fly to the stars. Choosing a power very quickly also works
- [ ] The reaction and the pay make sense for what was made
- [ ] The customer pops up behind the counter, talks, and ducks down after paying
- [ ] One click in the sidebar buys and uses an item. What costs too much is greyed out
- [ ] The Shop and Forge tabs go back and forth, and nothing is lost: picks, star puzzle, parts on the bench. They are gone while heating, pouring and hammering
- [ ] The sidebar only shows in the forge, and keeps purchases disabled during a minigame while Handbook stays available
- [ ] A bought fitting shows up in the parts list, and the weapon on the bench stays
- [ ] After 5 orders the rent is due. Paying starts the next day. Closing the game does not skip it
- [ ] Without enough coins it is game over. Constellations and weapons stay, the rest starts over
- [ ] The rent is a worry, but not hopeless. Which day did you reach?
- [ ] Money, supplies and the sky map are still right after closing and reopening

Then try to break it: click fast, drag off the edge, resize the window, spend all the money, make the wrong weapon.

To start fresh, delete `save.json`. In Godot, choose Project > Open User Data Folder.

## Watching someone new play

Do not explain anything. Write down where they stop, what they say, and what they click that does nothing. Then ask:

1. What did the customer want? How did you know?
2. Why do you think they paid that much?
3. How did you decide which power to make?
4. When you moved the stars, did you ever think it was right but nothing happened?
5. Was the hammering too easy, too hard, or about right? How did you tell the fake sparks apart?
6. Which part was the most fun, and which was the dullest?
7. Would you serve another customer?

## Reporting a problem

```
What happened:
What I expected:
Steps to make it happen again:
Browser or Windows:
How bad: blocks play / annoying / small
```

Add a screenshot or clip if you can.

## Aquarius and handbook checks

- [ ] Ask a new player to explain the orbiting forks clue and find their first journal entry without prompting. Record their interpretation.
- [ ] Check the five sky columns at 1280 x 720. Verify the reward appears on the fifth happy Aquarius delivery, once across reload. Forge and deliver the night post crossbow.
- [ ] Hold both Pour brakes, release each first in turn and switch window focus. Check the gold marks on a curved groove.
- [ ] Open Handbook during each forge step, a recap, a star drag and a half-bound weapon. Confirm no time or coins are lost, and no held input carries through.
- [ ] Remove a fitting, quit before delivery, reload, then lose the shop. Check that the journal survives and completed lessons stay retired.
- [ ] Drag two groups together by the far end. Check preview, release, rotation, Shift separation and rebinding.
