# Lay Bricks («Клади кирпич»)

Проще всего открыть `LayBricks.rbxlx` в Roblox Studio. Вручную:

| Файл | Тип | Место |
|---|---|---|
| `src/Config.lua` | ModuleScript `Config` | ReplicatedStorage |
| `src/World.lua` | ModuleScript `World` | ServerScriptService |
| `src/GameServer.server.lua` | Script `GameServer` | ServerScriptService |
| `src/GameGui.client.lua` | LocalScript `GameGui` | StarterPlayer → StarterPlayerScripts |

Настройки: максимум 8 игроков на сервере; Security → Enable Studio Access to API Services (для сохранений).

## Звуки

Папка `sounds` — оригинальные эффекты (генератор: `tools/make_sounds.py`). Загрузи их через Asset Manager → Audio
и вставь id в `Config.Sounds`: `id = "rbxassetid://123"`. Пока id пустой, играет встроенный звук Roblox.
