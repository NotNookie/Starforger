# Playtesting

## Every build

Play one order per mold in the browser and again on Windows. Include the trident and whip.

- [ ] The game starts, and sound plays after the first click
- [ ] Dragging a star takes its lines along, and it stays where it is dropped
- [ ] Both powers of a material can be finished, and they give the right power
- [ ] Lines glow when they are right, and the shape finishes as soon as all of them glow
- [ ] Shuffle gives a new tangle. Hint moves one star to its right spot: free once per order, then 5 coins
- [ ] Hammering: dragging links sparks, and missing one does not stop the game
- [ ] Hammering: at a fork, the real spark is a gold star, and the blue fake is never in its way
- [ ] A happy customer's new line draws itself in the shop window, and nobody else gets one
- [ ] With the 5th line, they hand over their blueprint, and the weapon is in the sidebar
- [ ] Finishing a constellation teaches its blueprint
- [ ] After 6 orders, the shape disappears, and "Look again" brings it back
- [ ] Buying takes the right amount of money, and items show up when crafting
- [ ] The dotted bench has no cell restrictions. Head, handles and fittings can be dragged to different positions
- [ ] Handle ends snap together when close, and fittings attach anywhere on the head or handle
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
- [ ] Check that losing focus pauses the forge until fresh input.
- [ ] Waiting costs no cooling time. Returning to a filled star never changes its grade. Early completion and timeout both reach hammering.
- [ ] Still holding Space when heat ends does not start the pour
- [ ] The mold has the shape of the weapon that was picked, for every weapon
- [ ] The last sparks fly to the stars. Choosing a power very quickly also works
- [ ] The reaction and the pay make sense for what was made
- [ ] The customer walks in, talks, and walks out after paying
- [ ] One click in the sidebar buys and uses an item. What costs too much is greyed out
- [ ] The Shop and Forge tabs go back and forth, and nothing is lost: picks, star puzzle, parts on the bench. They are gone while heating, pouring and hammering
- [ ] The sidebar only shows in the forge, and cannot be clicked during a minigame
- [ ] A bought fitting shows up in the parts list, and the weapon on the bench stays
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

Watch closely after the 6th order, when the shape starts disappearing. Do they understand what changed?

## Reporting a problem

```
What happened:
What I expected:
Steps to make it happen again:
Browser or Windows:
How bad: blocks play / annoying / small
```

Add a screenshot or clip if you can.
