# Alan's Better Isaac

A Lua mod for The Binding of Isaac: Repentance. It adds one boss retry per run, increases enemy health by 1%, and changes how Jacob and Esau, Lilith, and Isaac’s Heart play. It also adjusts heart drops, Angel Room chances, [item filtering](isaac-mods/alans%20better%20isaac/ITEM_FILTER.md) and [random rewards](isaac-mods/alans%20better%20isaac/BETTER_RNG.md).

## Install

On Linux, close the game and run these commands from the repository root.

```bash
bash install-isaac-mods.sh
bash install-isaac-mods.sh --status
```

The installer links the mod into Steam’s game directory. Existing copies are backed up under `mods-backup`. Set `ISAAC_DIR` to the game directory if detection fails. Restart the game after updating the checkout.

For manual installation on Windows or Linux, copy the entire `alans better isaac` folder from `isaac-mods` into the game's `mods` folder. Enable Alan's Better Isaac in the Mods menu.

## Tests

From the repository root with Lua installed, run

```bash
cd 'isaac-mods/alans better isaac'
for test in tests/*.lua; do lua "$test" || exit 1; done
```
