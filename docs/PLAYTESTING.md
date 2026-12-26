# Playtesting

## Every build

Play at least 6 orders, in the browser and on Windows.

- [ ] The game starts, and sound plays after the first click
- [ ] Dragging a star takes its lines along, and it stays where it is dropped
- [ ] Both powers of a material can be finished, and they give the right power
- [ ] Lines glow when they are right, and the shape finishes as soon as all of them glow
- [ ] Hammering: dragging links sparks, and missing one does not stop the game
- [ ] Hammering: at a fork, the real spark is a gold star, and the blue fake is never in its way
- [ ] A happy customer gives one line, and it can be drawn on the sky map
- [ ] Finishing a constellation teaches its blueprint
- [ ] After 6 orders, the shape disappears, and "Look again" brings it back
- [ ] Buying takes the right amount of money, and items show up when crafting
- [ ] Parts place, turn with R, and come off with right-click
- [ ] The assembly screen says what is missing
- [ ] Heat and pour work with both the mouse and Space
- [ ] Still holding Space when heat ends does not start the pour
- [ ] The mold has the shape of the weapon that was picked, for every weapon
- [ ] The last sparks fly to the stars. Choosing a power very quickly also works
- [ ] The reaction and the pay make sense for what was made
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
