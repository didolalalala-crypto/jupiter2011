# Cube of Knowledge

A **Lua Chip** mod for Melon Playground / Melon Sandbox (game version 36.0+).

A diamond-shaped crystal with a question mark floats in the scene, circled by seven symbols. Interact with it: it rises, the
symbols suddenly shoot into it, and it bursts into blinding light. A shock wave like the one of the nuclear bomb races over the map. It hurts nobody,
and every NPC it passes through starts to think, whatever kind it is (melons, humans, robots, NPCs from mods). They learn, remember, talk, invent, build villages that grow into skylines, drive, fly, go to war and make peace.

> **Status:** the script runs in the game, but this version was only tested in a scene that imitates it.
> See "What we don't know" below.

## Setup

The whole script crashed the game when it was pasted at once. Pasted in pieces it goes in, so use this:

### One chip, four plain pieces (5400 lines)

1. Open a **Lua Chip** and delete the sample code. Paste `long_pieces/long1.txt`, put the cursor at the very end, paste
   `long2.txt`, then `long3.txt` and `long4.txt`. Nothing belongs between them.
2. Put the NPCs you like into the scene. With fewer than six, the chip adds copies of them.
3. Run the game, wait three seconds, then activate the chip, or grab and move the crystal.

Nothing has to be wired. An object wired to `cube` disappears and the crystal takes its place. An object wired to `block` is
used for the plain parts if the game doesn't tell the chip which objects exist.

A tablet pastes at most 131,072 characters at once and cuts off the rest without a warning. `CubeOfKnowledge_ALL.txt` (the same code
in one file) is longer than that. `two_pieces/part1.txt` and `part2.txt` fit, and so does the packed `one_chip/all.lua` (the whole mod in
85 KB, needs a chip that can load code).

The first line holds careful settings (`CUBE_CFG={DETAIL=1,MAX_BLOCKS=450,MAX_NPCS=14}`); raise them once it runs well.

`pieces/piece1.txt` to `piece4.txt` are the same mod with shorter names inside (2200 lines). Use one set or the other, never both.

### If that is still too long: compressed versions

These need a chip that can load code. Check with `chips/test.lua` (1 KB) first: it must show `load: YES`.

**One chip, four compressed pieces (79 KB)**

1. Paste `one_chip/piece1.txt` into a Lua Chip. Put the cursor at the very end and paste `piece2.txt`, then `piece3.txt` and
   `piece4.txt`. Nothing belongs between them; an extra line break does no harm.
2. Run the game. The output `status` shows the unpacking progress and then `The Crystal of Knowledge is waiting`. Activate the chip,
   or grab and move the crystal.

**Several chips (12 KB each)**

Paste `chips/part1.lua` to `chips/part6.lua` into six Lua Chips and `chips/main.lua` into a seventh. Wire the output `part` of
chip 1 to `p1` of the main chip, of chip 2 to `p2`, and so on. Then continue with step 2 above.

Both start with the same careful settings.

### Optional wires (normal chips, buttons, levers, any object)

| Input | What it does |
|---|---|
| `array_entity.items` | Any items from the game: weapons, axes, hammers, planks... NPCs copy them and use them |
| `array_entity.npcs` | The NPCs that should become smart (only needed if the chip can't find them) |
| `num.start` | Starts the crystal from a button |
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

- **Smart from the start:** the moment the wave has passed they speak clearly, make plans and get to work. Their starting brains
  were evolved beforehand (`tools/train.py`) over thousands of simulated lives.
- **IQ only goes up:** nobody's IQ ever drops. Newborns and newcomers start at the community's level, and the dead leave their
  knowledge to those close to them. (IQ is an in-game score made of experience, skills and known discoveries. It starts around 110.)
- **Learning:** every NPC has its own small network (16 inputs, 18 actions). Results change its decisions, it replays recent
  experiences while sleeping, and it learns from experts by talking. Children inherit a mix of their parents' minds.
- **Memory:** who hit them, who helped, where resources are, which mixes failed, when you lifted them into the air. Unimportant
  memories fade. If the game's save feature works, they remember after the scene is reopened.
- **Discoveries:** 48 of them, from fire and the axe to glass, steel, electricity, the computer and the rocket. What they know becomes
  a part of the next idea: rope and stone make a wheel, a wheel and an engine make a car. Nobody tells them the recipes.
- **Inventions without end:** inventors design things that were never written down anywhere. They test a shape and keep what works:
  - *tools* ("the Quickstrike hammer"),
  - *vehicles* ("the Sunwing airplane"), each with its own length, bulk, sleekness and flair,
  - *building styles* ("the Moonarch style with arched windows, pagoda roofs and balconies"), which new and renovated houses follow,
  - *machines* ("the Frostspark, a steam-powered thinking machine that helps with learning"), which really help the town and get
    better versions: Mark II, Mark III...
- **Vehicles:** cart, bicycle, car, tank, hot air balloon and airplane. They are used for long ways, carry more cargo, and fly over
  the towns. Tanks protect their driver, airplanes drop bombs in a war. Robots carry materials for their town.
- **Towns and countries:** 27 kinds of buildings: hut, house, farm, windmill, greenhouse, workshop, factory, power plant, well,
  aqueduct, market, school, library, observatory, hospital, campfire, statue, triumphal arch, Cube Monument, wall, tower, castle,
  town hall, a landmark for every land, skyscraper, rocket pad and their own machines. Most of them do something useful.
- **Skyscrapers** start with 6 to 19 floors, depending on technology, and grow to 24 as the town discovers the elevator, electric light, computers and robots. Each
  has a name, and the world hears about it when one becomes the tallest.
- **Rockets:** the first one in space sees all towns at once, and the countries like each other a little more afterwards.
- **Politics:** leaders, trade, tension, war, drafts, captives, surrender, conquest, peace, revolts, migration, resettling
  abandoned towns. Leaders learn from how their wars end.
- **Conversation:** what they say comes from their real memories and knowledge, and they teach better the more they talk.
  The sentences are built from templates; this is not a language model.
- **You:** items you drop count as gifts from the sky. Throw people around and they stop trusting you.

## Everything looks like what it is made of

The chip asks the game for the list of its objects and picks real ones by name: planks for wood, bricks, metal plates, glass panels,
wheels, leaves and trees if there are any, and the game's own axes, hammers and swords. Barrels, chairs, tables, lamps and
flower pots stand around the houses. Only what the game has no object for is made from a plain plate in the right color. Crates
are the last resort.

Each world has four of these six lands, and every town and tool takes its colors and style from the land around it:

| Land | Wood | Stone | Ore | Roofs | Landmark | Skyscraper |
|---|---|---|---|---|---|---|
| the Oakwood | oak | granite | iron | gable, timber frame | Great Tree Hall | brick with a stepped top |
| the Golden Coast | maple | sandstone | gold | barn roofs, later flat with battlements | Golden Ziggurat | terraces with gardens |
| the Pine North | pine | slate | silver | steep, log walls | Long Hall | steel and glass |
| the Blossom Valley | cherry | marble | copper | pagodas and domes | Blossom Temple | pagoda tower |
| the Dark Hollow | ebony | basalt | cobalt | gothic, pointed | Cathedral | gothic spire |
| the White Plains | birch | limestone | tin | hip roofs | White Rotunda | pale stone with a dome |

- **Buildings** use the material that was really carried there, so traded or looted stone shows up in the walls. Technology changes
  them too: thatch, then wooden shingles, brick and tiles, and finally metal roofs. Old buildings are renovated, and houses grow to
  five floors. Roofs, flags and awnings carry the country's color.
- **Tools** have a handle, binding, head and cutting edge in the colors of their materials. The shape follows the tool's design, so
  every invention looks different: longer, heavier, sharper or double-bladed. Better materials also make better tools.
- **Movement:** mills turn, flags wave, fires flicker, chimneys smoke, crops grow, arrows fly, chips jump while working, and windows
  and lamps light up at night.

- **Style:** windows (crossed, arched, shuttered, lattice, diamond), wall patterns, pillars, arcades, balconies, dormers and paint start
  with the land and change with the ideas of the town's architects.
- **Depth:** castles, landmarks and factories stand behind the houses, skyscrapers form a skyline at the back.

`crystal.png`, `buildings.png`, `modern.png`, `vehicles.png` and `tools.png` show the designs.

At x1 the first huts appear after 1-3 minutes, the first country after 2-6, carts and balloons after 5-10, landmarks after 11-24,
skyscrapers after 21-40, and rockets after 28-46. With the speed bar at x20 that is one to two and a half minutes.

## Are they really smart from the start?

`test/milestones.lua` lives the same 14 worlds with different starting minds (test scene, worlds never seen in training):

| Starting mind | Buildings, min 3 | Buildings, min 6 | Inventions, min 6 | Population, min 20 | Discoveries, min 6 |
|---|---|---|---|---|---|
| **Evolved (the mod)** | **5.0** | **8.9** | **9.4** | **18.4** | 8.6 |
| Hand-written instinct (first version) | 0.4 | 2.5 | 0.5 | 14.9 | 17.3 |
| Blank mind | 2.9 | 8.6 | 2.1 | 15.4 | 10.6 |

The evolved mind settles and improves its tools first, so its discoveries come later: 21.5 at minute 20, while the hand-written
instinct has 37.2. By minute 35 it has caught up (47.3 and 45.0).

Learning is what gets them to the space age. The same brain with learning on and off:

| | Discoveries, min 20 | Discoveries, min 35 | IQ, min 35 | Population, min 35 |
|---|---|---|---|---|
| **Learning on (the mod)** | **21.5** | **47.3** of 48 | **215** | 20.1 |
| Learning off | 19.0 | 25.9 | 184 | **21.9** |

Set `WARS = false` in `CFG` for a crowded world without war.

## What we don't know

The full function list of the Lua Chip could not be read. Public sources show that these exist: `Entity(id)`, `getPosition`,
`setPosition`, `setVelocity`, `setAngularVelocity`, `setGravityScale`, `setScale`, `setColor`, `freeze`, `setCollisionEnabled`, `getHealth`,
`getSize`, `getBounds`, `getRoot`, `getChildren`, `entity.all`, `entity.find`, `spawn.create`, `spawn.clone`, `spawn.getItems`, `camera.setPosition`,
`OnSpawned`. The others (delete, rotate, layers, saving) are looked up under likely names. A feature that isn't found is skipped and
the mod keeps running:

- **Walking:** nobody has published how a body is moved. Everyone tries four ways (velocity, force, small steps, pulling the whole
  body), notices whether they really got anywhere, and keeps what works.
- **Finding NPCs:** a body is anything with at least two limbs (head, arm, leg...), so the name doesn't matter. If the game gives no
  list of objects, the chip tries out their numbers one after another, which takes a few seconds.
- **The burst of light and the shock wave** are drawn by the mod. No real explosion is used, so nobody is pushed or hurt.
- **Layers:** the back rows need a "sorting order" function. Without it all buildings stand in one row, so fewer of them fit.
- **Resizing and turning blocks:** the detailed looks need the game to have a "set scale" function. Without it the mod falls back to
  plain blocks in the right colors. Without rotation the roofs are built in steps.
- **No saving:** memory is lost when the scene closes. Keep the `string.save` output and give it back through `string.load`.
- **No camera:** the speed bar doesn't follow the screen, it stays 7 meters above the ground.
- **Length limit:** how much text a chip accepts is unknown. `python3 tools/chips.py 9000` makes smaller (and more) parts.

The console shows four stages: `[cube] 1/4` the code is running, `2/4` the crystal is built, `3/4` started, `4/4` the wave is running. If not
even the first one appears, the code was not pasted completely.

15 seconds after the explosion the console (and the output `string.debug`) shows `[bridge] NPCs: ... | OBJECTS: ... | FOUND: ... |
MISSING: ...`: how many NPCs were found, how they walk, which objects are used and which functions exist. `chips/test.lua` prints even
more about the game. If something doesn't work, that line and
the sample API script inside the chip are enough to correct the names (`src/10_core.lua`, `ENT_NAMES` and `MOD_NAMES`).

## Settings

The `CFG` table at the top of the script: population (`MIN_NPCS`, `MAX_NPCS`), block limit (`MAX_BLOCKS`), area (`WORLD_R`),
war (`WARS`), using materials on the ground (`SALVAGE`), looks (`DETAIL` 0-3), lights at night (`NIGHT`).

A village world uses about 500 parts, a metropolis 1000-1300. If your phone lags, set `DETAIL = 1` or lower `MAX_BLOCKS` (for example
to 600) and `MAX_NPCS`. The mod
also stops adding parts by itself when the game gets much slower than usual.

With `SALVAGE` on, NPCs collect and use up the wood, stone and metal pieces you leave around.

Saves made with the older Turkish version are not loaded, so no old names come back.

## Development

```sh
python3 tools/build.py        # src/*.lua -> CubeOfKnowledge.lua and .min.lua
sh test/all.sh                # all tests in parallel, on LuaJIT, Lua 5.1 and 5.4
luajit test/milestones.lua    # measures the starting brain by what it achieves
luajit test/learning.lua 40   # learning on/off comparison
python3 tools/pieces.py       # makes pieces/ (needs node and luamin)
luajit test/pieces.lua        # pastes the pieces together in the test scene and plays
python3 tools/chips.py        # makes one_chip/ and chips/ (needs node and luamin)
luajit test/chips.lua         # joins the chips in the test scene and plays
python3 tools/train.py        # evolves the starting brain again
```

All pictures here are drawings of the test scene, not screenshots of the game.
