# Melon Sandbox Lua Chip: known problems, why code reverts to the default script, and technical limits

Source situation (read first):
- Many hosts were unreachable from this research session: gamedeveloper.com, melmod.com, melonsandbox.app, apps.apple.com, context7.com, plus melonsandbox.fandom.com and youtube.com, which were already excluded. Anything from those sites below comes only from search-engine summaries and is marked **[search snippet only]**.
- The strongest technical evidence is the community SDK **melon-lua 5.4.1** on PyPI, by xunxiing. Its sdist ships a chip template that the author says was taken from a real device save, and a LuaPreamble.lua that the author says was copied from the APK. Its docs (`docs/persona.md`, `docs/api reference.txt`) were read directly from raw.githubusercontent.com, branch `master`. The data structures are real files that I inspected. The author's claims about device behaviour are **third-party and unofficial**, not confirmed by PlayDucky.
- I found **no official patch note, bug report or player complaint** about Lua Chip code resetting or not saving, on any platform.

## 1. Are there reported bugs where Lua Chip code resets or doesn't save? On which versions and platforms?

### Takeaway
I found no public bug report, review or official patch note about Lua Chip code reverting to the default script. The only documented "reset to default demo code" mechanism is a third-party one: when an imported `.melsave` contains duplicate `instanceId`s, the game silently loads the built-in demo code into the chip. The data model also shows that code is stored **per chip instance inside the save**, so a newly placed chip, or a world that wasn't saved, will show the default example.

### Cited Findings
- **Third-party (xunxiing, unofficial):** every `saveObjectContainers` entry in a `.melsave` must have a unique negative 32-bit `instanceId` and an incrementing `localId`. According to the author, a duplicate `instanceId` makes the game's C# unpacker give up on injecting the code and silently reset the chip to the built-in default Demo template code ("静默将子芯片重置为内置默认的 Demo 模板代码"). — [xunxiing/MelonLuaSandbox docs/persona.md](https://github.com/xunxiing/MelonLuaSandbox/blob/master/docs/persona.md)
- **Verified file contents:** the code is stored as save metadata on the chip object, under the key `lua_chip_source` in `saveMetaDatas`. Sibling keys are `lua_chip_id` (a per-chip UUID), `lua_chip_inputs`, `lua_chip_outputs`, `lua_chip_variables`, `lua_chip_tps`, `lua_chip_priority`, `lua_chip_instruction_cost`, `lua_chip_visual_name` and `lua_chip_metadata`. — [melon-lua sdist, melon_lua/data/chip_template_1132.json and melsave_builder.py](https://pypi.org/project/melon-lua/)
- **Verified file contents:** in the device-derived template, the default script starts with `-- Lua Chip: Getting Started (runnable demo of all API modules)` and the comments `-- Code outside functions runs ONCE. OnTick() is REQUIRED.` and `-- Local variables persist between ticks in the Lua VM.` It is a "Color cycler" demo that takes an entity input `target` and writes the outputs `status` and `tick`. This is very likely the "first version" a user sees after reopening. — [melon-lua chip_template_1132.json](https://pypi.org/project/melon-lua/)
- **Verified file contents:** the chip metadata saved with the code is `{"ApiVersion":1,"PreambleVersion":1,"BackendType":"LuaCSharp","BackendVersion":"1.0.0","AppVersion":"36.0","SavedAtUnixSeconds":...}`. — [melon-lua chip_template_1132.json](https://pypi.org/project/melon-lua/)
- **Official API reference text (as mirrored by xunxiing):** "Local variables in script body persist across ticks (not saved to disk)". `world.load()` "Reload latest save (destroys VM)". `world.reset()` "Reset to initial state (destroys VM)". `world.save()` "Save current state". — [docs/persona.md, API section](https://github.com/xunxiing/MelonLuaSandbox/blob/master/docs/persona.md)
- No reset bug or fix appears in the changelog. A search summary of the App Store changelog lists "Chip - Lua scripting" among the 36.x additions, alongside only generic "192 bug fixed • Stability and performance improvements", with nothing about resets. **[search snippet only]** — [App Store: Melon: Sandbox](https://apps.apple.com/us/app/melon-sandbox/id1610874732)
- Searches of Reddit, itch.io, Steam and general web for "Lua chip code reset", "not saving" and "disappears" found nothing relevant to Melon Sandbox. — searches run 2026-12-21; no source to cite.

### Inferences
- The source is a property of **each chip object in a saved world or contraption**, not a global script slot. A chip freshly spawned from the Mechanisms menu therefore always starts with the built-in "Getting Started" demo. Likely ways a user "loses" code:
  - (a) Not pressing the editor's confirm or apply button before closing. I could not verify whether such a button exists.
  - (b) Not saving the world or contraption after editing, then reloading it.
  - (c) Spawning a new chip instead of reopening the edited one.
  - (d) Loading or resetting the world, which reloads the last *saved* state.
  - (e) Importing a `.melsave` with duplicate `instanceId`s; this cause is third-party.
- Because "local variables are not saved to disk", runtime state is lost on reload even when the code is kept. Users can mistake this for the code being lost.

### Gaps
- No official statement about whether the editor auto-saves, needs an explicit apply or confirm, or discards edits when closed with the back button.
- No platform-specific (Android or iOS) reports of this issue were found.
- The fandom Lua Chip page was unreachable. One search summary paraphrased it as saying the code "can be changed in-game depending on how you interact with it and the timing involved". That could hint at an apply or timing step, but it is a paraphrase and was **not verified**. — [Lua Chip (fandom)](https://melonsandbox.fandom.com/wiki/Lua_Chip) **[search snippet only]**

## 2. Does the chip reject code that fails to compile and fall back to the previous or default script? Is there an error console?

### Takeaway
Some kind of log or console exists, because the API has `print`, `warn` and `error_log` at white, yellow and red severity. `OnTick` is documented as REQUIRED. I found no source saying whether a chip with a compile error keeps the broken text, keeps the previous script, or reverts to the default.

### Cited Findings
- `print(...)` is "Log info severity (white)", `warn(...)` is "Log warning severity (yellow)" and `error_log(...)` is "Log error severity (red)". — [docs/persona.md](https://github.com/xunxiing/MelonLuaSandbox/blob/master/docs/persona.md)
- The official API reference says: "Code outside functions runs ONCE on first compile (initialization)". It describes `OnTick()` as "Called every tick (REQUIRED function)". `OnInit` is "Called once after the first Execute, before the first OnTick". — [docs/api reference.txt](https://github.com/xunxiing/MelonLuaSandbox/blob/master/docs/api%20reference.txt)
- **Third-party device notes:**
  - The device only calls a real `function OnTick()`. Assigning `OnTick = something(...)` stores a closure that never runs. — [melon-lua sdist, session.py](https://pypi.org/project/melon-lua/)
  - Accessing `shared` at the top level, outside `OnInit`, throws `attempt to index global 'shared' (a nil value)` when the C# engine loads the script, and the chip "crashes". — [docs/persona.md](https://github.com/xunxiing/MelonLuaSandbox/blob/master/docs/persona.md)
- **Third-party:** the SDK rejects bracket-string syntax on typed outputs, such as `outputs.num["dist"] = x`, as a "real device incompatibility" and requires dot syntax `outputs.num.dist = x`. — [melon-lua runner.py `validate_lua_chip_source`](https://pypi.org/project/melon-lua/)
- The chip has a built-in system output gate `status` (String) and a `tick` output (Number), alongside `entity` and `activation`. — [melon-lua melsave_builder.py](https://pypi.org/project/melon-lua/)

### Inferences
- If pasted code has a syntax error, has no `function OnTick()`, or uses unsupported syntax, it may compile-fail or crash. Whether the game then reverts is unknown. Users should check the red log lines and keep a backup copy of the code outside the game.

### Gaps
- Whether the editor validates on save and refuses or reverts invalid code: no source found.
- Where the log console is shown in the UI: no source found.

## 3. Size limits: source length, instruction budget per tick, TPS, priority

### Takeaway
Each chip stores its own `lua_chip_tps` (device template default 30), `lua_chip_priority` (default 0) and `lua_chip_instruction_cost` (device template default 1000). When the per-tick instruction budget is exceeded, the error `INSTRUCTION LIMIT IN __CHUNK_xx.ONTICK` appears. I found no documented maximum length for the source.

### Cited Findings
- In the real-device chip template, `lua_chip_tps` = 30, `lua_chip_priority` = 0 and `lua_chip_instruction_cost` = 1000. — [melon-lua chip_template_1132.json](https://pypi.org/project/melon-lua/)
- The SDK docs say `tps` defaults to 30 and `instruction_cost` is the "max instructions per tick (default 1000)". — [docs/API.md](https://github.com/xunxiing/MelonLuaSandbox/blob/master/docs/API.md)
- Conflicting SDK default: `build_lua_chip` uses `instruction_cost=1000000` and documents tps as "1-1000; device UI may cap lower". The UI cap is unverified. — [melon-lua melsave_builder.py](https://pypi.org/project/melon-lua/)
- **Third-party:** heavy per-tick work triggers the `INSTRUCTION LIMIT IN __CHUNK_xx.ONTICK` error. The author recommends diff-only writes and tick-stamp marking to stay under budget. — [docs/persona.md](https://github.com/xunxiing/MelonLuaSandbox/blob/master/docs/persona.md)
- Lua API: `chip.getTPS(id)` returns ticks per second. — [docs/api reference.txt](https://github.com/xunxiing/MelonLuaSandbox/blob/master/docs/api%20reference.txt)
- Engine and sandbox:
  - The engine is described as "Lua-CSharp 5.2". The globals `io`, `loadfile`, `dofile`, `package`, `module`, `debug`, `collectgarbage`, `load` and `loadstring` are removed. — [melon-lua stdlib_melon.py](https://pypi.org/project/melon-lua/)
  - The API reference adds "Allowed: math, string, table, coroutine… Blocked: os, io, debug, screen, time (use env), go, physics, sprite, event". — [docs/persona.md](https://github.com/xunxiing/MelonLuaSandbox/blob/master/docs/persona.md)
  - These conflict slightly: the SDK keeps a minimal `os.time` and `os.clock` shim.

### Inferences
- With a budget of only about 1000 instructions per tick by default, large pasted scripts that loop heavily will error out. This is a likely failure mode for big community or AI-written scripts. Users may need to raise instruction cost in the chip settings, if the UI exposes it.

### Gaps
- Maximum source length (characters or lines): no source found. The `MaxLength 2147483647` seen in the template belongs to the `status` string gate, not the source.
- The real UI ranges for TPS, priority and instruction cost: not verified.

## 4. Is the Lua Chip free or premium? Is it available in all modes?

### Takeaway
Unknown. No source says whether the Lua Chip needs premium or whether a non-premium user's edits are discarded. The API can detect the World Editor (`env.isWorldEditor()`), which implies the chip at least runs there.

### Cited Findings
- The PR author's own notes say "Whether the chip and the UI controller are free isn't known", and all game-side claims there are marked unverified. — [rehan-remade/universal-modder PR #178](https://github.com/rehan-remade/universal-modder/pull/178)
- `env.isWorldEditor()` returns 1 or 0 ("world editor"). — [docs/api reference.txt](https://github.com/xunxiing/MelonLuaSandbox/blob/master/docs/api%20reference.txt)
- The World Editor dates from version 31.0; the Lua Chip was added in 36.0 under "Mechanisms". **[search snippet only]** — [Melon Sandbox (fandom)](https://melonsandbox.fandom.com/wiki/Melon_Sandbox); [Lua Chip (fandom)](https://melonsandbox.fandom.com/wiki/Lua_Chip)
- The PlayDucky press release (July 2026) says the update with the Lua Chip is "available now on iOS, Android, and browser". **[search snippet only]** — [Games Press](https://www.gamespress.com/CODE-YOUR-WAY-TO-CHAOS-WITH-THE-LUA-CHIP-IN-RAGDOLL-SANDBOX-GAME-MELON)

### Gaps
- Premium gating and whether non-premium saves drop chip code: no evidence either way.

## 5. How are inputs and outputs declared: in the script or in the chip UI?

### Takeaway
Gates are stored **separately from the source**, in `lua_chip_inputs` and `lua_chip_outputs` metadata, and as mechanic gates. They are therefore configured on the chip, most likely through its UI. The script only reads and writes them through typed buckets such as `inputs.num.x` and `outputs.string.status`. One search summary of the fandom wiki claimed the opposite ("defined directly in the script"); that claim is unverified.

### Cited Findings
- `lua_chip_inputs` and `lua_chip_outputs` are JSON arrays of `{Name, Type, LuaValue, CanBeChanged}` objects, stored next to `lua_chip_source`. Example from the device template: input `target` (Entity, `CanBeChanged:false`), outputs `status` (String) and `tick` (Number). — [melon-lua chip_template_1132.json](https://pypi.org/project/melon-lua/)
- The same gates are mirrored in `mechanicData.mechanicSerializedInputs` and `mechanicSerializedOutputs`. The system gates are `activation` (input), and `entity`, `activation`, `tick` and `status` (outputs). — [melon-lua melsave_builder.py](https://pypi.org/project/melon-lua/)
- The official API reference header lists "Inputs (for the examples): inputs.entity.target, inputs.num.action, … inputs.int.count". In other words, the gates must exist for the examples to work. — [docs/api reference.txt](https://github.com/xunxiing/MelonLuaSandbox/blob/master/docs/api%20reference.txt)
- **Third-party rules:**
  - Buckets always exist (`num`, `int`, `string`, `vec`, `color`, `entity`, `array_*`).
  - Outputs must be written every tick, or they fall back to 0 or "".
  - `inputs.entity.target == 0` means the input is not wired.
  - — [docs/persona.md](https://github.com/xunxiing/MelonLuaSandbox/blob/master/docs/persona.md)
- Contradicting claim: a search summary of the fandom page said inputs and outputs "are defined directly in the Lua script". **[search snippet only]** — [Lua Chip (fandom)](https://melonsandbox.fandom.com/wiki/Lua_Chip)

### Inferences
- Pasting code that references gates the chip does not have, such as `inputs.entity.player`, gives nil or 0 values rather than creating new gates. If the code still matches the default demo's gate set (`target`, `status`, `tick`), the user may wrongly conclude that the default code is still active.

### Gaps
- The exact UI flow for adding or renaming gates was not verified.

## 6. Required game version, and could an older or renamed app lack the editor?

### Takeaway
The Lua Chip requires version **36.0 or newer**. Saved chips carry `"AppVersion":"36.0"`. The Android package ID is still `com.studio27.MelonPlayground` after the rename, so the rename itself does not mean a separate app. An older install (35.x or earlier) would not have the chip.

### Cited Findings
- The reviewer notes in the PR say PlayDucky shipped the Lua Chip in update 36.0. They describe the Android 38.2 package as `com.studio27.MelonPlayground`, IL2CPP, armeabi-v7a split, min SDK 25. The intended workflow is to "place a chip, connect the objects, paste the Lua, test it in the game". — [rehan-remade/universal-modder PR #178](https://github.com/rehan-remade/universal-modder/pull/178)
- Chip metadata contains `"AppVersion":"36.0"`, `ApiVersion 1` and `PreambleVersion 1`. — [melon-lua chip_template_1132.json](https://pypi.org/project/melon-lua/)
- According to a search summary of a fan tracker, the newest builds are iOS 38.666.2 and Android 38.666 (Oct 2026), with no Lua-specific changes listed after 36.0. **[search snippet only; site unreachable; dates said to conflict with store pages]** — [melonsandbox.app update log](https://melonsandbox.app/melon-sandbox-update/)
- The App Store listing is titled "Melon: Sandbox", id1610874732. **[search snippet only]** — [App Store](https://apps.apple.com/us/app/melon-sandbox/id1610874732)

### Inferences
- A user on 36.0 or later has the editor. Updating to the latest store build is still the sensible first step, because any undocumented editor fix would be in builds after 36.0.

### Gaps
- No changelog entries specific to the Lua Chip editor were found for 36.x through 38.x.
