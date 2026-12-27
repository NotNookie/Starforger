# Team guide

## Who does what

jush-ua is responsible for all the code, so they cover both coder rows. NotNookie makes the backgrounds.

| Role | Owns | First job |
|---|---|---|
| Coder A, "Shop" | `screens/title`, `shop`, `handover`, `day_end`, `sky_map`, and `components/sidebar`, `shop_room` | Make a customer walking in feel alive |
| Coder B, "Forge" | `screens/forge`, `power`, `assembly`, and `components/shape_view` | Try heat and pour, and tune how hard they are |
| Backgrounds, NotNookie | Shop and forge backgrounds | The shop background |
| Artist 1, "Characters" | Customers | Orion |
| Artist 2, "Weapons" | Power pictures, weapon parts, icons, buttons | The flame picture and the axe head |
| Music and playtest | `assets/audio`, `data/audio`, playtest notes | Shop music and the star link sound |

The split pairs one coder with one artist on each half of the game. It is only a suggestion, so swap names and jobs however you like.

`core/`, `autoloads/` and `project.godot` belong to both coders. Tell the other one before changing them.

## Sharing work

### Artists and music

You do not need GitHub or Godot.

1. Check the size, format and file name in the [asset guide](ASSET_GUIDE.md).
2. Send the finished file to a coder: Coder A for customers, backgrounds and shop sounds, Coder B for weapons, powers and forge sounds.
3. The coder puts it in the game and shows you how it looks.

Keep your own working files, such as Krita files, somewhere safe.

### Playtester

Ask a coder for the newest version of the game. The [playtesting guide](PLAYTESTING.md) says what to look for.

### Coders

The project is at [github.com/NotNookie/Starforger](https://github.com/NotNookie/Starforger). It is public, so never put passwords or private files in it.

Once:

1. Accept the invite to the project, so you can upload.
2. Clone it with GitHub Desktop, or with `git clone https://github.com/NotNookie/Starforger.git`.
3. Open it in **Godot 4.4**, like the [README](../README.md) says.

Every time:

1. Pull before you start.
2. Make your change, and check that the game still runs with F5.
3. Commit small changes with a message that says what changed.
4. Pull again, then push straight to `main`. No pull requests needed.
5. `main` must always run, because everyone gets your change right away.

### Avoiding trouble

- **One person per scene file at a time.** Two people editing the same `.tscn` causes conflicts that are painful to fix. Say in chat when you take one.
- **Commit `.import` and `.uid` files** along with the file they belong to.
- **Move and rename files inside Godot**, never in File Explorer, or links break.
- **Never commit `.godot/` or `build/`.** Git already ignores them.
- If `project.godot` changed for no reason you know, do not commit it.

## When is a task done?

- It works when you press F5 and play through that part.
- There are no red errors in Godot's Output panel.
- For code, the tests pass.
- Someone else has tried it.
