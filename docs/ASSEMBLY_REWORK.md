# StarForger weapon assembly

## Direction

Use an open constellation workbench for Put It Together. Parts move across the board like the old grid workflow, while the grid itself becomes a faint field of guide stars. It gives players a sense of placement without assigning parts to cells or locking fittings to pre-authored sockets.

Touching parts form one rigid assembly. Dragging or rotating any connected piece moves or turns that whole assembly. Hold Shift while dragging or rotating to work with one piece on its own, which disconnects it until it is snapped back on. The head, each handle segment and each fitting can be repositioned after placement. Handle endpoints snap to the head connector or another handle endpoint. Fittings snap anywhere along the head or a handle. Parts can sit loose while the player experiments, though every placed part must connect into one weapon before binding.

## Rules

- Handle segments are unlimited and never cost gold.
- A weapon requires a forged head and at least one handle. The bow and the crossbow have their own grip and need no handle, unless a head that needs one is joined on. More heads can be forged and joined on. The first one stays on the bench.
- Every handle must connect to a head, or to another handle by its endpoints. A head joins at either end of a handle, or anywhere along it.
- Each place takes one head. Only a second axe fits on the same end, mirrored, for a double axe (`BlueprintData.can_double`). A head that is dropped on an end turns to point away from the handle.
- Each fitting must touch the head or a handle. The feather wrap and the balance ring only fit on a handle, or on the bow and the crossbow, which have their own grip. There is no limit, and the same fitting can be used more than once.
- Moving a part can disconnect it. The build is incomplete until the player reconnects or removes the loose part.
- A successful edit resets binding progress. Selecting a part, missing a snap or looking around does not.
- Material and fitting stock is used once, after a successful binding reveal. Customer payment and handover stay unchanged.

## Bench interaction

The left tray keeps the available short handle, long handle and owned fittings. Players can drag from the tray or select a part and place it anywhere. Dragging a connected piece moves the rigid group. Hold Shift while dragging to pull one piece free. R rotates the connected group in quarter turns; Shift+R rotates one piece. F mirrors a head. Heads turn around their connector, so they stay joined. Right-click removes a handle, a fitting or an extra head. A removed head waits in the tray. Middle-drag pans, the wheel zooms, and Show whole weapon frames the current arrangement.

The guide field is made from staggered constellation dots. It helps with visual spacing but does not constrain placement. When a handle endpoint comes within 28 workbench pixels of another compatible endpoint, it magnetically snaps into place. A fitting snaps to the nearest point on the head or a handle within the same range. Parts outside snap range remain visible and movable as loose pieces.

A gold star marks the first socket. A mint ring previews a snap. Solid rings mark parts connected to the first head, and broken coral rings mark loose ones. The shaft can also snap sideways to a head socket.

The binding trail follows connected branches outward from the first head, regardless of placement order. The button shows progress as a percentage and a bar. Holding the button draws the path. Releasing, moving the pointer away, or losing focus pauses it. A fresh hold resumes. A successful edit resets it. Completion locks the workbench, frames the weapon for at least a second and then invokes the existing sale flow once after mouse release.

## Content data

Blueprints define one normalized handle connector position on the head artwork. The board uses this position to establish the first handle join. Handle segment length is stored on `PartData`. Fittings have no predefined attachment-point field. Their screen positions and turns belong to the current `WeaponAssembly` only.

## Integration and checks

- `WeaponAssembly` stores each component's freeform position and quarter-turn orientation. It validates that all handle endpoints lead back to the head and that every fitting touches the assembled weapon.
- `AssemblyBoard` draws the dotted guide, freeform pieces, snap previews, connection lines and binding trail. It handles drag, placement, rotation, removal, pan and zoom.
- `AssemblyScreen` owns part selection, stock visibility, weapon information, binding pause/resume and the reveal.
- `GameSession` validates material and fitting stock and prevents duplicate checkout. Handle length does not read or change the wallet.
- `ForgedWeapon` continues to carry the blueprint, power, traits and forge quality. The custom visual stays on the assembly screen.

The automated Godot 4.4 suite covers all valid order and blueprint combinations, connected and disconnected layouts, freeform fitting placement, part movement, long handle chains, binding and one-time sale. Manual Windows and Web export playtesting remains, including window resizing and moving parts off the visible area.

## Group movement

Heads and shafts form structural joints. A fitting follows the closest shaft within reach, otherwise the nearest eligible head. It cannot bridge loose groups. Dragging any attached part moves the group. The preview searches the group's joints for an external target and applies one translation to all members on release. Shift-drag separates one part. Panning or opening the handbook cancels an unfinished drag. Releasing a binding hold preserves its progress until the layout changes.
