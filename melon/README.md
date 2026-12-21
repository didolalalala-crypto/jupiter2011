# Melon Playground Lua Chip modes

Game modes to paste into the in-game **Lua Chip**:

| File | Mode | What it does |
|---|---|---|
| `1_wave_mode.lua` | Wave Mode | Creatures and weapons drop from the sky in waves; when they all die a bigger wave comes. |
| `2_chaos_rain.lua` | Chaos Rain | Random items and bombs keep raining down, with short slow motion moments. |
| `3_zero_gravity.lua` | Zero Gravity | Turns off (or flips) gravity for everything on the map; objects drift around. |
| `symbiote_1of3.lua` … `symbiote_3of3.lua` | Black Symbiote (3 parts, paste in order at the end of the chip code) | A black liquid creature in a glass jar that finds a host, transforms, hunts and eats (see below). |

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

The chip spawns a **glass jar** at the camera with a black liquid squirming inside.

1. Break the jar (or set the `release` input to 1). The liquid crawls to the nearest person and slips inside.
2. On its own it decides to transform when it sees prey: black spreads over the body, the body grows,
   white eyes appear. It chases people, shoots webs that freeze them, stretches a tendril arm to pull
   them in, and eats their heads. After a while it calms down and hides again.
3. **Fire** near the host: the host slows down and shakes, then the symbiote is pushed out.
   If the free liquid catches fire it burns and melts away for good.
4. **Loud things** near the host (radio, drums, horn, firework, machine gun ...): the host covers its ears;
   after too long the symbiote is pushed out.
5. After being pushed out it lies still and shivers for a while, then looks for a host again
   (preferring a different person). Rarely it switches hosts on its own.

Inputs (optional): `release` (open the jar), `transform` (1 = force transform), `debug` (1 = print the
names of things near the camera to the console). Outputs: `state`, `hostId`.

If it ignores people, turn on `debug`, look at the printed names and add the person's name to
`PERSON_NAMES` in SETTINGS (same for `HEAD_NAMES`, `HAND_NAMES`, `NOISE_NAMES`).
The chip can't draw new pictures, so the body is made of small objects tinted black. If you draw your own
blob in the Mod Editor, put its name in `BLOB_MOD`.

## Note

Written against the Lua Chip API (`spawn.create`, `entity.all`, `env.setTimeScale`,
`camera.getPosition`, `OnSpawned` ...) but not tested in the game yet. If you get an
error, send the message from the chip's console.
