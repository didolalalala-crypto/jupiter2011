# Melon Playground Lua Chip modes

Game modes to paste into the in-game **Lua Chip**:

| File | Mode | What it does |
|---|---|---|
| `1_wave_mode.lua` | Wave Mode | Creatures and weapons drop from the sky in waves; when they all die a bigger wave comes. |
| `2_chaos_rain.lua` | Chaos Rain | Random items and bombs keep raining down, with short slow motion moments. |
| `3_zero_gravity.lua` | Zero Gravity | Turns off (or flips) gravity for everything on the map; objects drift around. |
| `symbiote.lua` | Black Symbiote (paste at the end of the chip code, then save) | A black liquid creature in a glass jar that finds a host, transforms, hunts and eats (see below). |

## How to install

1. Place a **Lua Chip** on the map from the spawn menu.
2. Open the chip's code editor and delete what is in it.
3. Copy the whole content of one `.lua` file, paste it, save.
4. Activate the chip. The mode starts.
5. To stop, deactivate or delete the chip: time and gravity go back to normal.

Each file starts with a **SETTINGS** block (area width, drop height, wave length,
item list ...). Item names are the game's spawn aliases (`living_melon`, `pistol`, `crate` ...).

## Optional wires

All modes work without wiring anything. Optionally:

- Wave Mode: `difficulty` input; `wave`, `alive`, `timer`, `status` outputs.
- Chaos Rain: `rate` input (items per second); `dropped`, `status` outputs.
- Zero Gravity: `gravity` input (1 normal, 0 space, -1 upside down); `affected` output.

## Black Symbiote

Paste `symbiote.lua` at the **end** of the chip's example code (don't delete the example) and save.

- Fits the chip's default limit of 1000 instructions per tick. For smoother animation raise the limit in
  the chip's SETTINGS and write the same number after `LIMIT` at the top of the code.
- No piece collides with anything, so it can't push people or get stuck.
- People are found with the game's spawn codes (`living_melon`, `living_pumpkin` ...), then by body parts.
  If it still finds nobody, wire a person to the chip's `target` input.
- Jar -> crawls to a person -> places a syringe module and flows in -> transforms (1.5x) -> hunts.
  Fire and loud objects drive it out of a body; near fire the liquid melts.

## Note

Written against the Lua Chip API (`spawn.create`, `entity.all`, `env.setTimeScale`,
`camera.getPosition`, `OnSpawned` ...) but not tested in the game yet. If you get an
error, send the message from the chip's console.
