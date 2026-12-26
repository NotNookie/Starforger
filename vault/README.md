# Vault

Ideas we set aside but may bring back. They still work and are still tested, but nothing in the game opens them.

## Fog power (`fog_power/`)

The power puzzle where stars are connected in the fog to draw one of two hidden pictures. It was replaced by rearranging a constellation.

**To bring it back:** in `screens/main/main.gd`, change the `POWER` line to `res://vault/fog_power/fog_power_screen.tscn`. Nothing else is needed, because both puzzles use the same skies in `data/skies/`.
