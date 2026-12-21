# Lua Chip code editor UI in Melon Sandbox: how to edit, save, run, and keep code

Research date: 2026-12-21. Environment limits: gamedeveloper.com, gamespress.com, 80.lv, tiktok.com, apps.apple.com, melmod.com, context7.com, playducky.com and archive.org could not be reached from this session (DNS or proxy block). The fandom wiki and YouTube were out of scope. Content from those sites is quoted only from search-engine summaries and is marked that way. The primary source I could read in full was the community reverse-engineering repo `xunxiing/MelonLuaSandbox` (cloned from GitHub, last commit 2026-12-13) and its PyPI package `melon-lua` 5.4.1. It is unofficial, but it was built from the game APK (Android).

## Q1. How do you open the code editor of a placed Lua Chip?

### Takeaway
No reachable source names the exact tap, menu item or button that opens the editor. The wiki only says the code is visible "when editing the chip". The usual Melon pattern is to open the item's context menu on the placed chip and choose an edit option, but that is UNVERIFIED for the Lua Chip.

### Cited Findings
- The Lua Chip was added in 36.0 under the "Mechanisms" section (another summary says the "Programmable" category). The wiki says that "when editing the chip, it contains the Lua codes", and that you can change the code in-game. This is a search-engine summary of the wiki page, which could not be fetched. [melonsandbox.fandom.com/wiki/Lua_Chip](https://melonsandbox.fandom.com/wiki/Lua_Chip); [melonsandbox.fandom.com/wiki/36.0](https://melonsandbox.fandom.com/wiki/36.0)
- In the 80.lv interview, PlayDucky co-founder Alisher Yakubov said one of the biggest challenges was "putting a proper Lua code editor into a mobile game". He said text input on mobile has its own limits and that they wanted "syntax highlighting and autocomplete". This comes from a search-engine summary. [80.lv](https://80.lv/articles/how-melon-sandbox-went-from-ragdoll-physics-to-a-usd1-37-million-creator-economy)
- There is a YouTube tutorial titled "How to Write in the Lua Chip in Melon Sandbox". Its content could not be accessed. [YouTube](https://www.youtube.com/watch?v=FjCiIx9caTw)

### Inferences
- The editor is a real text editor built into the game, with syntax highlighting and probably autocomplete. It is not an external file picker.

### Gaps
- The exact gesture or menu label that opens the editor (for example a context-menu "Edit" entry or a pencil icon) could not be verified. Video tutorials would show it, but YouTube and TikTok were not reachable.

## Q2. Which button saves or applies the code? Does leaving with back or X throw the changes away?

### Takeaway
Community tutorials consistently describe the steps as "paste code → save". One describes "replace code → toggle the cross icon → save". This suggests there is an explicit Save step, and that leaving without it does not keep the code. No official source confirms the button's name or icon, or what back or X does.

### Cited Findings
- TikTok creator @ultimate._.rb, Clone Mode V3 install steps: "paste updated code, save, disable melon collision, and wire the head". This is a search-engine summary of TikTok discover pages. [tiktok.com/discover/melon-sandbox-lua](https://www.tiktok.com/discover/melon-sandbox-lua)
- Same creator, fix for the red melon head: "replace Lua chip code, toggle the cross icon, save, and disable melon collision". What the "cross icon" does is not explained. It may be a clear-text or close control, but that is UNVERIFIED. This is a search-engine summary. [tiktok.com/discover/melon-sandbox-lua](https://www.tiktok.com/discover/melon-sandbox-lua); [tiktok.com/discover/how-to-code-chips-in-melon-sandbox](https://www.tiktok.com/discover/how-to-code-chips-in-melon-sandbox)
- Another clip, "Clone Chip Lua script": "disable melon collision, paste the code, save, and wire the chip". This is a search-engine summary. [tiktok.com/discover/melon-sandbox-lua](https://www.tiktok.com/discover/melon-sandbox-lua)
- According to the GamesPress press release, beginners can use the Lua Chip documentation and community help, then paste code into the chip, test it, and iterate. This is a search-engine summary. [gamespress.com](https://www.gamespress.com/CODE-YOUR-WAY-TO-CHAOS-WITH-THE-LUA-CHIP-IN-RAGDOLL-SANDBOX-GAME-MELON)

### Inferences
- Several independent tutorial steps include an explicit "save" after pasting, so the editor most likely does not auto-save. Closing it with X or back without pressing save would then leave the chip's earlier code, which on a fresh chip is the default example. This fits the user's symptom exactly, but it is UNVERIFIED.
- The "cross icon" step may mean the old text has to be cleared, or a panel toggled, before saving. It is unclear.

### Gaps
- The exact label or icon of the save control (checkmark, floppy disk, "Save" text) was not found in any reachable text source.
- I found no official statement on whether code that fails to compile, for example code without an `OnTick` function, is refused or reverted on save. See Q4.

## Q3. Is there a separate "script library" or "files" system, or is the code stored on the chip itself?

### Takeaway
The code is stored on each chip instance, as metadata of that chip object inside the save (map or contraption) file. I found no evidence of a separate named-script library. A newly spawned Lua Chip starts with the default "Getting Started" example script.

### Cited Findings
- In `.melsave` files, a Lua Chip object (objectId `507707712`) stores its code in the `saveMetaDatas` entry `lua_chip_source` (as a stringValue). It sits next to `lua_chip_inputs`, `lua_chip_outputs`, `lua_chip_variables`, `lua_chip_tps`, `lua_chip_priority`, `lua_chip_instruction_cost`, `lua_chip_visual_name` and `lua_chip_metadata`. [MelonLuaSandbox scripts/convert_vp_to_lua_chip.py](https://github.com/xunxiing/MelonLuaSandbox)
- The real-device chip template in the repo (`melon_lua/data/chip_template_1132.json`) has this default `lua_chip_source`: "-- Lua Chip: Getting Started (runnable demo of all API modules) / -- Code outside functions runs ONCE. OnTick() is REQUIRED. / -- Local variables persist between ticks in the Lua VM. / -- ============ Local state (not saved to disk) ============". It is a "Color cycler" demo. [MelonLuaSandbox](https://github.com/xunxiing/MelonLuaSandbox)
- The repo also contains the game's official `Example_ApiReference_en.lua` ("LUA API REFERENCE — full reference of every available method. This script is a reference, NOT meant to be executed as a whole."), extracted from the APK. [MelonLuaSandbox docs/api reference.txt](https://github.com/xunxiing/MelonLuaSandbox); [PyPI melon-lua](https://pypi.org/project/melon-lua/)
- The PyPI description says the package is based on the real `LuaPreamble.lua` and the complete `Example_ApiReference_en.lua`, both extracted by reverse-engineering the APK. [PyPI melon-lua](https://pypi.org/pypi/melon-lua/json)

### Inferences
- If the user sees the "Getting Started" color-cycler script again, the chip they open has never received a saved `lua_chip_source`. Either the edit was not saved, or they are opening a different or freshly spawned chip (from the item menu, or from a contraption or map that was saved before the edit).
- The code is per chip, so copying or saving the contraption or map after editing is what carries the code into later sessions. Spawning a new Lua Chip from the item menu will always show the default script.

### Gaps
- No source confirms or rules out an in-game "script library", templates or presets inside the editor.

## Q4. Does the chip need to be activated, or the map saved, for the code to persist? Do compile rules matter?

### Takeaway
Persistence across game sessions depends on the chip being part of a saved map or contraption, because the code lives in the save file. Within one session, the code should stay on the chip once it is saved in the editor. The default script states that `OnTick()` is REQUIRED, and code outside functions runs once "on first compile". A 3-line script without `OnTick` may therefore fail to compile. Whether a failed compile stops the save or makes the editor revert is UNVERIFIED.

### Cited Findings
- From the default chip script: "Code outside functions runs ONCE. OnTick() is REQUIRED." [MelonLuaSandbox chip_template_1132.json](https://github.com/xunxiing/MelonLuaSandbox)
- From the official API reference: "Code outside functions runs ONCE on first compile (initialization)". `OnTick()` is "Called every tick (REQUIRED function)". `OnInit` is called once after the first Execute, before the first `OnTick`. `OnActivated` and `OnDeactivated` run when the chip is activated or deactivated. [MelonLuaSandbox docs/api reference.txt](https://github.com/xunxiing/MelonLuaSandbox)
- The repo's rules for writing chips: "OnTick 必须有" (OnTick is mandatory). `world.load` and `world.reset` destroy the Lua VM. Outputs must be written every tick or they fall back to 0 or "". Use dot syntax for typed outputs (`outputs.num.dist = d`), because string-literal bracket indexing (`outputs.num["dist"]`) is rejected. [MelonLuaSandbox docs/persona.md, docs/agentapi.md](https://github.com/xunxiing/MelonLuaSandbox)
- The chip template marks local variables as "Local state (not saved to disk)". Runtime variables do not persist, but the source text does (as `lua_chip_source`). [MelonLuaSandbox chip_template_1132.json](https://github.com/xunxiing/MelonLuaSandbox)
- The chip has a system input `activation` (Number, default 1.0) in the repo's chip schema. [MelonLuaSandbox docs/API.md](https://github.com/xunxiing/MelonLuaSandbox)
- A later API (40.0) adds `shared.Save()` and `shared.Load()` for world persistence of a cross-chip shared table, and `world.save()`. These are runtime data APIs, not the editor's save. [MelonLuaSandbox docs/agentapi.md](https://github.com/xunxiing/MelonLuaSandbox)

### Inferences
- Activation probably does not affect whether the source is stored. It only controls whether `OnTick` runs. UNVERIFIED.
- A practical test for the user: paste a minimal valid script with an `OnTick` function (for example `function OnTick() print("hi") end`), press the editor's save control, close, then reopen the same chip. If it persists, earlier failures were caused by an unsaved edit or a compile-invalid script. If it also reverts, the cause is in the UI flow.
- To keep the code after closing the app, save the map or contraption after editing the chip, and load that save. Do not spawn a new chip.

### Gaps
- I found no source on whether the editor refuses or reverts a script that fails to compile or lacks `OnTick`.
- I found no source on whether code edits are lost when the chip is in a contraption spawned from a pre-edit save.

## Q5. Official patch notes and press text describing the editor

### Takeaway
Official text describes the Lua Chip as letting players "inject custom Lua script directly into Melon Sandbox" and change any object attached to the chip. It shipped in 36.0 for iOS, Android and browser. The developers mention syntax highlighting and autocomplete as editor goals. Release dates differ between sources.

### Cited Findings
- From the press release (21 July 2026): the Lua Chip "allows players to inject custom Lua script directly into Melon Sandbox". Through coding, players can modify any object connected to the chip. The chip was added because creators were reaching the limits of visual programming (wires, triggers and node-programming chips). The update is "available now on iOS, Android, and browser" (elsewhere "across all platforms"). This is a search-engine summary. [gamedeveloper.com](https://www.gamedeveloper.com/press-release/code-your-way-to-chaos-with-the-lua-chip-in-ragdoll-sandbox-game-melon-sandbox-); [gamespress.com](https://www.gamespress.com/CODE-YOUR-WAY-TO-CHAOS-WITH-THE-LUA-CHIP-IN-RAGDOLL-SANDBOX-GAME-MELON)
- The 5th-anniversary release (27 Aug 2026) calls the Lua Chip a tool that "bridges visual logic and text-based game development". This is a search-engine summary. [gamespress.com](https://www.gamespress.com/RAGDOLL-SANDBOX-GAME-MELON-SANDBOX-CELEBRATES-FIVE-YEARS-OF-DREAMING-B)
- In the 80.lv interview, the developers name syntax highlighting and autocomplete as goals for the mobile editor. They say scripts are strictly sandboxed and cannot reach the app's file system. This is a search-engine summary. [80.lv](https://80.lv/articles/how-melon-sandbox-went-from-ragdoll-physics-to-a-usd1-37-million-creator-economy)
- The wiki's 36.0 page gives June 15, 2026 for Android and June 12 for iOS. The Lua Chip page gives June 8. The press release is dated July 21. This is a search-engine summary. [fandom 36.0](https://melonsandbox.fandom.com/wiki/36.0)

### Gaps
- The full "What's new" text from Google Play or the App Store for the 36.x to 40.x versions could not be fetched. I found no changelog entry about Lua Chip code not saving or reverting.
- I found no Steam or Reddit threads about this problem in search results.
