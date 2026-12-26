# Grow a Thief (Roblox, Luau)

Plant a seed, a funny vegetable thief hatches, runs down the street, robs buildings and other players, brings loot home. Loot on shelves earns coins. Buy better seeds.
Loop: seed → hatch → trip → loot on shelf → coins → better seed. First thief must hatch within 25 s of joining.

## Talk
Answer the user in Russian, max 5 short lines. No recaps, no code in chat, no praise.

## Save tokens (strict)
- Do only the stage you were asked for: read `plan/<n>.md`, nothing from other stages.
- Never open `src/shared/Assets.luau` or `src/shared/MapData.luau` (generated, big). Use `Spawner` and `MapData.route / Spots / Yards / Doors`.
- Read a file only when you must edit it. Use Grep for a name. Edit in place, never rewrite a whole file for a small change.
- Write a module once, complete. No drafts, no alternative versions, no extra docs or READMEs, no subagents.
- Studio checks: one play test per stage. Read errors only. At most 2 screenshots per stage, 4 in stage 2.
- If the same error survives 2 fixes, stop and tell the user what you see.

## Given, use as is
- `Config.luau` all numbers, names, texts of characters. `Theme.luau` all colours, light, UI sizes, tweens. Never hardcode those.
- `Spawner.character(model, cframe, scale, parent)` and `Spawner.prop(name, ...)`: right size, material, pivot on the ground, front = +Z of the CFrame.
- `MapBuilder.build()` builds terrain, street, 6 yards, city. Props also available: Garden_Bed, Shelf, Sprout, all loot ids.
- Meshes: ReplicatedStorage.Assets.{Thieves,Guards,Loot,World}. Characters are single static MeshParts: no Humanoid, no rig.

## Code
- `--!strict`. One ModuleScript per system: `src/server/<Name>Service.luau`, `src/client/<Name>Controller.luau`, one entry `init.server.luau` / `init.client.luau` that starts them.
- One `Net.luau` in shared lists every remote. Server owns coins, trips, theft, timers. Client only asks and draws. Check type, distance, cooldown and ownership of every request.
- Thief movement is maths, not physics: server stores {route, startTime, duration}; position = f(workspace:GetServerTimeNow()). Client moves the model itself every frame. No PathfindingService, no per-frame remotes. Trip duration = Config building distance × 2 / speed + inside, the same for every yard.
- Player state: one table, sent once in full, then only changed keys.
- All texts through `Strings.luau` {ru, en}, chosen by player.LocaleId, English by default.

## Look: expensive, natural, not cartoon, not "AI game"
- World is realistic: real Roblox materials, natural muted colours, late sun. Characters are the only absurd thing in a normal street; that contrast is the joke.
- Forbidden: neon rainbow colours, thick black outlines, bubble fonts, gradients on buttons, emoji, giant flashing texts, popup on popup, free Toolbox models, default grey bricks, floating "+100" spam.
- UI: dark glass panels, thin light stroke, small radius, one accent (action) per screen, lots of air. Item pictures are ViewportFrames with the real models.
- Everything that appears or changes eases (Theme.Motion). Every action has a sound and a small physical reaction.
- Phone first: 60 fps on a mid phone, StreamingEnabled, thumb-reach buttons ≥ Theme.UI.minTouch.

## Cloud mode (no Studio MCP)
If Studio is not reachable, do not ask for it and do not stop. Do stages 2-7 in order, plus LightService from stage 1; skip every step that needs Studio, screenshots or play tests.
- Server start: if workspace.Map is missing call `MapBuilder.build()`, then place yards. Client waits for ReplicatedStorage.Assets and never errors when a mesh is missing (Spawner gives a block).
- Tools: luau from https://github.com/luau-lang/luau/releases/latest/download/luau-ubuntu.zip, rojo from https://github.com/rojo-rbx/rojo/releases/download/v7.6.1/rojo-7.6.1-linux-x86_64.zip (fallback: `cargo install rojo --version 7.6.1`). ProfileStore: vendor its source into src/server; if it cannot be downloaded, write a small DataStore wrapper with a session lock.
- After each stage: `luau-compile --null` on every file, fix, commit. Keep pure logic (income, trips, loot rolls, theft, offline, purchases) in functions without Roblox services and test them once with luau in /tmp.
- Do not read files you wrote earlier in full, Grep what you need.
- End: `rojo build -o GrowAThief.rbxlx`, pack `GrowAThief_game.zip` = GrowAThief.rbxlx + models/ + START.txt (Russian, the 5 steps from plan/start.txt), give the user the file. Say honestly what was never run in Studio.
