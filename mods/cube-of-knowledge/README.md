# Cube of Knowledge

A **Lua Chip** mod for Melon Playground / Melon Sandbox (game version 36.0+).

Interact with the cube: it rises 1 meter, spins, and slowly fades away. At that moment every NPC in the scene
starts to think. They learn, remember, talk, make tools, build towns and countries, go to war and make peace.

> **Status:** the mod was tested in a scene that imitates the game, not in the game itself.
> See "What we don't know" below.

## Setup

1. Place a **Lua Chip** and paste the whole `CubeOfKnowledge.min.lua` file into it.
2. Wire the object that should be the cube to `entity.cube`. If you don't, the chip makes its own cube.
3. Wire **a brick or box** to `entity.block`. Buildings are made from copies of it (important, see below).
4. Activate the chip, or grab and move the chip's own cube. That's it.

### Optional wires (normal chips, buttons, levers, any object)

| Input | What it does |
|---|---|
| `array_entity.items` | Any items from the game: weapons, axes, hammers, planks... NPCs copy them and use them |
| `array_entity.npcs` | The NPCs that should become smart (needed if the game doesn't allow scene scanning) |
| `num.start` | Starts the cube from a button |
| `num.speed` | Sets the speed directly (0-40), for example a number from a normal chip |
| `num.faster` / `num.slower` | Speed buttons |
| `string.say` | Speak to the people in English: "peace", "stop the war", "attack", "build a city", "invent tools", "find food"... Those who trust you listen, the others refuse |
| `string.load` | Loads a saved memory |

| Output | Content |
|---|---|
| `string.chat`, `string.event`, `string.status` | Last thing said, last event, status line (wire them to anything that shows text) |
| `num.population`, `num.iq`, `num.nations`, `num.wars`, `num.speed_now` | Numbers |
| `string.save` | All minds as a save text |
| `string.debug` | Diagnostic report |

## Speed bar

It appears at the top of the screen after the awakening. Drag the white knob: 0 (pause), 0.5, 1, 2, 3, 5, 10, 20, 40.
Activating the chip again also goes one step up. Up to x3 NPCs walk with physics; above that they slide like a time-lapse.

## What the NPCs can do

- **Smart from the start:** the moment the cube is gone they speak clearly, make plans and get to work. Their starting brains
  were evolved beforehand (`tools/train.py`) over thousands of simulated lives.
- **IQ only goes up:** nobody's IQ ever drops. Newborns and newcomers start at the community's level, and the dead leave their
  knowledge to those close to them. (IQ is an in-game score made of experience, skills and known discoveries. It starts around 110.)
- **Learning:** every NPC has its own small network (16 inputs, 18 actions). Results change its decisions, it replays recent
  experiences while sleeping, and it learns from experts by talking. Children inherit a mix of their parents' minds.
- **Memory:** who hit them, who helped, where resources are, which mixes failed, when you lifted them into the air. Unimportant
  memories fade. If the game's save feature works, they remember after the scene is reopened.
- **Discoveries:** 18 of them (fire, axe, bricks, metal, farming, cannon, engine...). Nobody tells them the recipes.
- **Their own tools:** they change a tool's shape, test it, keep what works and name it ("the Quickstrike hammer").
- **Towns and countries:** hut, house, farm, windmill, workshop, well, market, school, campfire, wall, tower, town hall, castle,
  factory, statue, Cube Monument. A school teaches everyone what the town knows, a well helps the farms, a market improves trade.
- **Politics:** leaders, trade, tension, war, drafts, captives, surrender, conquest, peace, revolts, migration, resettling
  abandoned towns. Leaders learn from how their wars end.
- **Conversation:** what they say comes from their real memories and knowledge, and they teach better the more they talk.
  The sentences are built from templates; this is not a language model.
- **You:** items you drop count as gifts from the sky. Throw people around and they stop trusting you.

## Everything looks like what it is made of

Each world has four of these six lands, and every town and tool takes its colors and style from the land around it:

| Land | Wood | Stone | Ore | Roofs |
|---|---|---|---|---|
| the Oakwood | oak | granite | iron | gable, timber frame |
| the Golden Coast | maple | sandstone | gold | barn roofs, later flat with battlements |
| the Pine North | pine | slate | silver | steep, log walls |
| the Blossom Valley | cherry | marble | copper | pagodas and domes |
| the Dark Hollow | ebony | basalt | cobalt | gothic, pointed |
| the White Plains | birch | limestone | tin | hip roofs |

- **Buildings** use the material that was really carried there, so traded or looted stone shows up in the walls. Technology changes
  them too: thatch, then wooden shingles, brick and tiles, and finally metal roofs. Old buildings are renovated, and houses grow to
  four floors. Roofs, flags and awnings carry the country's color.
- **Tools** have a handle, binding, head and cutting edge in the colors of their materials. The shape follows the tool's design, so
  every invention looks different: longer, heavier, sharper or double-bladed. Better materials also make better tools.
- **Movement:** mills turn, flags wave, fires flicker, chimneys smoke, crops grow, arrows fly, chips jump while working, and windows
  and lamps light up at night.

`buildings.png` and `tools.png` show the designs.

At x1 the first huts appear after 1-3 minutes, the first country after 2-5, the first war mostly after 5-10, the Machine Age after 13-21.

## Are they really smart from the start?

`test/milestones.lua` lives the same 24 worlds with different starting minds (test scene, worlds never seen in training):

| Starting mind | Buildings, min 3 | Buildings, min 6 | Inventions, min 6 | Population, min 10 | Discoveries, min 6 |
|---|---|---|---|---|---|
| **Evolved (the mod)** | **6.2** | **11.5** | **8.8** | **14.9** | 7.5 |
| Hand-written instinct (first version) | 0.7 | 5.5 | 0.5 | 12.0 | 12.4 |
| Blank mind | 3.3 | 9.5 | 1.8 | 12.5 | 10.4 |

The evolved mind settles and improves its tools first, so it completes the discoveries a little later.

Learning adds to that. The same brain with learning on and off:

| | Discoveries, min 20 | Discoveries, min 35 | IQ, min 35 | Population, min 35 |
|---|---|---|---|---|
| **Learning on (the mod)** | **17.4** | **18.0** (all) | **183** | 13.0 |
| Learning off | 13.2 | 14.8 | 168 | **17.9** |

In long games the learning society is smaller: it makes better weapons, so its wars are harsher.
Set `WARS = false` in `CFG` for a crowded world without war.

## What we don't know

The full function list of the Lua Chip could not be read. Public sources show that these exist: `Entity(id)`, `getPosition`,
`setPosition`, `setVelocity`, `setColor`, `freeze`, `setCollisionEnabled`, `getRoot`, `getChildren`, `spawn.create`,
`spawn.clone`, `OnSpawned`. The others (delete, rotate, scale, health, camera, scene scan, saving) are looked up under likely
names. A feature that isn't found is skipped and the mod keeps running:

- **Resizing and turning blocks:** the detailed looks need the game to have a "set scale" function. Without it the mod falls back to
  plain blocks in the right colors. Without rotation the roofs are built in steps.
- **Block shape:** designs assume a square block. If you wire a long plank to `entity.block`, buildings may look stretched.
- **Block name:** names like `"brick"` are guesses. Wiring `entity.block` solves this.
- **No scene scan:** only NPCs wired to `array_entity.npcs` and those spawned by the chip become smart.
- **No saving:** memory is lost when the scene closes. Keep the `string.save` output and give it back through `string.load`.
- **No camera:** the speed bar doesn't follow the screen, it stays 7 meters above the cube.
- **Script length:** the file is about 154 KB. If the chip has a length limit, it may not fit.

15 seconds after the awakening the console shows `[bridge] FOUND: ... | MISSING: ...`. If something doesn't work, that line and
the sample API script inside the chip are enough to correct the names (`src/10_core.lua`, `ENT_NAMES` and `MOD_NAMES`).

## Settings

The `CFG` table at the top of the script: population (`MIN_NPCS`, `MAX_NPCS`), block limit (`MAX_BLOCKS`), area (`WORLD_R`),
war (`WARS`), using materials on the ground (`SALVAGE`), looks (`DETAIL` 0-3), lights at night (`NIGHT`).

A developed world uses about 450-650 parts. If your phone lags, set `DETAIL = 1` or lower `MAX_BLOCKS` and `MAX_NPCS`. The mod
also stops adding parts by itself when the game gets much slower than usual.

With `SALVAGE` on, NPCs collect and use up the wood, stone and metal pieces you leave around.

Saves made with the older Turkish version are not loaded, so no old names come back.

## Development

```sh
python3 tools/build.py        # src/*.lua -> CubeOfKnowledge.lua and .min.lua
sh test/all.sh                # all tests in parallel, on LuaJIT, Lua 5.1 and 5.4
luajit test/milestones.lua    # measures the starting brain by what it achieves
luajit test/learning.lua 40   # learning on/off comparison
python3 tools/train.py        # evolves the starting brain again
```

`preview.png`, `buildings.png` and `tools.png` are drawings of the test scene, not screenshots of the game.
