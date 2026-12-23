# Cube of Knowledge

A **Lua Chip** mod for Melon Playground / Melon Sandbox (game version 36.0+).

A diamond-shaped crystal with a question mark floats in the scene, circled by seven symbols. Interact with it: it rises, the
symbols suddenly shoot into it, and it bursts into blinding light. A shock wave like the one of the nuclear bomb races over the map.
It hurts nobody, and every NPC it passes through starts to think, whatever kind it is (melons, humans, robots, NPCs from mods).
They learn, remember, talk, invent, build villages that grow into cities, found countries, go to war and make peace.

> **Status:** tested in a scene that imitates the game, not in the game itself. See "What we don't know" below.

## Setup

1. Open a **Lua Chip**, delete everything in it and paste **`CubeOfKnowledge_CHIP.txt`** (one paste, 920 lines).
2. Put the NPCs you like into the scene. With fewer than six, the chip adds copies of them.
3. Run the game. After three to five seconds the crystal appears. Activate the chip, or grab and move the crystal.
   If nobody touches it for 25 seconds, it starts by itself.

Nothing has to be wired.

**Why does the code look so short?** A Lua Chip reads only the first 100,000 characters and ignores the rest. The readable script
(`CubeOfKnowledge.lua`) is twice as long, so `tools/chip.py` shortens the names inside. It is still plain Lua. Packed code is no way
out: it freezes the game when the chip is saved.

The console shows which object names work (`[cube] object crate_wood: ok`) and four stages: `[cube] 1/4` the code is running, `2/4` the crystal is built, `3/4` started, `4/4` the wave is running. If not
even the first one appears, the chip did not read the whole code. If something goes wrong, the line number of the first error also appears in
red in the sky.

### Optional wires

| Input | What it does |
|---|---|
| `array_entity.npcs` | The NPCs that should become smart (only needed if the chip can't find them) |
| `num.start` | Starts the crystal from a button |
| `num.speed` | Sets the speed (0.5-40) |

| Output | Content |
|---|---|
| `string.chat`, `string.event`, `string.status` | Last thing said, last event, status line |
| `num.population`, `num.iq`, `num.speed_now` | Numbers |
| `string.debug` | Diagnostic report |

## Speed bar

It appears at the top of the screen after the awakening. Drag the white knob: 0 (pause), 0.5, 1, 2, 3, 5, 10, 20, 40.
Activating the chip again also goes one step up. Up to x3 NPCs walk with physics; above that they slide like a time-lapse.

## What the NPCs can do

- **Smart from the start:** they speak clearly, make plans and get to work. Their starting minds were evolved beforehand over about
  26,880 simulated lives.
- **IQ only goes up:** newborns and newcomers start at the community's level, and the dead leave their knowledge to those close to them.
  (IQ is an in-game score made of experience, skills and known discoveries.)
- **Learning:** every NPC has its own small network (16 inputs, 18 actions). Results change its decisions, it replays recent experiences
  while sleeping, and it learns from experts by talking. Children inherit a mix of their parents' minds.
- **Memory:** who hit them, who helped, where resources are, which mixes failed, when you lifted them into the air. It lasts as long as the
  scene is open.
- **Discoveries:** 24 of them, from fire and the axe to steel, the car and the skyscraper. What they know becomes a part of the next idea:
  gears and wood make a wheel, a wheel and an engine make a car. Nobody tells them the recipes.
- **Inventions:** they design their own tools, test a shape and keep what works: "the Starwing hammer".
- **Vehicles:** carts and cars for long ways, which also carry more.
- **Towns:** 19 kinds of buildings: hut, house, farm, windmill, workshop, factory, well, market, school, library, hospital, campfire,
  triumphal arch, Crystal Monument, wall, tower, castle, town hall, a great temple, and skyscrapers with up to 20 floors.
- **Politics:** leaders, tension, war, surrender, conquest, peace, revolts and new colonies. Leaders learn from how their wars end.
- **Conversation:** what they say comes from their real memories and knowledge. The sentences are built from templates; this is not a
  language model.

## Everything looks like what it is made of

The chip asks the game for the list of its objects and picks real ones by name: planks for wood, bricks, metal plates, glass panels,
wheels, and the game's own axes, hammers and swords. Barrels, chairs, tables and lamps stand around the houses. Only what the game has no
object for is made from a plain plate in the right color. Crates are the last resort.

Each world has four of these six lands, and every town takes its colors and style from the land around it:

| Land | Wood | Stone | Ore | Roofs |
|---|---|---|---|---|
| the Oakwood | oak | granite | iron | gable |
| the Golden Coast | maple | sandstone | gold | flat with battlements |
| the Pine North | pine | slate | silver | steep |
| the Blossom Valley | cherry | marble | copper | pagodas and domes |
| the Dark Hollow | ebony | basalt | cobalt | gothic, pointed |
| the White Plains | birch | limestone | tin | hip roofs |

Technology changes them too: thatch, wooden shingles, tiles and finally metal roofs. Old buildings are renovated and houses grow to four
floors. Every town has its own window style. Mills turn, flags wave, fires flicker, chimneys smoke, crops grow, and windows light up at night.

`crystal.png`, `buildings.png` and `preview.png` are drawings of the test scene, not screenshots of the game.

## What we don't know

The full function list of the Lua Chip could not be read. Functions that nobody has published (delete, rotate, layers) are looked up under
likely names. A feature that isn't found is skipped and the mod keeps running.

- **Walking:** nobody has published how a body is moved. Everyone tries four ways (velocity, force, small steps, pulling the whole
  body), notices whether they really got anywhere, and keeps what works.
- **Finding NPCs:** a body is anything with at least two limbs (head, arm, leg...), so the name doesn't matter. If the game gives no
  list of objects, the chip tries out their numbers one after another, which takes a few seconds.

15 seconds after the burst of light the console (and `string.debug`) shows `[bridge] NPCs: ... | OBJECTS: ... | MISSING: ...`: how many NPCs were
found, how they walk, which objects are used and which functions are missing. Function names are in `src/10_core.lua` (`ENT_NAMES`, `MOD_NAMES`).

## Development

```sh
python3 tools/build.py        # src/*.lua -> CubeOfKnowledge.lua and .min.lua
python3 tools/chip.py         # -> CubeOfKnowledge_CHIP.txt (needs node and luamin; stops if it is too long for a chip)
sh test/all.sh                # all tests in parallel, on LuaJIT, Lua 5.1 and 5.4
# The game behaves like MoonSharp, a Lua for C#. test/moonsharp.cs runs a test there (needs mono and MoonSharp.Interpreter.dll from NuGet):
mcs -r:MoonSharp.Interpreter.dll -out:moonsharp.exe test/moonsharp.cs && mono moonsharp.exe test/chip.lua 1
```

Settings are in the `CFG` table at the top of `src/10_core.lua`. A bigger version that no longer fits into a chip (rockets, robots, airplanes,
48 discoveries, saving) is in the git history at commit `2b2df3a`.
