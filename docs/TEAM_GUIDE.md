# Team guide

## Who does what

| Role | Owns | First job |
|---|---|---|
| Coder A, "Shop" | `screens/title`, `shop`, `supplies`, `blueprint`, `handover`, `sky_map` | Make a customer walking in feel alive |
| Coder B, "Forge" | `screens/forge`, `power`, `assembly`, and `components/shape_view` | Try heat and pour, and tune how hard they are |
| Artist 1, "Characters" | Customers, backgrounds | Orion and the shop background |
| Artist 2, "Weapons" | Power pictures, weapon parts, icons, buttons | The flame picture and the axe head |
| Music and playtest | `assets/audio`, `data/audio`, playtest notes | Shop music and the star link sound |

The split pairs one coder with one artist on each half of the game. It is only a suggestion, so swap names and jobs however you like.

`core/`, `autoloads/` and `project.godot` belong to both coders. Tell the other one before changing them.

## Sharing work with git

1. Pull before you start.
2. Make a branch for one task, such as `art/orion-portrait` or `code/pour-step`.
3. Commit small changes with a message that says what changed.
4. Open a pull request. One other person looks before it is merged into `main`.
5. `main` must always run.

Artists and music can use [GitHub Desktop](https://desktop.github.com), with no commands needed.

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
